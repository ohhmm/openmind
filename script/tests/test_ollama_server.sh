#!/bin/bash
set -eu

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
TEMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TEMP_DIR"' EXIT
cp "$ROOT/ollama.sh" "$TEMP_DIR/ollama.sh"
cat > "$TEMP_DIR/ollama" <<'EOF'
#!/bin/bash
case "$1" in
    list) [ -f "$TEST_DIR/ready" ] ;;
    serve)
        echo serve >> "$TEST_DIR/starts"
        if [ "${FAIL_START:-0}" -eq 1 ]; then
            echo 'test server failure' >&2
            exit 7
        fi
        touch "$TEST_DIR/ready"
        ;;
    *) printf '%s\n' "$@" > "$TEST_DIR/args" ;;
esac
EOF
chmod +x "$TEMP_DIR/ollama"
export PATH="$TEMP_DIR:$PATH" TEST_DIR="$TEMP_DIR" TMPDIR="$TEMP_DIR"
export OLLAMA_HOST=127.0.0.1:11434
cd "$TEMP_DIR"

bash ./ollama.sh run 'model name' 'hello world'
[ "$(cat starts)" = serve ]
printf '%s\n' run 'model name' 'hello world' > expected
cmp expected args
bash ./ollama.sh run model
[ "$(wc -l < starts | tr -d ' ')" -eq 1 ]

rm ready
bash ./ollama.sh --help
[ "$(wc -l < starts | tr -d ' ')" -eq 1 ]
OLLAMA_HOST=http://remote:11434 bash ./ollama.sh run model
[ "$(wc -l < starts | tr -d ' ')" -eq 1 ]

status=0
FAIL_START=1 bash ./ollama.sh run model > output 2>&1 || status=$?
[ "$status" -eq 1 ]
grep -Fq 'test server failure' output
echo "Ollama server checks passed"
