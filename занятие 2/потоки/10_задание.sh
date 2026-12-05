awk '{print $1}' access.log | sort | uniq -c | sort -nr | head -n 5 | tee top_ip.txt
