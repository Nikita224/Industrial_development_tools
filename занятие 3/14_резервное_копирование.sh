#!/usr/bin/env bash
set -euo pipefail
die() { printf '%s\n' "$*" >&2; exit 1; }
need_dir() { [[ -d "$1" ]] || die "Directory missing: $1"; }
[[ $# == 2 ]] || die "Usage: $0 SOURCE BACKUP_DIRECTORY"
need_dir "$1"
source_dir="$(realpath "$1")"
[[ "$source_dir" != / ]] || die "Choose a specific source directory"
mkdir -p -- "$2"; destination="$(realpath "$2")"
[[ "$destination/" != "$source_dir/"* ]] || die "Backup directory must be outside source"
prefix="backup-$(printf '%s' "$source_dir" | sha256sum | cut -c1-12)"
archive="$destination/$prefix-$(date +%Y%m%dT%H%M%S%N).tar.gz"
partial="$archive.partial"
trap 'rm -f -- "$partial"' EXIT
tar -czf "$partial" -C "$(dirname "$source_dir")" -- "$(basename "$source_dir")"
mv -- "$partial" "$archive"
mapfile -d '' -t backups < <(find "$destination" -maxdepth 1 -type f -name "$prefix-*.tar.gz" -printf '%f\0' | sort -zr)
for ((i=5;i<${#backups[@]};i++)); do rm -- "$destination/${backups[$i]}"; done
printf '%s\n' "$archive"
