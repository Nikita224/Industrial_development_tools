count_events() {
  local status=0
  grep -F -w -c -- "$2" "$1" || status=$?
  if (( status > 1 )); then return "$status"; fi
}
count_events "${1:-app.log}" "${2:-ERROR}"
