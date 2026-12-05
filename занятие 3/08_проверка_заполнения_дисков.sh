#!/usr/bin/env bash
set -euo pipefail
die() { printf '%s\n' "$*" >&2; exit 1; }
need_dir() { [[ -d "$1" ]] || die "Directory missing: $1"; }
uint() { [[ "$1" =~ ^[0-9]+$ ]] || die "Expected nonnegative integer: $1"; }
limit="${1:-80}"; uint "$limit"
((limit<=100)) || die "Threshold must be 0..100"
paths=()
if [[ -n "${2:-}" ]]; then need_dir "$2"; paths+=("$2"); fi
while IFS=$'\t' read -r percent mount; do
  ((percent>limit)) || continue
  printf 'WARNING %s: %s%%\n' "$mount" "$percent"
  find "$mount" -xdev -type f -printf '%s\t%p\0' | sort -z -nr |
    {
      n=0
      while IFS= read -r -d '' item; do
        if ((n<10)); then printf '%s\n' "$item"; fi
        n=$((n+1))
      done
    }
done < <(df -P "${paths[@]}" | awk 'NR>1 {p=$5; sub(/%$/,"",p); mount=$6; for(i=7;i<=NF;i++) mount=mount " " $i; printf "%s\t%s\n",p,mount}')
