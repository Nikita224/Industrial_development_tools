#!/usr/bin/env bash
set -euo pipefail
source "$(dirname -- "$0")/common.sh"

if [[ "$art_url" != http://localhost:8081/artifactory ]]; then
  echo 'Очистка предусмотрена только для локального учебного стенда.' >&2
  exit 1
fi

versions=$(list_versions)
mapfile -t all_versions < <(printf '%s\n' "$versions" | sed '/^$/d')
keep=2
count=${#all_versions[@]}
printf 'Найдено версий: %s, сохраняем последние %s\n' "$count" "$keep"
for ((index=0; index<count-keep; index++)); do
  version=${all_versions[index]}
  art_curl -f -X DELETE -o /dev/null "$art_url/$repo/myapp/$version/"
  printf 'Удалено: %s\n' "$version"
done
