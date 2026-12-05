if [[ ! -f "${1:-app.log}" ]]; then echo "File missing" >&2; exit 1; fi
