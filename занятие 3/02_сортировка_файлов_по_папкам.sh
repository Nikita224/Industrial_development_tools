#!/usr/bin/env bash
set -euo pipefail
die() { printf '%s\n' "$*" >&2; exit 1; }
need_dir() { [[ -d "$1" ]] || die "Directory missing: $1"; }
[[ $# == 1 ]] || die "Usage: $0 DIRECTORY"
need_dir "$1"
cd "$1"
mkdir -p images archives documents other
while IFS= read -r -d '' file; do
  name="${file#./}"
  extension="${name##*.}"
  case "${extension,,}" in
    jpg|jpeg|png|gif|webp|bmp|tiff|svg) category=images ;;
    zip|rar|7z|tar|gz|tgz|bz2|xz) category=archives ;;
    pdf|doc|docx|xls|xlsx|ppt|pptx|txt|rtf|csv) category=documents ;;
    *) category=other ;;
  esac
  destination="$category/$name"
  n=1
  while [[ -e "$destination" || -L "$destination" ]]; do
    destination="$category/${name}.$n"
    n=$((n+1))
  done
  mv -n -- "$file" "$destination"
  printf '%s -> %s\n' "$file" "$destination"
done < <(find . -maxdepth 1 -type f -print0)
