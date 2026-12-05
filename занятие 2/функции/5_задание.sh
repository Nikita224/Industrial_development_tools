file_exists() { [[ -f "$1" ]]; }
if file_exists "${1:-app.log}"; then echo "File exists"; else echo "File missing"; exit 1; fi
