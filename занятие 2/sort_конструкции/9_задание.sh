awk '/ERROR/ { for (i=1; i<=NF; i++) if ($i=="ERROR") {print $(i+1); break} }' app.log | sort | uniq -c | sort -nr
