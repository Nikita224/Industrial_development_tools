#!/usr/bin/env bash
set -euo pipefail
project="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source "$project/config.sh"
csv_parser=$(cat <<'CSV_PARSER'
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
function csv_write(a,n,    i) {
    for (i=1;i<=n;i++) printf "%s%s", (i==1 ? "" : ","),csv_quote(a[i])
    printf "\n"
}
function trim(s) {gsub(/^[[:space:]]+|[[:space:]]+$/, "", s); return s}
function packed(a,n,    i,s) {s=""; for(i=1;i<=n;i++) s=s length(a[i]) ":" a[i]; return s}
CSV_PARSER
)
csv_processor=$(cat <<'CSV_PROCESSOR'
function as_set(s,a,    tmp,n,i) {
    n=split(s,tmp,/\|/)
    for(i=1;i<=n;i++) if(tmp[i]!="") a[tmp[i]]=1
}
function dictionary(s,a,    entries,pair,n,i) {
    n=split(s,entries,/\|/)
    for(i=1;i<=n;i++) {split(entries[i],pair,":"); a[pair[1]]=pair[2]}
}
function absent(s) {return trim(s) in nulls}
function issue(s) {issues=issues (issues==""?"":";") s; schema_bad=1}
function required_error(line,field,kind,value) {
    required_errors++
    if(mode=="required") {
        result[1]=file;result[2]=line;result[3]=field;result[4]=kind;result[5]=value
        csv_write(result,5)
    }
}
function normalized(value,field,    lower) {
    if(field in ids) return value
    value=trim(value); gsub(/[[:space:]]+/," ",value)
    if(absent(value)) return value
    if(field in emails) value=tolower(value)
    lower=tolower(value)
    if(field in countries) {
        if(lower in country_map) value=country_map[lower]
        else if(value in country_map) value=country_map[value]
    }
    if(field in statuses) {
        if(lower in status_map) value=status_map[lower]
        else if(value in status_map) value=status_map[value]
    }
    return value
}
BEGIN {
    mode=ENVIRON["CSV_MODE"]; file=ENVIRON["CSV_FILE"]
    as_set(ENVIRON["CSV_REQUIRED"],required)
    as_set(ENVIRON["CSV_KEYS"],keys)
    key_n=split(ENVIRON["CSV_KEYS"],key_fields,/\|/)
    as_set(ENVIRON["CSV_IDS"],ids)
    as_set(ENVIRON["CSV_EMAIL_FIELDS"],emails)
    as_set(ENVIRON["CSV_COUNTRY_FIELDS"],countries)
    as_set(ENVIRON["CSV_STATUS_FIELDS"],statuses)
    as_set(ENVIRON["CSV_NULL_MARKERS"],nulls);nulls[""]=1
    dictionary(ENVIRON["CSV_COUNTRY_MAP"],country_map)
    dictionary(ENVIRON["CSV_STATUS_MAP"],status_map)
    if(!csv_read(header)) {
        if(mode=="schema") {
            result[1]=file;result[2]=0;result[3]="";result[4]="empty_file";csv_write(result,4)
        } else if(mode=="quality") {
            result[1]=file;for(i=2;i<=9;i++)result[i]=0;result[5]="100.00";csv_write(result,9)
        }
        exit
    }
    width=CSV_N
    for(i=1;i<=width;i++) {
        field=trim(header[i]); fields[i]=field
        columns=columns (i==1?"":"|") field
        if(field=="") issue("empty_header:" i)
        if(field in col) issue("duplicate_header:" field)
        col[field]=i
    }
    if(packed(fields,width)!=ENVIRON["CSV_BASELINE"]) issue("schema_mismatch")
    for(field in required) if(!(field in col)) {
        issue("missing_required_column:" field)
        if(mode=="required") required_error(1,field,"missing_column","")
    }
    key_available=(ENVIRON["CSV_KEYS"]!="")
    for(i=1;i<=key_n;i++) if(!(key_fields[i] in col)) key_available=0
    if(mode=="normalize" || mode=="nulls") csv_write(header,width)
    while(csv_read(row)) {
        if(trim(CSV_RAW)=="") continue
        n=CSV_N; total++
        row_problem=0
        if(n!=width) {
            row_schema[total]=1; row_problem=1
            if(mode=="required") required_error(CSV_LINE,"","column_count",n)
        }
        for(field in required) {
            if(!(field in col)) {
                row_problem=1; required_errors++
            } else if(absent(row[col[field]])) {
                row_problem=1
                required_error(CSV_LINE,field,"missing_value",row[col[field]])
            }
        }
        bad[total]=row_problem
        full=packed(row,n)
        full_count[full]++
        full_lines[full]=full_lines[full] (full_count[full]==1?"":"|") CSV_LINE
        record_full[total]=full
        if(key_available) {
            delete key_values
            key_display=""
            for(i=1;i<=key_n;i++) {
                key_values[i]=row[col[key_fields[i]]]
                key_display=key_display (i==1?"":"|") key_fields[i] "=" key_values[i]
            }
            key=packed(key_values,key_n)
            key_count[key]++
            key_text[key]=key_display
            key_lines[key]=key_lines[key] (key_count[key]==1?"":"|") CSV_LINE
            pair=length(key) ":" key full
            if(!(pair in variant)) {variant[pair]=1; variants[key]++}
            record_key[total]=key
            full_key[full]=key_display
        }
        if(mode=="normalize" || mode=="nulls") {
            for(i=1;i<=n;i++) {
                field=fields[i]
                missing=absent(row[i])
                if(missing) null_count[i]++
                value=normalized(row[i],field)
                if(mode=="nulls" && missing && !(field in ids)) value=(field in required?"NULL":"")
                row[i]=value
            }
            csv_write(row,n)
        }
    }
    if(mode=="schema") {
        for(i in row_schema) width_errors++
        if(width_errors) issue("invalid_record_width:" width_errors)
        result[1]=file;result[2]=width;result[3]=columns;result[4]=(issues==""?"OK":issues)
        csv_write(result,4)
    } else if(mode=="duplicates") {
        for(full in full_count) if(full_count[full]>1) {
            result[1]=file;result[2]="full_duplicate";result[3]=full_key[full];result[4]=full_count[full];result[5]=full_lines[full]
            csv_write(result,5)
        }
        for(key in variants) if(variants[key]>1) {
            result[1]=file;result[2]="key_conflict";result[3]=key_text[key];result[4]=key_count[key];result[5]=key_lines[key]
            csv_write(result,5)
        }
    } else if(mode=="quality") {
        for(i=1;i<=total;i++) {
            duplicate=(full_count[record_full[i]]>1)
            conflict=(key_available && variants[record_key[i]]>1)
            schema_error=(schema_bad || row_schema[i])
            duplicates+=duplicate;conflicts+=conflict;schema_errors+=schema_error
            if(bad[i] || duplicate || conflict || schema_error) problems++
        }
        result[1]=file;result[2]=total+0;result[3]=problems+0;result[4]=total-problems
        result[5]=sprintf("%.2f",total?100*(total-problems)/total:100)
        result[6]=required_errors+0;result[7]=duplicates+0;result[8]=conflicts+0;result[9]=schema_errors+0
        csv_write(result,9)
    } else if(mode=="nulls") {
        report=ENVIRON["CSV_NULL_REPORT"]
        for(i=1;i<=width;i++)
            printf "%s,%s,%d,%s\n",csv_quote(file),csv_quote(fields[i]),null_count[i],(fields[i] in required?"true":"false") >> report
        for(field in required) if(!(field in col))
            printf "%s,%s,%d,true\n",csv_quote(file),csv_quote(field),total >> report
        close(report)
    }
    exit
}
CSV_PROCESSOR
)
csv_schema=$(cat <<'CSV_SCHEMA'
BEGIN {
    if(csv_read(header)) {
        for(i=1;i<=CSV_N;i++) header[i]=trim(header[i])
        printf "%s",packed(header,CSV_N)
    }
    exit
}
CSV_SCHEMA
)
source_dir="$(realpath "${1:-$project/data/raw}")"
[[ -d "$source_dir" ]] || exit 1
report="$(realpath -m "${2:-$project/reports/quality_report.csv}")"
[[ "$report" != "$source_dir" && "$report" != "$source_dir/"* ]] || exit 1
mkdir -p "$(dirname "$report")"
printf '%s\n' 'file,total_records,problem_records,correct_records,quality_percent,required_errors,duplicate_records,key_conflict_records,schema_error_records' > "$report"
export CSV_MODE="quality"
export CSV_NULL_MARKERS="$NULL_MARKERS"
export CSV_EMAIL_FIELDS="$EMAIL_FIELDS" CSV_COUNTRY_FIELDS="$COUNTRY_FIELDS" CSV_STATUS_FIELDS="$STATUS_FIELDS"
export CSV_COUNTRY_MAP="$COUNTRY_MAP" CSV_STATUS_MAP="$STATUS_MAP"
declare -A baselines=()
while IFS= read -r -d '' file; do
  name="$(basename "$file")"
  export CSV_FILE="${file#"$source_dir"/}"
  export CSV_REQUIRED="$(table_required_fields "$name")"
  export CSV_KEYS="$(table_key_fields "$name")"
  export CSV_IDS="$(table_id_fields "$name")"
  if [[ -f "$source_dir/$name" ]]; then baseline="$source_dir/$name"
  else
    if [[ ! -v baselines["$name"] ]]; then baselines["$name"]="$file"; fi
    baseline="${baselines[$name]}"
  fi
  CSV_BASELINE="$(awk -f <(printf '%s\n' "$csv_parser") -f <(printf '%s\n' "$csv_schema") "$baseline")"
  export CSV_BASELINE
  awk -f <(printf '%s\n' "$csv_parser") -f <(printf '%s\n' "$csv_processor") "$file" >> "$report"
done < <(find "$source_dir" -type d \( -name clean -o -name reports \) -prune -o -type f -iname '*.csv' -print0 | sort -z)
