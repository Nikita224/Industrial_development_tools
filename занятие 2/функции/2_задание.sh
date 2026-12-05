greet() { printf "Hello, %s!\n" "$1"; }
greet "${1:-Student}"
