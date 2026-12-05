#!/usr/bin/env bash
set -euo pipefail
die() { printf '%s\n' "$*" >&2; exit 1; }
[[ $# -gt 0 ]] || die "Usage: $0 COMMAND [ARGS...]"
delay=1
for attempt in {1..5}; do
  if "$@"; then exit 0; else status=$?; fi
  printf 'Attempt %s failed: %s\n' "$attempt" "$status" >&2
  if ((attempt<5)); then sleep "$delay"; delay=$((delay*2)); fi
done
exit "$status"
