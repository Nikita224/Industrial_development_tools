count_lines() { wc -l < "$1"; }
count_lines "${1:-app.log}"
