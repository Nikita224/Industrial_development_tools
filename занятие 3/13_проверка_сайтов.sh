#!/usr/bin/env bash
set -euo pipefail
die() { printf '%s\n' "$*" >&2; exit 1; }
need_file() { [[ -f "$1" ]] || die "File missing: $1"; }
input="${1:-urls.txt}"; need_file "$input"
printf 'url\tcode\tseconds\tstatus\n'
while IFS= read -r url || [[ -n "$url" ]]; do
  url="${url%$'\r'}"
  [[ -n "$url" && "$url" != \#* ]] || continue
  result="$(curl --proto '=http,https' -sS -o /dev/null --connect-timeout 5 --max-time 10 -w '%{http_code} %{time_total}' -- "$url")" && rc=0 || rc=$?
  read -r code seconds <<< "$result"
  if ((rc!=0)); then status=DOWN
  else
    case "$code" in
      2??) status=OK ;;
      4??) status=CLIENT_ERROR ;;
      5??) status=SERVER_ERROR ;;
      3??) status=REDIRECT ;;
      *) status=OTHER ;;
    esac
  fi
  printf '%s\t%s\t%s\t%s\n' "$url" "$code" "$seconds" "$status"
done < "$input"
