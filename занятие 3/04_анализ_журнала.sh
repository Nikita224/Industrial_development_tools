#!/usr/bin/env bash
set -euo pipefail
die() { printf '%s\n' "$*" >&2; exit 1; }
need_file() { [[ -f "$1" ]] || die "File missing: $1"; }
input="${1:-app.log}"; need_file "$input"
temp_dir="$(mktemp -d)"
trap 'rm -rf -- "$temp_dir"' EXIT
awk -v errors="$temp_dir/errors" -v hours="$temp_dir/hours" '
{
    level=""; pos=0
    for(i=1;i<=NF;i++) if($i ~ /^(INFO|WARN|WARNING|ERROR)$/) {level=$i;pos=i;break}
    if(level=="WARNING") level="WARN"
    if(level!="") count[level]++
    if(level=="ERROR") {
        message=""
        for(i=pos+1;i<=NF;i++) message=message (i==pos+1?"":" ") $i
        print message >> errors
        for(i=1;i<=NF;i++) if($i ~ /^[0-9][0-9]:[0-9][0-9]:/) {print substr($i,1,2) >> hours;break}
    }
}
END {printf "INFO %d\nWARN %d\nERROR %d\n",count["INFO"],count["WARN"],count["ERROR"]}
' "$input"
touch "$temp_dir/errors" "$temp_dir/hours"
printf '\nTop 5 errors:\n'
sort "$temp_dir/errors" | uniq -c | sort -nr | sed -n '1,5p'
printf '\nErrors by hour:\n'
sort "$temp_dir/hours" | uniq -c | sort -nr
