#!/usr/bin/env bash

set -euo pipefail

SKILL_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SCRIPT_PATH="$SKILL_DIR/scripts/setup_agent_browser.sh"

fail() {
  printf 'FAIL: %s\n' "$1" >&2
  exit 1
}

assert_contains() {
  local haystack="$1"
  local needle="$2"
  if [[ "$haystack" != *"$needle"* ]]; then
    fail "expected output to contain: $needle"
  fi
}

TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

mkdir -p "$TMP_DIR/bin" "$TMP_DIR/skills/agent-browser"
cat >"$TMP_DIR/bin/agent-browser" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
command="${1:-}"
case "$command" in
  open)
    echo "opened ${2:-}"
    ;;
  snapshot)
    echo "@e1 [document] \"about:blank\""
    ;;
  close)
    echo "closed"
    ;;
  install)
    echo "installed"
    ;;
  *)
    echo "stub:$*"
    ;;
esac
EOF
chmod +x "$TMP_DIR/bin/agent-browser"

cat >"$TMP_DIR/skills/agent-browser/SKILL.md" <<'EOF'
---
name: agent-browser
description: stub
---
EOF

if [[ ! -x "$SCRIPT_PATH" ]]; then
  fail "missing executable script at $SCRIPT_PATH"
fi

OUTPUT="$(
  PATH="$TMP_DIR/bin:$PATH" \
  AGENT_BROWSER_SKILL_ROOTS="$TMP_DIR/skills" \
  "$SCRIPT_PATH" --check-only
)"

assert_contains "$OUTPUT" "CLI: ok"
assert_contains "$OUTPUT" "Skill: ok"
assert_contains "$OUTPUT" "Smoke test: ok"
assert_contains "$OUTPUT" "Overall: ready"

printf 'PASS: setup_agent_browser check-only flow\n'
