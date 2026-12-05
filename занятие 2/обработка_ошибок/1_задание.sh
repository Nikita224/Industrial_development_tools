ls -- "${1:-.}"
status=$?
printf "Exit code: %s\n" "$status"
