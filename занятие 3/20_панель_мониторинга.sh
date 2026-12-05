#!/usr/bin/env bash
set -euo pipefail
die() { printf '%s\n' "$*" >&2; exit 1; }
[[ -r /proc/stat && -r /proc/meminfo && -r /proc/loadavg ]] || die "Linux /proc is required"
[[ -t 0 && -t 1 ]] || die "Run in an interactive terminal"
cpu_sample() { awk '/^cpu / {idle=$5+$6; total=0; for(i=2;i<=9;i++) total+=$i; print total,idle; exit}' /proc/stat; }
read -r previous_total previous_idle < <(cpu_sample)
trap 'printf "\033[?25h\n"' EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
printf '\033[?25l'
while true; do
  read -r total idle < <(cpu_sample)
  delta=$((total-previous_total)); idle_delta=$((idle-previous_idle))
  cpu=0
  if ((delta>0)); then cpu=$((100*(delta-idle_delta)/delta)); fi
  previous_total="$total"; previous_idle="$idle"
  printf '\033[H\033[2JCPU: %s%%\n' "$cpu"
  awk '/MemTotal:/ {total=$2} /MemAvailable:/ {available=$2} END {printf "RAM: %.1f / %.1f MiB\n",(total-available)/1024,total/1024}' /proc/meminfo
  df -h /
  printf 'Load: '; cat /proc/loadavg
  uptime
  printf 'Processes: '; ps -e --no-headers | wc -l
  printf '\nTop 5 processes by CPU:\n'
  ps -eo pid,comm,pcpu,pmem --sort=-pcpu | sed -n '1,6p'
  printf '\nq: exit\n'
  key=""
  if read -r -s -n 1 -t 2 key && [[ "$key" == q ]]; then break; fi
done
