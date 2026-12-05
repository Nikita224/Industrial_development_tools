double() { local result=$(($1*2)); printf "%s\n" "$result"; }
double "${1:-5}"
