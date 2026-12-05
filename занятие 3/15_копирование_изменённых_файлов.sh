#!/usr/bin/env bash
set -euo pipefail
die() { printf '%s\n' "$*" >&2; exit 1; }
need_dir() { [[ -d "$1" ]] || die "Directory missing: $1"; }
[[ $# == 2 ]] || die "Usage: $0 SOURCE BACKUP_DIRECTORY"
need_dir "$1"
source_dir="$(realpath "$1")"; mkdir -p "$2"; destination="$(realpath "$2")"
[[ "$source_dir" != / && "$destination/" != "$source_dir/"* ]] || die "Backup directory must be outside source"
mkdir -p "$destination/files"
watermark="$destination/.watermark"
snapshot="$(mktemp "$destination/.snapshot.XXXXXX")"
list="$(mktemp "$destination/.list.XXXXXX")"
trap 'rm -f -- "$snapshot" "$list"' EXIT
cd "$source_dir"
filters=(-type f ! -newer "$snapshot")
if [[ -e "$watermark" ]]; then filters+=(-newer "$watermark"); fi
find . "${filters[@]}" -print0 > "$list"
while IFS= read -r -d '' file; do
  cp -p --parents -- "$file" "$destination/files/"
done < "$list"
mv -f -- "$snapshot" "$watermark"
printf 'Backup complete: %s\n' "$destination"
