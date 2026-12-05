#!/usr/bin/env bash
set -euo pipefail
die() { printf '%s\n' "$*" >&2; exit 1; }
need_dir() { [[ -d "$1" ]] || die "Directory missing: $1"; }
[[ $# == 1 ]] || die "Usage: $0 DIRECTORY"
need_dir "$1"
declare -A groups=()
paths=()
while IFS= read -r -d '' file; do
  hash="$(sha256sum < "$file")"; hash="${hash%% *}"
  index="${#paths[@]}"
  paths+=("$file")
  groups["$hash"]="${groups[$hash]-} $index"
done < <(find "$1" -type f -print0)
total=0
for hash in "${!groups[@]}"; do
  read -r -a indices <<< "${groups[$hash]}"
  (( ${#indices[@]} > 1 )) || continue
  bytes="$(stat -c %s -- "${paths[${indices[0]}]}")"
  reclaim=$((bytes*(${#indices[@]}-1)))
  total=$((total+reclaim))
  printf 'SHA256 %s; reclaimable bytes: %s\n' "$hash" "$reclaim"
  for index in "${indices[@]}"; do printf '  %s\n' "${paths[$index]}"; done
done
printf 'Total reclaimable bytes: %s\n' "$total"
