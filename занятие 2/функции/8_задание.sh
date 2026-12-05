search() { find "$1" -type f -name "*.${2#.}"; }
search "${1:-.}" "${2:-log}"
