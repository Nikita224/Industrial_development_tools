#!/usr/bin/env bash
set -euo pipefail
die() { printf '%s\n' "$*" >&2; exit 1; }
need_file() { [[ -f "$1" ]] || die "File missing: $1"; }
uint() { [[ "$1" =~ ^[0-9]+$ ]] || die "Expected nonnegative integer: $1"; }
[[ $# == 2 ]] || die "Usage: $0 LOG THRESHOLD"
need_file "$1"; uint "$2"
awk -v limit="$2" '
{
    error=0; minute=""; date=""
    for(i=1;i<=NF;i++) {
        if($i=="ERROR") error=1
        if($i ~ /^[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]$/) date=$i
        if($i ~ /^[0-9][0-9]:[0-9][0-9]:/) minute=substr($i,1,5)
    }
    if(error && minute!="") count[date " " minute]++
}
END {for(minute in count) if(count[minute]>limit) print "ALERT",minute,count[minute]}
' "$1" | sort
