#!/usr/bin/env bash
set -euo pipefail
die() { printf '%s\n' "$*" >&2; exit 1; }
need_file() { [[ -f "$1" ]] || die "File missing: $1"; }
uint() { [[ "$1" =~ ^[0-9]+$ ]] || die "Expected nonnegative integer: $1"; }
input="${1:-hosts.txt}"; jobs="${2:-8}"; need_file "$input"; uint "$jobs"
((jobs>0)) || die "Parallelism must be positive"
pids=()
while IFS= read -r host || [[ -n "$host" ]]; do
  host="${host%$'\r'}"
  [[ -n "$host" && "$host" != \#* ]] || continue
  (
    if ping -c 1 -W 2 -- "$host" >/dev/null 2>&1; then
      printf '%s UP\n' "$host"
    else
      printf '%s DOWN\n' "$host"
    fi
  ) &
  pids+=("$!")
  if ((${#pids[@]}>=jobs)); then
    wait "${pids[0]}"
    pids=("${pids[@]:1}")
  fi
done < "$input"
wait
