#!/bin/sh
# CPU usage for the tmux status bar, sampled from /proc/stat.
# Uses the delta between status refreshes, so no busy loop or top parsing.
set -eu

state_dir="${HOME}/.cache/tmux"
state_file="${state_dir}/cpu-usage"

read_cpu() {
  awk '/^cpu / {
    total = 0
    for (i = 2; i <= NF; i++) total += $i
    idle = $5 + $6
    print total, idle
    exit
  }' /proc/stat
}

set -- $(read_cpu)
total=$1
idle=$2

mkdir -p "$state_dir"

if [ -f "$state_file" ]; then
  read -r prev_total prev_idle < "$state_file" || prev_total=""
  if [ -n "${prev_total:-}" ]; then
    d_total=$((total - prev_total))
    d_idle=$((idle - prev_idle))
    if [ "$d_total" -gt 0 ]; then
      used=$((d_total - d_idle))
      pct=$(((100 * used + d_total / 2) / d_total))
      printf '%d%%' "$pct"
    else
      printf '0%%'
    fi
  else
    printf '0%%'
  fi
else
  printf '0%%'
fi

printf '%s %s\n' "$total" "$idle" > "$state_file"
