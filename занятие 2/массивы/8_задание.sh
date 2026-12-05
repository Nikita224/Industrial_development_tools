numbers=(10 50 51 75 100)
sum=0
for n in "${numbers[@]}"; do sum=$((sum+n)); done
printf "%s\n" "$sum"
