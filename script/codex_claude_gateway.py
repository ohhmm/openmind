"""Run a session-local LiteLLM gateway for Claude Code."""
import base64
import json
import os
from pathlib import Path
import secrets
import signal
import socket
import subprocess
import sys
import tempfile
import threading
import time

import litellm
from litellm.integrations.custom_logger import CustomLogger
from litellm.llms.chatgpt.authenticator import Authenticator
import uvicorn


class CodexInstructions(CustomLogger):
    async def async_pre_call_hook(self, user_api_key_dict, cache, data, call_type):
        if call_type == "anthropic_messages":
            system = data.pop("system", None)
            if system:
                # Codex Responses takes system text in instructions.
                data["instructions"] = system if isinstance(system, str) else "\n".join(
                    block["text"] for block in system)
        return data


def codex_session():
    codex_home = Path(os.environ.get("CODEX_HOME") or Path.home() / ".codex")
    try:
        tokens = json.loads((codex_home / "auth.json").read_text())["tokens"]
        token = tokens["access_token"]
        claims = token.split(".")[1]
        expiry = json.loads(base64.urlsafe_b64decode(claims + "=" * (-len(claims) % 4)))["exp"]
        if expiry > time.time() + 300:
            return {"access_token": token, "account_id": tokens["account_id"], "expires_at": expiry}
    except (OSError, ValueError, KeyError, TypeError, IndexError):
        return None


def launch(model, command):
    litellm.callbacks = [CodexInstructions()]
    key = "sk-" + secrets.token_hex(32)
    os.environ["LITELLM_MASTER_KEY"] = key
    os.environ["WORKER_CONFIG"] = json.dumps({"model": "chatgpt/" + model, "drop_params": True})
    os.environ["LITELLM_DONT_SHOW_FEEDBACK_BOX"] = "true"
    with socket.socket() as listener:
        listener.bind(("127.0.0.1", 0))
        port = listener.getsockname()[1]
        server = uvicorn.Server(uvicorn.Config(
            "litellm.proxy.proxy_server:app", log_level="warning", access_log=False))
        worker = threading.Thread(target=server.run, kwargs={"sockets": [listener]}, daemon=True)
        worker.start()
        deadline = time.monotonic() + 60
        try:
            while not server.started and worker.is_alive() and time.monotonic() < deadline:
                time.sleep(0.05)
            if not server.started:
                raise SystemExit("The local Codex gateway failed to start.")
            env = dict(os.environ, ANTHROPIC_BASE_URL=f"http://127.0.0.1:{port}",
                       ANTHROPIC_AUTH_TOKEN=key)
            for name in ("LITELLM_MASTER_KEY", "WORKER_CONFIG", "CHATGPT_TOKEN_DIR", "CHATGPT_AUTH_FILE"):
                env.pop(name, None)
            for name in ("NO_PROXY", "no_proxy"):
                env[name] = ",".join(filter(None, ("127.0.0.1", env.get(name))))
            return subprocess.call(command, env=env)
        finally:
            server.should_exit = True
            worker.join(timeout=5)


def main():
    model, *command = sys.argv[1:]
    session = codex_session()
    if session is None:
        Authenticator().get_access_token()
        return launch(model, command)
    with tempfile.TemporaryDirectory(prefix="codex-claude-") as directory:
        os.environ["CHATGPT_TOKEN_DIR"] = directory
        os.environ["CHATGPT_AUTH_FILE"] = "auth.json"
        auth_file = os.open(Path(directory) / "auth.json", os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o600)
        with os.fdopen(auth_file, "w") as stream:
            json.dump(session, stream)
        return launch(model, command)


def terminate(signum, _frame):
    sys.exit(128 + signum)


if __name__ == "__main__":
    signal.signal(signal.SIGTERM, terminate)
    sys.exit(main())
