#!/bin/sh

SCRIPT_DIR=$(dirname "$0") || exit 1
SCRIPT_DIR=$(CDPATH='' cd "$SCRIPT_DIR" && pwd) || exit 1

TRUST_CONFIG=
case "${1:-}" in
    -y|--yes)
        PROJECT_PATH="$(cd "$SCRIPT_DIR" && pwd -P)" || exit 1
        case "$(uname -s)" in
            MINGW*|MSYS*|CYGWIN*)
                PROJECT_PATH="$(cygpath -aw "$PROJECT_PATH")" || exit 1
                PROJECT_PATH="$(printf '%s' "$PROJECT_PATH" | LC_ALL=C tr '[:upper:]' '[:lower:]')"
                ;;
        esac
        PROJECT_PATH=$(printf '%s' "$PROJECT_PATH" | sed 's/\\/\\\\/g; s/"/\\"/g')
        TRUST_CONFIG="projects={\"$PROJECT_PATH\"={trust_level=\"trusted\"}}"
        shift
        ;;
esac

CODEX_CMD=codex

if ! command -v "$CODEX_CMD" >/dev/null 2>&1; then
    case "$(uname -s 2>/dev/null || printf 'Unknown')" in
        MINGW*|MSYS*|CYGWIN*)
            POWERSHELL_CMD=powershell.exe
            if ! command -v "$POWERSHELL_CMD" >/dev/null 2>&1; then
                POWERSHELL_CMD=pwsh.exe
            fi
            if ! command -v "$POWERSHELL_CMD" >/dev/null 2>&1 || ! command -v cygpath >/dev/null 2>&1; then
                printf 'Windows Codex installation requires PowerShell and cygpath.\n' >&2
                exit 1
            fi
            if [ -n "${CODEX_INSTALL_DIR:-}" ]; then
                CODEX_INSTALL_DIR_WIN="$(cygpath -aw "$CODEX_INSTALL_DIR")" || exit 1
            elif [ -n "${LOCALAPPDATA:-}" ]; then
                CODEX_INSTALL_DIR_WIN="$(cygpath -aw "$LOCALAPPDATA/Programs/OpenAI/Codex/bin")" || exit 1
            else
                printf 'LOCALAPPDATA is not set; cannot determine the Windows Codex install directory.\n' >&2
                exit 1
            fi
            CODEX_CMD="$(cygpath -u "$CODEX_INSTALL_DIR_WIN")/codex.exe" || exit 1
            if [ ! -x "$CODEX_CMD" ]; then
                CODEX_INSTALL_DIR="$CODEX_INSTALL_DIR_WIN" "$POWERSHELL_CMD" -NoProfile -ExecutionPolicy Bypass -Command '$env:CODEX_NON_INTERACTIVE = "1"; Invoke-RestMethod "https://chatgpt.com/codex/install.ps1" | Invoke-Expression'
            fi
            ;;
        *)
            curl -fsSL https://chatgpt.com/codex/install.sh | CODEX_NON_INTERACTIVE=1 sh
            CODEX_CMD="${CODEX_INSTALL_DIR:-$HOME/.local/bin}/codex"
            ;;
    esac
fi

if ! command -v "$CODEX_CMD" >/dev/null 2>&1; then
    printf 'Codex executable not found: %s\n' "$CODEX_CMD" >&2
    exit 1
fi

INSTRUCTION="$(cat "$SCRIPT_DIR/instruction.txt")"
cd "$SCRIPT_DIR" || exit 1
if [ "${1:-}" = --exec ]; then
    PROMPT="${2?--exec requires a prompt}"
    shift 2
    set -- exec "$@" -- "$INSTRUCTION

$PROMPT"
else
    set -- "$INSTRUCTION" "$@"
fi
if [ -n "$TRUST_CONFIG" ]; then
    set -- -c "$TRUST_CONFIG" "$@"
fi
exec ./caffeinate.sh "$CODEX_CMD" --no-daemon "$@"
