mapfile -d '' -t files < <(find . -maxdepth 1 -type f -name '*.log' -print0)
if (( ${#files[@]} )); then printf '%s\n' "${files[@]}"; fi
