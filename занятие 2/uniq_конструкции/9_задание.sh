awk '{print $1}' access.log | sort | uniq -c
