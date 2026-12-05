#!/usr/bin/env bash

root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
art_url="${ART_URL:-http://localhost:8081/artifactory}"
repo=myapp-pro-local
work="$root/work"

art_curl() {
  curl -sS --connect-timeout 8 --max-time 60 \
    --netrc-file "${ART_NETRC:?Укажите путь к закрытому netrc в ART_NETRC}" "$@"
}

list_versions() {
  art_curl -f "$art_url/api/storage/$repo/myapp/" |
    jq -r '.children[] | select(.folder) | .uri[1:] | select(test("^[0-9]+[.][0-9]+[.][0-9]+$"))' |
    sort -V
}
