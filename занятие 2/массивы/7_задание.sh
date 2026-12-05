numbers=(10 50 51 75 100)
for n in "${numbers[@]}"; do if (( n > 50 )); then printf "%s\n" "$n"; fi; done
