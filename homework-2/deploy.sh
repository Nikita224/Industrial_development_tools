#!/usr/bin/env bash
set -euo pipefail
source "$(dirname -- "$0")/common.sh"

latest=$(list_versions | tail -n 1)
if [[ -z "$latest" ]]; then
  echo 'В репозитории нет версий для деплоя.' >&2
  exit 1
fi
printf 'Последняя версия: %s\n' "$latest"
name="myapp-$latest.tar.gz"
url="$art_url/$repo/myapp/$latest/$name"
mkdir -p "$work/deploy"
archive=$(mktemp "$work/deploy.XXXXXX.tar.gz")
trap 'rm -f -- "$archive"' EXIT
art_curl -f -o "$archive" "$url"
test "$(tar -xOzf "$archive" ./VERSION)" = "$latest"
tar -xzf "$archive" -C "$work/deploy" -- ./main.py ./VERSION
printf 'Развёрнута версия: %s\n' "$(cat "$work/deploy/VERSION")"
