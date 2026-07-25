#!/usr/bin/env bash
set -uo pipefail

# http-prompt — Interactive HTTP request builder
# Build, send, and replay HTTP requests from the command line.
# No config files, no state — just prompt chaining.

COMMAND="curl -s"
OUTPUT_CMD="cat"
METHOD="GET"
BODY=""
HEADERS=()
URL=""

# ── Colors ──────────────────────────────────────────────────────────

if [ -t 1 ]; then
    BOLD='\033[1m'; DIM='\033[2m'; GREEN='\033[0;32m'
    BLUE='\033[0;34m'; CYAN='\033[0;36m'; YELLOW='\033[0;33m'
    RED='\033[0;31m'; NC='\033[0m'
else
    BOLD=''; DIM=''; GREEN=''; BLUE=''; CYAN=''; YELLOW=''; RED=''; NC=''
fi

# ── Help ─────────────────────────────────────────────────────────────

show_help() {
    cat <<EOF
${BOLD}http-prompt${NC} — Interactive HTTP request builder

${BOLD}Usage:${NC}
  bash http-prompt.sh          Interactive mode
  bash http-prompt.sh <url>    Start with a URL
  bash http-prompt.sh --help   Show this help

${BOLD}Commands (type at prompt):${NC}
  GET|POST|PUT|PATCH|DELETE <url>     Set method and URL
  header <key>: <value>               Add a request header
  body <text>                          Set request body
  json <json>                          Set JSON body + Content-Type
  send                                 Execute the request
  last                                 Re-run the last request
  copy                                 Show the curl command (copy-paste ready)
  clear                                Reset everything
  help                                 Show this help
  quit|exit                            Exit
EOF
}

# ── Prompt ───────────────────────────────────────────────────────────

prompt() {
    local ps1="${BOLD}http${NC} "
    [ -n "$METHOD" ] && ps1+="${BLUE}$METHOD${NC} "
    [ -n "$URL" ] && ps1+="${CYAN}$URL${NC} "
    [ -n "$BODY" ] && ps1+="${DIM}(body: ${#BODY} chars)${NC} "
    [ ${#HEADERS[@]} -gt 0 ] && ps1+="${DIM}(h:${#HEADERS[@]})${NC} "
    echo -ne "\n${ps1}→ "
}

# ── Build curl command ──────────────────────────────────────────────

build_cmd() {
    local cmd="curl -s -w \"\\n${DIM}--- HTTP %{http_code} · %{time_total}s ---${NC}\\n\""
    cmd+=" -X $METHOD"

    if [ "$METHOD" != "GET" ] && [ -n "$BODY" ]; then
        local escaped
        escaped=$(printf '%s' "$BODY" | sed 's/"/\\"/g')
        cmd+=" -d \"$escaped\""
    fi

    for h in "${HEADERS[@]}"; do
        local escaped_h
        escaped_h=$(printf '%s' "$h" | sed 's/"/\\"/g')
        cmd+=" -H \"$escaped_h\""
    done

    cmd+=" \"$URL\""
    echo "$cmd"
}

# ── Execute ──────────────────────────────────────────────────────────

send_request() {
    if [ -z "$URL" ]; then
        echo -e "${RED}No URL set. Use: GET|POST <url>${NC}"
        return
    fi

    local cmd
    cmd=$(build_cmd)
    LAST_CMD="$cmd"
    LAST_URL="$URL"
    LAST_METHOD="$METHOD"
    LAST_BODY="$BODY"
    LAST_HEADERS=("${HEADERS[@]}")

    echo -e "${DIM}→${NC} ${BLUE}$METHOD${NC} ${CYAN}$URL${NC}"
    [ ${#HEADERS[@]} -gt 0 ] && echo -e "${DIM}  Headers:${NC}" && for h in "${HEADERS[@]}"; do echo "    $h"; done
    [ -n "$BODY" ] && echo -e "${DIM}  Body:${NC} ${BODY:0:200}"

    echo -e "${DIM}$(printf '%*s' 50 | tr ' ' '─')${NC}"

    # Execute the curl
    eval "$cmd"

    echo -e "${DIM}$(printf '%*s' 50 | tr ' ' '─')${NC}"
}

# ── Parse input ─────────────────────────────────────────────────────

parse() {
    local input="$1"
    local lower
    lower=$(echo "$input" | tr '[:upper:]' '[:lower:]')

    case "$lower" in
        quit|exit) echo -e "${DIM}bye${NC}"; exit 0 ;;
        help) show_help; return ;;
        send) send_request; return ;;
        last)
            if [ -n "$LAST_CMD" ]; then
                URL="$LAST_URL"
                METHOD="$LAST_METHOD"
                BODY="$LAST_BODY"
                HEADERS=("${LAST_HEADERS[@]}")
                send_request
            else
                echo -e "${DIM}No previous request.${NC}"
            fi
            return ;;
        copy)
            if [ -n "$LAST_CMD" ]; then
                echo -e "\n${GREEN}${LAST_CMD}${NC}\n"
            else
                echo -e "${DIM}No previous request.${NC}"
            fi
            return ;;
        clear)
            METHOD="GET"; BODY=""; HEADERS=(); URL=""
            echo -e "${DIM}Cleared.${NC}"
            return ;;
    esac

    # Method + URL: "GET https://api.example.com/endpoint"
    if [[ "$input" =~ ^(GET|POST|PUT|PATCH|DELETE)\  ]]; then
        METHOD="${BASH_REMATCH[1]}"
        URL="${input:${#BASH_REMATCH[1]}+1}"
        return
    fi

    # header: "Content-Type: application/json"
    if [[ "$input" =~ ^header\  ]]; then
        local val="${input:7}"
        HEADERS+=("$val")
        echo -e "${DIM}Header added: $val${NC}"
        return
    fi

    # body: "{\"key\": \"value\"}"
    if [[ "$input" =~ ^body\  ]]; then
        BODY="${input:5}"
        echo -e "${DIM}Body set (${#BODY} chars)${NC}"
        return
    fi

    # json: automatically sets Content-Type
    if [[ "$input" =~ ^json\  ]]; then
        BODY="${input:5}"
        # Remove existing Content-Type headers
        local new_headers=()
        for h in "${HEADERS[@]}"; do
            [[ "$h" != "Content-Type:"* ]] && new_headers+=("$h")
        done
        HEADERS=("${new_headers[@]}" "Content-Type: application/json")
        echo -e "${DIM}JSON body set (${#BODY} chars), Content-Type added${NC}"
        return
    fi

    # Plain URL (default to GET)
    if [[ "$input" =~ ^https?:// ]]; then
        URL="$input"
        METHOD="GET"
        return
    fi

    echo -e "${DIM}Unknown command. Type 'help' for usage.${NC}"
}

# ── Main ────────────────────────────────────────────────────────────

# If a URL was given as argument, use it
if [ $# -ge 1 ] && [ "$1" != "--help" ]; then
    URL="$1"
    echo -e "${BOLD}http-prompt${NC} — ${DIM}Type 'help' for commands, Ctrl+C to exit${NC}"
    echo -e "${DIM}URL: $URL${NC}"
fi

echo -e "${BOLD}http-prompt${NC} — ${DIM}Type 'help' for commands, Ctrl+C to exit${NC}"

while true; do
    prompt
    read -r input || break
    [ -z "$input" ] && continue
    parse "$input"
done
echo
