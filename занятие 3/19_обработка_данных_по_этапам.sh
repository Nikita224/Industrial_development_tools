#!/usr/bin/env bash
set -euo pipefail
die() { printf '%s\n' "$*" >&2; exit 1; }
set -E
[[ $# == 2 ]] || die "Usage: $0 SOURCE_FILE_OR_HTTP_URL OUTPUT"
source_path="$1"; output="$2"; stage=prepare
log="${LOG_FILE:-pipeline.log}"
trap 'status=$?; printf "%s stage=%s code=%s\n" "$(date -Iseconds)" "$stage" "$status" >> "$log"; exit "$status"' ERR
temp_dir="$(mktemp -d)"
trap 'rm -rf -- "$temp_dir"' EXIT
stage=fetch
case "$source_path" in
  http://*|https://*) curl --fail --location --max-time 60 --output "$temp_dir/raw" -- "$source_path" ;;
  *) cp -- "$source_path" "$temp_dir/raw" ;;
esac
stage=clean
sed -e 's/\r$//' -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//' -e '/^$/d' "$temp_dir/raw" > "$temp_dir/clean"
stage=transform
sort -u "$temp_dir/clean" > "$temp_dir/transformed"
stage=save
mkdir -p -- "$(dirname "$output")"
cp -- "$temp_dir/transformed" "$output"
printf '%s stage=done code=0\n' "$(date -Iseconds)" >> "$log"
