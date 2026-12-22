#!/bin/bash
set -eu

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

sh -n "$ROOT/review.sh"

# Fake coderabbit wrapper: emits NDJSON findings in compact and spaced forms.
cat > "$TMP_DIR/coderabbit.sh" <<'EOF'
#!/bin/sh
printf '%s\n' \
   '{"type":"review_context","reviewType":"all"}' \
   '{"type": "finding","severity":"major","comment":"Fix the nil deref"}' \
   '{"type":"finding","severity":"minor","comment":"Handle empty input"}' \
   '{"type":"complete","status":"complete","findings":2}'
EOF
chmod +x "$TMP_DIR/coderabbit.sh"

# Consumer command: records its arguments and the stdin item it receives.
cat > "$TMP_DIR/consumer.sh" <<'EOF'
#!/bin/sh
printf 'arg0:[%s] stdin:[%s]\n' "$1" "$(cat)" >> "$CONSUMER_LOG"
EOF
chmod +x "$TMP_DIR/consumer.sh"

cp "$ROOT/review.sh" "$TMP_DIR/"

# Without a command the review still runs and delivers nothing successfully.
status=0
CONSUMER_LOG="$TMP_DIR/log-none" "$TMP_DIR/review.sh" || status=$?
[ "$status" -eq 0 ]
[ ! -e "$TMP_DIR/log-none" ]

# Each finding item is directed to the command through stdin, in order,
# preserving the original NDJSON line including spacing variations.
CONSUMER_LOG="$TMP_DIR/log" "$TMP_DIR/review.sh" "$TMP_DIR/consumer.sh" extra
printf 'arg0:[extra] stdin:[{"type": "finding","severity":"major","comment":"Fix the nil deref"}]\narg0:[extra] stdin:[{"type":"finding","severity":"minor","comment":"Handle empty input"}]\n' > "$TMP_DIR/expected"
cmp "$TMP_DIR/expected" "$TMP_DIR/log"

# A failing review producer fails review.sh instead of reporting success.
cat > "$TMP_DIR/coderabbit.sh" <<'EOF'
#!/bin/sh
echo "producer failed" >&2
exit 1
EOF
chmod +x "$TMP_DIR/coderabbit.sh"
rm -f "$TMP_DIR/log"
status=0
CONSUMER_LOG="$TMP_DIR/log" "$TMP_DIR/review.sh" "$TMP_DIR/consumer.sh" || status=$?
[ "$status" -eq 1 ]
[ ! -e "$TMP_DIR/log" ]

# A failing consumer invocation fails review.sh.
cat > "$TMP_DIR/coderabbit.sh" <<'EOF'
#!/bin/sh
printf '%s\n' '{"type":"finding","comment":"one"}'
EOF
chmod +x "$TMP_DIR/coderabbit.sh"
cat > "$TMP_DIR/consumer.sh" <<'EOF'
#!/bin/sh
cat > /dev/null
exit 1
EOF
chmod +x "$TMP_DIR/consumer.sh"
rm -f "$TMP_DIR/log"
status=0
CONSUMER_LOG="$TMP_DIR/log" "$TMP_DIR/review.sh" "$TMP_DIR/consumer.sh" || status=$?
[ "$status" -eq 1 ]

echo "review.sh smoke checks passed"