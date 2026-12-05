awk '{sum += $3} END {if (NR) print sum/NR; else print "No employees" > "/dev/stderr"}' employees.txt
