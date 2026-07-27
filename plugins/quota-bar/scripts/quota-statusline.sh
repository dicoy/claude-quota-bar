#!/bin/bash
# statusLine script: shows 5-hour and 7-day Claude usage quota remaining.
set -u
# Force "." as the decimal point for printf %f parsing regardless of the
# user's locale (e.g. es_AR/de_DE use "," and would reject "92.4").
export LC_NUMERIC=C

if ! command -v jq >/dev/null 2>&1; then
  echo "quota-bar: jq is required (install jq to see the quota bar)"
  exit 0
fi

# Which window(s) to display: "both" (default), "five", or "seven".
# Set via the statusLine command, e.g. ".../quota-statusline.sh --show=five".
show_mode="both"
for arg in "$@"; do
  case "$arg" in
    --show=*) show_mode="${arg#--show=}" ;;
  esac
done
show_five=true
show_seven=true
case "$show_mode" in
  five|5h|five_hour) show_seven=false ;;
  seven|7d|seven_day) show_five=false ;;
esac

input=$(cat)

five_pct=$(printf '%s' "$input" | jq -r '.rate_limits.five_hour.used_percentage // empty')
five_reset=$(printf '%s' "$input" | jq -r '.rate_limits.five_hour.resets_at // empty')
week_pct=$(printf '%s' "$input" | jq -r '.rate_limits.seven_day.used_percentage // empty')
week_reset=$(printf '%s' "$input" | jq -r '.rate_limits.seven_day.resets_at // empty')

want_five=false
want_seven=false
[ "$show_five" = true ] && [ -n "$five_pct" ] && want_five=true
[ "$show_seven" = true ] && [ -n "$week_pct" ] && want_seven=true

if [ "$want_five" = false ] && [ "$want_seven" = false ]; then
  echo "quota-bar: rate limit data unavailable (Claude Pro/Max only, appears after the first response)"
  exit 0
fi

ESC=$'\033'
RESET="${ESC}[0m"
WIDTH=10

# Foreground SGR code (text / top half of a merged cell) for a usage percentage.
fg_code() {
  local p=$1
  if [ "$p" -ge 80 ]; then printf 31   # red
  elif [ "$p" -ge 50 ]; then printf 33 # yellow
  else printf 32                        # green
  fi
}

# Background SGR code (bottom half of a merged cell) for a usage percentage.
bg_code() {
  local p=$1
  if [ "$p" -ge 80 ]; then printf 41
  elif [ "$p" -ge 50 ]; then printf 43
  else printf 42
  fi
}

filled_cells() {
  local pct_int=$1
  local filled=$(( (pct_int * WIDTH + 50) / 100 ))
  [ "$filled" -gt "$WIDTH" ] && filled=$WIDTH
  [ "$filled" -lt 0 ] && filled=0
  printf '%d' "$filled"
}

# Single-row bar for when only one of the two windows is available.
make_bar_single() {
  local pct_int=$1 filled empty i bar=""
  filled=$(filled_cells "$pct_int")
  empty=$((WIDTH - filled))
  for ((i = 0; i < filled; i++)); do bar+="█"; done
  for ((i = 0; i < empty; i++)); do bar+="░"; done
  printf '%s' "$bar"
}

# Two bars stacked into one row: each cell is "▀" (upper-half block) whose
# foreground paints the top pixel (5h) and background paints the bottom
# pixel (7d), so a single line of text shows both bars at full resolution.
make_bar_dual() {
  local top_pct=$1 bottom_pct=$2
  local top_filled bottom_filled top_fg bottom_bg
  top_filled=$(filled_cells "$top_pct")
  bottom_filled=$(filled_cells "$bottom_pct")
  top_fg=$(fg_code "$top_pct")
  bottom_bg=$(bg_code "$bottom_pct")
  local out="" i fg bg
  for ((i = 0; i < WIDTH; i++)); do
    if [ "$i" -lt "$top_filled" ]; then fg=$top_fg; else fg=90; fi   # bright black = empty track
    if [ "$i" -lt "$bottom_filled" ]; then bg=$bottom_bg; else bg=100; fi
    out+="${ESC}[${fg};${bg}m▀"
  done
  out+="$RESET"
  printf '%s' "$out"
}

format_countdown() {
  local resets_at=$1 now diff d h m
  now=$(date +%s)
  diff=$(( resets_at - now ))
  [ "$diff" -lt 0 ] && diff=0
  d=$(( diff / 86400 ))
  h=$(( (diff % 86400) / 3600 ))
  m=$(( (diff % 3600) / 60 ))
  if [ "$d" -gt 0 ]; then
    printf '%dd%dh' "$d" "$h"
  else
    printf '%dh%dm' "$h" "$m"
  fi
}

out=""

if [ "$want_five" = true ] && [ "$want_seven" = true ]; then
  five_int=$(printf '%.0f' "$five_pct")
  week_int=$(printf '%.0f' "$week_pct")
  bar=$(make_bar_dual "$five_int" "$week_int")
  five_color="${ESC}[$(fg_code "$five_int")m"
  week_color="${ESC}[$(fg_code "$week_int")m"
  five_countdown=""
  week_countdown=""
  [ -n "$five_reset" ] && five_countdown=" (resets $(format_countdown "$five_reset"))"
  [ -n "$week_reset" ] && week_countdown=" (resets $(format_countdown "$week_reset"))"
  out="[${bar}] 5h ${five_color}${five_int}%${RESET}${five_countdown} · 7d ${week_color}${week_int}%${RESET}${week_countdown}"
elif [ "$want_five" = true ]; then
  five_int=$(printf '%.0f' "$five_pct")
  bar=$(make_bar_single "$five_int")
  color="${ESC}[$(fg_code "$five_int")m"
  countdown=""
  [ -n "$five_reset" ] && countdown=" (resets $(format_countdown "$five_reset"))"
  out="5h ${color}[${bar}] ${five_int}%${RESET}${countdown}"
elif [ "$want_seven" = true ]; then
  week_int=$(printf '%.0f' "$week_pct")
  bar=$(make_bar_single "$week_int")
  color="${ESC}[$(fg_code "$week_int")m"
  countdown=""
  [ -n "$week_reset" ] && countdown=" (resets $(format_countdown "$week_reset"))"
  out="7d ${color}[${bar}] ${week_int}%${RESET}${countdown}"
fi

printf '%s\n' "$out"
