servers=(web db cache)
found=false
for server in "${servers[@]}"; do
  if [[ "$server" == db ]]; then found=true; break; fi
done
printf 'db found: %s\n' "$found"
