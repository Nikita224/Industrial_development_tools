#!/usr/bin/env bash
set -euo pipefail
die() { printf '%s\n' "$*" >&2; exit 1; }
need_file() { [[ -f "$1" ]] || die "File missing: $1"; }
uint() { [[ "$1" =~ ^[0-9]+$ ]] || die "Expected nonnegative integer: $1"; }
input="${1:-servers.txt}"; need_file "$input"
printf 'server\tstatus\telapsed_ms\n'
while IFS= read -r address || [[ -n "$address" ]]; do
  address="${address%$'\r'}"
  [[ -n "$address" && "$address" != \#* ]] || continue
  [[ "$address" == *:* ]] || die "Expected host:port: $address"
  host="${address%:*}"; port="${address##*:}"
  host="${host#[}"; host="${host%]}"
  uint "$port"; ((port>0 && port<=65535)) || die "Invalid port: $port"
  start="$(date +%s%N)"
  if timeout 3 bash -c 'exec 3<>"/dev/tcp/$1/$2"' _ "$host" "$port" 2>/dev/null; then status=UP; else status=DOWN; fi
  elapsed=$((($(date +%s%N)-start)/1000000))
  printf '%s\t%s\t%s\n' "$address" "$status" "$elapsed"
done < "$input"
