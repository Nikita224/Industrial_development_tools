#!/usr/bin/env bash
set -euo pipefail
source "$(dirname -- "$0")/common.sh"

version="${1:?Использование: bash publish.sh <версия>}"
PASSWORD="${ART_PASSWORD:?Задайте переменную ART_PASSWORD}"
if [[ ! "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
  echo 'Ожидается номер версии в формате X.Y.Z.' >&2
  exit 1
fi

name="myapp-$version.tar.gz"
archive="$work/$name"
bash "$root/build.sh" "$version" "$archive"
url="$art_url/$repo/myapp/$version/$name"
credentials="${ART_USER:-admin}:$PASSWORD"
credentials=${credentials//\\/\\\\}
credentials=${credentials//\"/\\\"}
upload=$(curl -sS --connect-timeout 8 --max-time 60 --config - \
  -o /dev/null -w '%{http_code}' -T "$archive" "$url" <<< "user = \"$credentials\"") || exit 1
if [[ "$upload" != 201 ]]; then
  printf 'Ошибка публикации: HTTP %s\n' "$upload" >&2
  exit 1
fi
printf 'Опубликовано: %s/myapp/%s/%s (HTTP %s)\n' "$repo" "$version" "$name" "$upload"
download_sum=$(curl -fsS --connect-timeout 8 --max-time 60 --config - \
  "$url" <<< "user = \"$credentials\"" | sha256sum | cut -d' ' -f1)
archive_sum=$(sha256sum "$archive" | cut -d' ' -f1)
test "$archive_sum" = "$download_sum"
printf 'SHA-256 после скачивания: %s\n' "$download_sum"
