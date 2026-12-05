if ls -- "${1:-missing-file}"; then echo "Success"; else echo "Command failed" >&2; fi
