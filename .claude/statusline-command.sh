#!/bin/bash
input=$(cat)

# Parse the JSON with bash regexes so jq is not required
re='"model"[[:space:]]*:[[:space:]]*\{[^{}]*"display_name"[[:space:]]*:[[:space:]]*"([^"]*)"'
MODEL="unknown"; [[ $input =~ $re ]] && MODEL="${BASH_REMATCH[1]}"

re='"current_dir"[[:space:]]*:[[:space:]]*"([^"]*)"'
DIR=""; [[ $input =~ $re ]] && DIR="${BASH_REMATCH[1]}"
DIR="${DIR//\\\\//}"  # JSON-escaped Windows backslashes to /

re='"total_cost_usd"[[:space:]]*:[[:space:]]*([0-9.eE+-]+)'
COST=0; [[ $input =~ $re ]] && COST="${BASH_REMATCH[1]}"

re='"total_duration_ms"[[:space:]]*:[[:space:]]*([0-9]+)'
DURATION_MS=0; [[ $input =~ $re ]] && DURATION_MS="${BASH_REMATCH[1]}"

# Read used_percentage only from context_window (rate_limits has the same key).
# PCT stays empty when the value is missing or null.
PCT=""
re='"context_window"[[:space:]]*:[[:space:]]*\{(([^{}]|\{[^{}]*\})*)\}'
if [[ $input =~ $re ]]; then
    context="${BASH_REMATCH[1]}"
    re='"used_percentage"[[:space:]]*:[[:space:]]*([0-9]+)'
    [[ $context =~ $re ]] && PCT="${BASH_REMATCH[1]}"
fi

CYAN='\033[36m'; GREEN='\033[32m'; YELLOW='\033[33m'; RED='\033[31m'; RESET='\033[0m'

# Pick bar color based on context usage
if [ "${PCT:-0}" -ge 90 ]; then BAR_COLOR="$RED"
elif [ "${PCT:-0}" -ge 70 ]; then BAR_COLOR="$YELLOW"
else BAR_COLOR="$GREEN"; fi

FILLED=$((${PCT:-0} / 10)); [ "$FILLED" -gt 10 ] && FILLED=10
EMPTY=$((10 - FILLED))
printf -v FILL "%${FILLED}s"; printf -v PAD "%${EMPTY}s"
BAR="${FILL// /█}${PAD// /░}"

MINS=$((DURATION_MS / 60000)); SECS=$(((DURATION_MS % 60000) / 1000))

BRANCH=""
git --no-optional-locks rev-parse --git-dir > /dev/null 2>&1 && BRANCH=" | 🌿 $(git --no-optional-locks branch --show-current 2>/dev/null)"

echo -e "${CYAN}[$MODEL]${RESET} 📁 ${DIR##*/}$BRANCH"
COST_FMT=$(printf '$%.2f' "$COST")
echo -e "${BAR_COLOR}${BAR}${RESET} ${PCT:---}% context |${YELLOW}${COST_FMT}${RESET} | ⏱️ ${MINS}m ${SECS}s"