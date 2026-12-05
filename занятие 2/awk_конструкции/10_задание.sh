awk '{count[$2]++} END {for (department in count) print department, count[department]}' employees.txt | sort
