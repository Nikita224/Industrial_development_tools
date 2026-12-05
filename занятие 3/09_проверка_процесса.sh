#!/usr/bin/env bash
set -euo pipefail
die() { printf '%s\n' "$*" >&2; exit 1; }
[[ $# -ge 2 ]] || die "Usage: $0 PROCESS_NAME COMMAND [ARGS...]"
name="$1"; shift
if pids="$(pgrep -x -- "$name")"; then
  ps -p "$(printf '%s\n' "$pids" | paste -sd,)" -o pid,pcpu,pmem,etime,comm
else
  log="${LOG_FILE:-process.log}"
  "$@" >> "$log" 2>&1 &
  pid=$!
  printf '%s START name=%s pid=%s\n' "$(date -Iseconds)" "$name" "$pid" >> "$log"
  printf 'Started PID %s\n' "$pid"
fi
