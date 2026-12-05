#!/usr/bin/env bash
set -euo pipefail
die() { printf '%s\n' "$*" >&2; exit 1; }
need_file() { [[ -f "$1" ]] || die "File missing: $1"; }
[[ $# -ge 1 && $# -le 2 ]] || die "Usage: $0 INPUT.csv [OUTPUT_DIRECTORY]"
need_file "$1"
input="$(realpath "$1")"
output="${2:-csv_output}"; mkdir -p "$output"; output="$(realpath "$output")"
[[ "$input" != "$output/clean.csv" && "$input" != "$output/rejected.csv" ]] || die "Output overlaps input"
awk -v clean="$output/clean.csv" -v rejected="$output/rejected.csv" '
function csv_parse(s, a,    i,c,state,n,value) {
    delete a
    n=1; value=""; state=0
    for (i=1; i<=length(s); i++) {
        c=substr(s,i,1)
        if (state==1) {
            if (c=="\"") {
                if (substr(s,i+1,1)=="\"") {value=value "\""; i++}
                else state=2
            } else value=value c
        } else if (state==2) {
            if (c!=",") return -2
            a[n++]=value; value=""; state=0
        } else if (c==",") {
            a[n++]=value; value=""
        } else if (c=="\"") {
            if (value!="") return -2
            state=1
        } else value=value c
    }
    if (state==1) return -1
    a[n]=value
    return n
}
function csv_read(a,    status,line,record,n) {
    status=(getline line)
    if (status<0) {print "Cannot read CSV" > "/dev/stderr"; exit 2}
    if (!status) return 0
    CSV_LINE=NR
    sub(/\r$/, "", line)
    record=line
    while ((n=csv_parse(record,a))==-1) {
        status=(getline line)
        if (status<=0) {print "Unclosed CSV quote at line " CSV_LINE > "/dev/stderr"; exit 2}
        sub(/\r$/, "", line)
        record=record "\n" line
    }
    if (n<0) {print "Invalid CSV at line " CSV_LINE > "/dev/stderr"; exit 2}
    CSV_N=n
    CSV_RAW=record
    return 1
}
function csv_quote(s) {gsub(/"/, "\"\"", s); return "\"" s "\""}
function trim(s) {gsub(/^[[:space:]]+|[[:space:]]+$/, "", s); return s}
function packed(a,n,    i,s) {s=""; for(i=1;i<=n;i++) s=s length(a[i]) ":" a[i]; return s}

BEGIN {
    if(!csv_read(header)) {print "Missing CSV header" > "/dev/stderr";exit 2}
    width=CSV_N
    for(i=1;i<=width;i++) if(tolower(trim(header[i]))=="email") email=i
    if(!email) {print "Missing email column" > "/dev/stderr";exit 2}
    printf "" > clean
    printf "" > rejected
    for(i=1;i<=width;i++) printf "%s%s",(i==1?"":","),csv_quote(header[i]) >> clean
    printf "\n" >> clean
    printf "line,record,reason\n" >> rejected
    while(csv_read(row)) {
        if(trim(CSV_RAW)=="") continue
        n=CSV_N
        row[email]=tolower(trim(row[email]))
        reason=""
        if(n!=width) reason="column_count"
        else if(row[email] !~ /^[^[:space:]@]+@[^[:space:]@]+[.][^[:space:]@]+$/) reason="invalid_email"
        key=packed(row,n)
        if(reason=="" && key in seen) reason="duplicate"
        if(reason=="") seen[key]=1
        if(reason!="") {
            printf "%d,%s,%s\n",CSV_LINE,csv_quote(CSV_RAW),csv_quote(reason) >> rejected
        } else {
            for(i=1;i<=width;i++) printf "%s%s",(i==1?"":","),csv_quote(row[i]) >> clean
            printf "\n" >> clean
        }
    }
    close(clean);close(rejected)
    exit
}
' "$input"
