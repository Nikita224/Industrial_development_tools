servers=(web db cache)
for server in "${servers[@]}"; do printf "Server: %s\n" "$server"; done
