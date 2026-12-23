#!/usr/bin/env bash
# Claude Code PostToolUse hook: lint only the file that was just edited.
# Findings go to stderr with exit 2, which shows them to the agent so it can
# fix them straight away. Anything else exits 0 and stays silent.
# The full gate is `make check` (see AGENTS.md); this is the fast inner loop.
set -u

input=$(cat)
if command -v jq >/dev/null 2>&1; then
  file=$(printf '%s' "$input" | jq -r '.tool_input.file_path // empty' 2>/dev/null)
else
  file=$(printf '%s' "$input" | python3 -c 'import json,sys; print(json.load(sys.stdin).get("tool_input",{}).get("file_path",""))' 2>/dev/null)
fi
[ -n "${file:-}" ] && [ -f "$file" ] || exit 0

root="${CLAUDE_PROJECT_DIR:-$(git -C "$(dirname "$file")" rev-parse --show-toplevel 2>/dev/null)}"
[ -n "$root" ] || exit 0
case "$file" in "$root"/*) ;; *) exit 0 ;; esac
rel=${file#"$root"/}
cd "$root" || exit 0

# report <label> <command...>: run a check, pass findings to the agent.
# A missing tool or a timeout is never a failure: the hook must not block work.
fail=0
report() {
  local label=$1; shift
  command -v "$1" >/dev/null 2>&1 || return 0
  local out rc
  out=$(timeout 45 "$@" 2>&1); rc=$?
  [ "$rc" -eq 0 ] && return 0
  [ "$rc" -eq 124 ] && return 0
  printf '%s found problems in %s:\n%s\n\n' "$label" "$rel" "$out" | head -c 6000 >&2
  fail=1
}

# ---- CUSTOMIZE PER REPO: skip generated files, then one case per file type ----
case "$rel" in
  *.go)
    report gofmt sh -c 'test -z "$(gofmt -l "$1")" || { gofmt -d "$1"; exit 1; }' _ "$rel"
    report golangci-lint golangci-lint run --allow-parallel-runners "./$(dirname "$rel")"
    ;;
esac
# ---- END CUSTOMIZE ----

if [ "$fail" -ne 0 ]; then
  echo "Fix the cause; do not silence the check. Run 'make check' before finishing." >&2
  exit 2
fi
exit 0
