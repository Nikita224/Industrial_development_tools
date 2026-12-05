awk '$2 == "IT" {count++} END {print count+0}' employees.txt
