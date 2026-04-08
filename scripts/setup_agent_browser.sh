#!/usr/bin/env bash

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SKILL_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
SKILLS_ROOT_DIR="$(cd "$SKILL_DIR/.." && pwd)"

CHECK_ONLY=0
RUN_INSTALL=0
RUN_SMOKE_TEST=1
SKILLS_ROOTS="${AGENT_BROWSER_SKILL_ROOTS:-$SKILLS_ROOT_DIR}"

usage() {
  cat <<'EOF'
Usage: setup_agent_browser.sh [options]

Checks whether agent-browser and the agent-browser skill are ready for Feishu export workflows.

Options:
  --check-only         Only run checks and print guidance.
  --install            Attempt npm-based install when agent-browser is missing.
  --skip-smoke-test    Skip the open/snapshot/close smoke test.
  --skills-roots PATHS Colon-separated skill root directories to search.
                       Default: the sibling skills root next to this skill.
  --help               Show this help.
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --check-only)
      CHECK_ONLY=1
      ;;
    --install)
      RUN_INSTALL=1
      ;;
    --skip-smoke-test)
      RUN_SMOKE_TEST=0
      ;;
    --skills-roots)
      shift
      SKILLS_ROOTS="${1:-}"
      ;;
    --help|-h)
      usage
      exit 0
      ;;
    *)
      printf 'Unknown option: %s\n\n' "$1" >&2
      usage >&2
      exit 1
      ;;
  esac
  shift
done

status_ok() {
  printf '%s: ok\n' "$1"
}

status_warn() {
  printf '%s: missing\n' "$1"
}

info() {
  printf '%s\n' "$1"
}

find_skill_dir() {
  local roots="$1"
  local root
  IFS=':' read -r -a root_array <<<"$roots"
  for root in "${root_array[@]}"; do
    [[ -n "$root" ]] || continue
    if [[ -f "$root/agent-browser/SKILL.md" ]]; then
      printf '%s\n' "$root/agent-browser"
      return 0
    fi
  done
  return 1
}

cli_ready=0
skill_ready=0
smoke_ready=0
skill_path=""

if command -v agent-browser >/dev/null 2>&1; then
  cli_ready=1
  status_ok "CLI"
else
  status_warn "CLI"
  info "Recommended install commands:"
  info "  npm install -g agent-browser"
  info "  agent-browser install"
  info "  agent-browser install --with-deps    # mainly for Linux"
  if [[ "$RUN_INSTALL" -eq 1 ]]; then
    npm install -g agent-browser
    agent-browser install
    cli_ready=1
    status_ok "CLI"
  fi
fi

if skill_path="$(find_skill_dir "$SKILLS_ROOTS")"; then
  skill_ready=1
  status_ok "Skill"
  info "Skill path: $skill_path"
else
  status_warn "Skill"
  info "Expected an agent-browser skill directory ending with: */agent-browser/SKILL.md"
  info "Checked roots: $SKILLS_ROOTS"
  info "If your runtime stores skills elsewhere, pass --skills-roots or set AGENT_BROWSER_SKILL_ROOTS."
  info "Prefer reusing an installed copy or syncing the folder from another accessible environment."
fi

if [[ "$RUN_SMOKE_TEST" -eq 1 && "$cli_ready" -eq 1 ]]; then
  if agent-browser open about:blank >/dev/null 2>&1 \
    && agent-browser snapshot -i >/dev/null 2>&1 \
    && agent-browser close >/dev/null 2>&1; then
    smoke_ready=1
    status_ok "Smoke test"
  else
    status_warn "Smoke test"
    info "Smoke test command sequence failed: open about:blank -> snapshot -i -> close"
  fi
elif [[ "$RUN_SMOKE_TEST" -eq 0 ]]; then
  info "Smoke test: skipped"
else
  status_warn "Smoke test"
  info "Smoke test skipped because agent-browser is not available yet."
fi

if [[ "$cli_ready" -eq 1 && "$skill_ready" -eq 1 && ($RUN_SMOKE_TEST -eq 0 || "$smoke_ready" -eq 1) ]]; then
  info "Overall: ready"
  exit 0
fi

info "Overall: not ready"
exit 1
