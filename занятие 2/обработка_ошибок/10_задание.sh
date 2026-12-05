set -euo pipefail
input="${1:-employees.csv}"
output_dir="${2:-reports}"
[[ -f "$input" ]] || { echo "File missing: $input" >&2; exit 1; }
mkdir -p -- "$output_dir"
lines="$(wc -l < "$input")"
printf 'line_count\n%s\n' "$lines" > "$output_dir/line_count.csv"
printf 'Report: %s/line_count.csv\n' "$output_dir"
