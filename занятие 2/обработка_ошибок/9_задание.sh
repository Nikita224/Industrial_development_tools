set -euo pipefail
temp_file="$(mktemp)"
trap 'rm -f -- "$temp_file"' EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
printf 'temporary data\n' > "$temp_file"
cat "$temp_file"
