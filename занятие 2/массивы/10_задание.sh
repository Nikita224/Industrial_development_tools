mapfile -t users < <(sort -u users.txt)
if (( ${#users[@]} )); then printf '%s\n' "${users[@]}"; fi
