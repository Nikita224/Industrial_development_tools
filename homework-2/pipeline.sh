#!/usr/bin/env bash
set -euo pipefail
source "$(dirname -- "$0")/common.sh"

requested="${1:?Использование: bash pipeline.sh <версия>}"
printf '=== Публикация %s ===\n' "$requested"
bash "$root/publish.sh" "$requested"
printf '=== Деплой ===\n'
bash "$root/deploy.sh"
actual=$(cat "$work/deploy/VERSION")
if [[ "$actual" != "$requested" ]]; then
  printf 'Ожидалась версия %s, развёрнута %s\n' "$requested" "$actual" >&2
  exit 1
fi
printf 'OK: в продуктиве версия %s\n' "$actual"
