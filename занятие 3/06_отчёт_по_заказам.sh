#!/usr/bin/env bash
set -euo pipefail
die() { printf '%s\n' "$*" >&2; exit 1; }
need_file() { [[ -f "$1" ]] || die "File missing: $1"; }
input="${1:-orders.csv}"; need_file "$input"
awk '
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
function trim(s) {gsub(/^[[:space:]]+|[[:space:]]+$/, "", s); return s}


BEGIN {
    if (!csv_read(header)) exit 0
    for(i=1;i<=CSV_N;i++) col[trim(header[i])]=i
    split("date user product price status",required," ")
    for(i in required) if(!(required[i] in col)) {print "Missing column: " required[i] > "/dev/stderr"; exit 2}
    while(csv_read(row)) {
        status=toupper(trim(row[col["status"]]))
        if(status=="FAILED") {failed++; continue}
        if(status!="SUCCESS") continue
        value=trim(row[col["price"]])
        if(value !~ /^[0-9]+([.][0-9][0-9]?)?$/) {print "Invalid price at line " CSV_LINE > "/dev/stderr";exit 2}
        cents=int(value*100+0.5); total+=cents; count++
        spending[row[col["user"]]]+=cents
    }
    printf "Revenue: %.2f\nAverage successful order: %.2f\nFAILED: %d\n",total/100,(count?total/count/100:0),failed
    print "Top 5 buyers by successful order total:"
    for(rank=1;rank<=5;rank++) {
        best=""; found=0
        for(user in spending) if(!found || spending[user]>spending[best] || (spending[user]==spending[best] && user<best)) {best=user;found=1}
        if(!found) break
        printf "%s %.2f\n",best,spending[best]/100
        delete spending[best]
    }
    exit
}
' "$input"
