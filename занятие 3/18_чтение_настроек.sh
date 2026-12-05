#!/usr/bin/env bash
set -euo pipefail
die() { printf '%s\n' "$*" >&2; exit 1; }
need_file() { [[ -f "$1" ]] || die "File missing: $1"; }
need_dir() { [[ -d "$1" ]] || die "Directory missing: $1"; }
uint() { [[ "$1" =~ ^[0-9]+$ ]] || die "Expected nonnegative integer: $1"; }
config="${1:-config.conf}"; need_file "$config"
unset LOG_DIR BACKUP_DIR MAX_SIZE RETENTION_DAYS
while IFS= read -r line || [[ -n "$line" ]]; do
  line="${line%$'\r'}"
  [[ "$line" =~ ^[[:space:]]*(#|$) ]] && continue
  [[ "$line" =~ ^(LOG_DIR|BACKUP_DIR|MAX_SIZE|RETENTION_DAYS)=(.*)$ ]] || die "Invalid configuration line: $line"
  key="${BASH_REMATCH[1]}"; value="${BASH_REMATCH[2]}"
  if [[ "$value" == \"*\" || "$value" == \'*\' ]]; then value="${value:1:${#value}-2}"; fi
  printf -v "$key" '%s' "$value"
done < "$config"
: "${LOG_DIR:?LOG_DIR required}" "${BACKUP_DIR:?BACKUP_DIR required}" "${MAX_SIZE:?MAX_SIZE required}" "${RETENTION_DAYS:?RETENTION_DAYS required}"
need_dir "$LOG_DIR"; uint "$RETENTION_DAYS"
[[ "$MAX_SIZE" =~ ^[0-9]+[ckMG]?$ ]] || die "Invalid MAX_SIZE"
mkdir -p "$BACKUP_DIR"
report="$BACKUP_DIR/large_old_logs.tsv"
find "$LOG_DIR" -type f -name '*.log' -size "+$MAX_SIZE" -mtime "+$RETENTION_DAYS" -printf '%s\t%p\n' > "$report"
printf 'Report: %s\n' "$report"
