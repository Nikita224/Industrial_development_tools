#!/usr/bin/env bash
set -euo pipefail
die() { printf '%s\n' "$*" >&2; exit 1; }
uint() { [[ "$1" =~ ^[0-9]+$ ]] || die "Expected nonnegative integer: $1"; }
[[ $# -ge 1 && $# -le 2 ]] || die "Usage: $0 PID [OUTPUT.csv]"
pid="$1"; uint "$pid"; ((pid>0)) || die "PID must be positive"
kill -0 "$pid" 2>/dev/null || die "Process unavailable: $pid"
output="${2:-process_metrics.csv}"
printf 'timestamp,pid,cpu_percent,memory_percent,event\n' > "$output"
finish() { printf '%s,%s,,,finished\n' "$(date -Iseconds)" "$pid" >> "$output"; }
trap finish EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
while metrics="$(ps -p "$pid" -o pcpu=,pmem=)" && [[ -n "$metrics" ]]; do
  read -r cpu memory <<< "$metrics"
  printf '%s,%s,%s,%s,sample\n' "$(date -Iseconds)" "$pid" "$cpu" "$memory" >> "$output"
  sleep 5
done
