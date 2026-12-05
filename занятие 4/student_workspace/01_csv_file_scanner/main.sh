#!/usr/bin/env bash
set -euo pipefail
project="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

source_dir="$(realpath "${1:-$project/data/raw}")"
[[ -d "$source_dir" ]] || exit 1
report="$(realpath -m "${2:-$project/reports/files_report.csv}")"
[[ "$report" != "$source_dir" && "$report" != "$source_dir/"* ]] || exit 1
mkdir -p "$(dirname "$report")"
printf '%s\n' 'file_name,relative_path,size_bytes,line_count,modified_at' > "$report"
csv_field() { local value="${1//\"/\"\"}"; printf '"%s"' "$value"; }
while IFS= read -r -d '' file; do
  {
    csv_field "$(basename "$file")"; printf ','
    csv_field "${file#"$source_dir"/}"; printf ','
    printf '%s,%s,' "$(stat -c %s -- "$file")" "$(awk 'END {print NR+0}' "$file")"
    csv_field "$(stat -c %y -- "$file")"; printf '\n'
  } >> "$report"
done < <(find "$source_dir" -type d \( -name clean -o -name reports \) -prune -o -type f -iname '*.csv' ! -empty -print0 | sort -z)
