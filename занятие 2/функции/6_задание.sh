check_directory() { if [[ -d "$1" ]]; then echo "Directory exists"; else echo "Directory missing"; return 1; fi; }
check_directory "${1:-.}"
