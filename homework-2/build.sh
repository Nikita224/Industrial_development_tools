#!/usr/bin/env bash
set -euo pipefail
source "$(dirname -- "$0")/common.sh"

version="${1:?Укажите версию}"
archive="${2:?Укажите путь архива}"
if ! grep -Fxq -- "$version" "$root/releases.txt"; then
  printf 'Для версии %s нет исходников релиза.\n' "$version" >&2
  exit 1
fi

mkdir -p "$work"
source_dir=$(mktemp -d "$work/build.XXXXXX")
trap 'rm -f -- "$source_dir/main.py" "$source_dir/VERSION"; rmdir -- "$source_dir"' EXIT
cp -- "$root/myapp/main.py" "$source_dir/main.py"
printf '%s\n' "$version" > "$source_dir/VERSION"
tar --sort=name --mtime=@0 --owner=0 --group=0 --numeric-owner \
  -czf "$archive" -C "$source_dir" .
