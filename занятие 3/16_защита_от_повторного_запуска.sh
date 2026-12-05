#!/usr/bin/env bash
set -euo pipefail
die() { printf '%s\n' "$*" >&2; exit 1; }
[[ $# -ge 2 ]] || die "Usage: $0 LOCK_DIRECTORY COMMAND [ARGS...]"
lock_dir="$1"; shift
mkdir -- "$lock_dir" 2>/dev/null || die "Already running or lock unavailable: $lock_dir"
trap 'rmdir -- "$lock_dir"' EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
"$@"
