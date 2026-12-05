#!/usr/bin/env bash
set -euo pipefail
die() { printf '%s\n' "$*" >&2; exit 1; }
need_dir() { [[ -d "$1" ]] || die "Directory missing: $1"; }
[[ $# == 3 ]] || die "Usage: $0 DIRECTORY EXTENSION MIN_SIZE (10k, 2M, 100c)"
need_dir "$1"
[[ "$3" =~ ^[0-9]+[ckMG]?$ ]] || die "Invalid size"
find "$1" -type f -name "*.${2#.}" -size "+$3" -printf '%s\t%TY-%Tm-%Td %TH:%TM:%TS\t%p\0' |
  sort -z -k1,1nr | tr '\0' '\n'
