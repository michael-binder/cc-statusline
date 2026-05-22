#!/usr/bin/env bash
# Claude Code Statusline - Mackay-style bars, branch, reset countdowns

input=$(cat)

# --- Color palette (256-color) ---
reset='\033[0m'
bold='\033[1m'
dim='\033[2m'
label='\033[38;5;110m'        # dim cyan, for "model:" etc.
value='\033[38;5;255m'        # bright white for values
branch_col='\033[38;5;213m'   # magenta for git branch
sep_col='\033[38;5;240m'      # grey for separators
mute='\033[38;5;244m'         # for reset countdown

color_for_pct() {
  local pct="$1"
  if   [ "$pct" -ge 85 ]; then printf '\033[38;5;196m'   # red
  elif [ "$pct" -ge 70 ]; then printf '\033[38;5;208m'   # orange
  else                         printf '\033[38;5;82m'    # green
  fi
}

# Solid-block bar, percentage shown separately after the bar.
make_bar() {
  local pct="$1"
  local width=11
  local filled=$(( (pct * width + 50) / 100 ))
  [ "$filled" -gt "$width" ] && filled=$width
  local out="" i
  for (( i=0; i<width; i++ )); do
    if (( i < filled )); then out+="█"; else out+="░"; fi
  done
  printf "%s" "$out"
}

# Format remaining seconds as "2h13m", "4d 6h", "12m", "now"
fmt_remaining() {
  local secs="$1"
  if [ -z "$secs" ] || [ "$secs" -le 0 ]; then printf "now"; return; fi
  local d=$(( secs / 86400 ))
  local h=$(( (secs % 86400) / 3600 ))
  local m=$(( (secs % 3600) / 60 ))
  if   (( d > 0 )); then printf "%dd %dh" "$d" "$h"
  elif (( h > 0 )); then printf "%dh%02dm" "$h" "$m"
  else                   printf "%dm" "$m"
  fi
}

# Convert ISO-8601 or epoch string to seconds remaining (echo empty on failure)
secs_until() {
  local ts="$1"
  [ -z "$ts" ] && return
  local target now
  if [[ "$ts" =~ ^[0-9]+$ ]]; then
    target="$ts"
  else
    # Strip fractional seconds; try with and without trailing Z
    local clean="${ts%.*}"
    clean="${clean%Z}"
    target=$(date -j -u -f "%Y-%m-%dT%H:%M:%S" "$clean" +%s 2>/dev/null) \
      || target=$(date -j -u -f "%Y-%m-%dT%H:%M:%SZ" "$ts" +%s 2>/dev/null) \
      || return
  fi
  now=$(date +%s)
  echo $(( target - now ))
}

parts=()

# --- Model ---
model_name=$(echo "$input" | jq -r '.model.display_name // empty')
[ -n "$model_name" ] && parts+=("$(printf "${label}model${sep_col}:${reset} ${bold}${value}%s${reset}" "$model_name")")

# --- Effort ---
effort_level=$(echo "$input" | jq -r '.effort.level // empty')
[ -n "$effort_level" ] && parts+=("$(printf "${label}effort${sep_col}:${reset} ${bold}${value}%s${reset}" "$effort_level")")

# --- Git branch ---
cwd=$(echo "$input" | jq -r '.workspace.current_dir // .cwd // empty')
if [ -n "$cwd" ]; then
  branch=$(git -C "$cwd" symbolic-ref --quiet --short HEAD 2>/dev/null \
        || git -C "$cwd" rev-parse --short HEAD 2>/dev/null)
  [ -n "$branch" ] && parts+=("$(printf "${branch_col}⎇ %s${reset}" "$branch")")
fi

# --- 5-hour limit ---
five_pct=$(echo "$input" | jq -r '.rate_limits.five_hour.used_percentage // empty')
if [ -n "$five_pct" ]; then
  five_int=$(printf '%.0f' "$five_pct")
  col=$(color_for_pct "$five_int")
  bar=$(make_bar "$five_int")
  five_reset=$(echo "$input" | jq -r '
    .rate_limits.five_hour.resets_at //
    .rate_limits.five_hour.reset_at //
    .rate_limits.five_hour.resets // empty')
  remaining=""
  if [ -n "$five_reset" ]; then
    s=$(secs_until "$five_reset")
    [ -n "$s" ] && remaining=" ${mute}· $(fmt_remaining "$s")${reset}"
  fi
  parts+=("$(printf "${label}5h${sep_col}:${reset} ${col}${bold}%s${reset} ${col}%3d%%${reset}%b" "$bar" "$five_int" "$remaining")")
fi

# --- 7-day limit ---
week_pct=$(echo "$input" | jq -r '.rate_limits.seven_day.used_percentage // empty')
if [ -n "$week_pct" ]; then
  week_int=$(printf '%.0f' "$week_pct")
  col=$(color_for_pct "$week_int")
  bar=$(make_bar "$week_int")
  week_reset=$(echo "$input" | jq -r '
    .rate_limits.seven_day.resets_at //
    .rate_limits.seven_day.reset_at //
    .rate_limits.seven_day.resets // empty')
  remaining=""
  if [ -n "$week_reset" ]; then
    s=$(secs_until "$week_reset")
    [ -n "$s" ] && remaining=" ${mute}· $(fmt_remaining "$s")${reset}"
  fi
  parts+=("$(printf "${label}7d${sep_col}:${reset} ${col}${bold}%s${reset} ${col}%3d%%${reset}%b" "$bar" "$week_int" "$remaining")")
fi

# --- Context window ---
ctx_pct=$(echo "$input" | jq -r '.context_window.used_percentage // empty')
if [ -n "$ctx_pct" ]; then
  ctx_int=$(printf '%.0f' "$ctx_pct")
  col=$(color_for_pct "$ctx_int")
  bar=$(make_bar "$ctx_int")
  parts+=("$(printf "${label}ctx${sep_col}:${reset} ${col}${bold}%s${reset} ${col}%3d%%${reset}" "$bar" "$ctx_int")")
fi

# --- Join ---
if [ "${#parts[@]}" -gt 0 ]; then
  out=""
  for (( i=0; i<${#parts[@]}; i++ )); do
    [ "$i" -gt 0 ] && out="${out}$(printf " ${sep_col}·${reset} ")"
    out="${out}${parts[$i]}"
  done
  printf "%b" "$out"
fi
