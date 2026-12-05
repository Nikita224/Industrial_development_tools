awk 'NR == 1 || $3 > max {max=$3; name=$1} END {if (NR) print name, max}' employees.txt
