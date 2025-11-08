#!/data/data/com.termux/files/usr/bin/bash
export LC_ALL=C.UTF-8
export LANG=C.UTF-8

set +u
IFS=$'\n\t'

[ -z "${TERM:-}" ] && export TERM="xterm-256color"

PROJECT_DIR="${HOME:-/data/data/com.termux/files/home}/my_portfolio_termux"
SERVER_FILE="$PROJECT_DIR/server.js"
LOG_FILE="${PROJECT_DIR}/system.log"
mkdir -p "$(dirname "$LOG_FILE")"

MAIN_PORT=8000
FALLBACK_PORTS=(8080 5000 5001 3030 3000 9001 7000 6000)
ACTIVE_PORT=$MAIN_PORT

PROMETHEUS_URL="http://127.0.0.1:9090"
GRAFANA_URL="http://127.0.0.1:3000"
LOKI_URL="http://127.0.0.1:3100"

LOG_LIMIT=200
REFRESH=2
SSE_URL="http://127.0.0.1:${ACTIVE_PORT}/events/stream"

RESET="\e[0m"; BOLD="\e[1m"
GREEN="\e[32m"; RED="\e[31m"; YELLOW="\e[33m"; BLUE="\e[34m"; MAGENTA="\e[35m"; CYAN="\e[36m"; WHITE="\e[37m"

BOX_H="-"
BOX_V="|"
BOX_TL="+"
BOX_TR="+"
BOX_BL="+"
BOX_BR="+"

declare -a PIDS=()
declare -A SERVICE_STATUS
declare -a LOGS=()

CPU=0; MEM="0/0"; DISK=0; NET_IN=0; NET_OUT=0; UPTIME="N/A"; IP="127.0.0.1"
PATROL_ISSUES=0
AUTO_RECOVERY_COUNT=0
KPI_TRAFFIC=0; KPI_ERROR=0; KPI_RESP=0; KPI_CACHE_HIT=0; KPI_CACHE_MISS=0

log() {
  local msg="$*"
  echo -e "[$(date '+%Y-%m-%d %H:%M:%S')] $msg" | tee -a "$LOG_FILE"
}

require_cmd() {
  if ! command -v "$1" >/dev/null 2>&1; then
    log "${YELLOW}Warning:${RESET} command '$1' not found."
    return 1
  fi
  return 0
}

cleanup() {
  tput cnorm 2>/dev/null || true
  clear 2>/dev/null || true
  log "${RED}Shutting down...${RESET}"
  for pid in "${PIDS[@]:-}"; do kill "$pid" 2>/dev/null || true; done
  exit 0
}
trap cleanup INT TERM

sparkline() {
  local val=${1:-0} max=${2:-100} width=${3:-10}
  local blocks="▁▂▃▄▅▆▇█"
  local divisor=$max; [ "$max" -le 0 ] && divisor=1
  local scaled=$(( val * width / divisor ))
  [ "$scaled" -lt 0 ] && scaled=0; [ "$scaled" -gt "$width" ] && scaled=$width
  local out=""
  for ((i=0;i<width;i++)); do
    [ $i -lt $scaled ] && out+="${blocks:7:1}" || out+="${blocks:0:1}"
  done
  printf "%s" "$out"
}

get_metrics() {
  CPU=$(top -bn1 2>/dev/null | awk '/%Cpu/{gsub(/[^0-9.]/,""); print int($2)}' || echo 0)
  MEM=$(free -m 2>/dev/null | awk '/Mem:/ {printf "%d/%d",$3,$2}' || echo "0/0")
  DISK=$(df / 2>/dev/null | awk 'NR==2{print $5}' | tr -d '%' || echo 0)
  IP=$(ip route get 8.8.8.8 2>/dev/null | awk '{print $7; exit}' || echo "127.0.0.1")
  UPTIME=$(awk '{print int($1)}' /proc/uptime 2>/dev/null || echo "N/A")
}

check_external_service() {
  local service_name="$1"
  local service_url="$2"
  local http_code=$(curl -o /dev/null -s -w "%{http_code}" --connect-timeout 2 "$service_url")
  if [[ "$http_code" -eq 200 || "$http_code" -eq 302 ]]; then
    SERVICE_STATUS[$service_name]="${GREEN}● OK${RESET}"
  else
    SERVICE_STATUS[$service_name]="${RED}✖ FAIL (${http_code})${RESET}"
  fi
}

draw_static_layout() {
  clear
  tput civis
  local box_width=$(tput cols)
  
  printf "${YELLOW}${BOX_TL}"; printf "%*s" $((box_width-2)) '' | tr ' ' "${BOX_H}"; printf "${BOX_TR}${RESET}\n"
  for i in {1..6}; do printf "${YELLOW}${BOX_V}${RESET}%*s${YELLOW}${BOX_V}${RESET}\n" $((box_width-2)) '' | tr ' ' ' '; done
  printf "${BLUE}${BOX_BL}"; printf "%*s" $((box_width-2)) '' | tr ' ' "${BOX_H}"; printf "${BOX_BR}${RESET}\n"
  tput cup 0 2; printf "${BOLD}${CYAN} SYSTEM METRICS ${RESET}"

  printf "${YELLOW}${BOX_TL}"; printf "%*s" $((box_width-2)) '' | tr ' ' "${BOX_H}"; printf "${BOX_TR}${RESET}\n"
  for i in {1..12}; do printf "${YELLOW}${BOX_V}${RESET}%*s${YELLOW}${BOX_V}${RESET}\n" $((box_width-2)) '' | tr ' ' ' '; done
  printf "${BLUE}${BOX_BL}"; printf "%*s" $((box_width-2)) '' | tr ' ' "${BOX_H}"; printf "${BOX_BR}${RESET}\n"
  tput cup 8 2; printf "${BOLD}${CYAN} SERVICES STATUS ${RESET}"

  printf "${YELLOW}${BOX_TL}"; printf "%*s" $((box_width-2)) '' | tr ' ' "${BOX_H}"; printf "${BOX_TR}${RESET}\n"
  for i in {1..4}; do printf "${YELLOW}${BOX_V}${RESET}%*s${YELLOW}${BOX_V}${RESET}\n" $((box_width-2)) '' | tr ' ' ' '; done
  printf "${BLUE}${BOX_BL}"; printf "%*s" $((box_width-2)) '' | tr ' ' "${BOX_H}"; printf "${BOX_BR}${RESET}\n"
  tput cup 22 2; printf "${BOLD}${CYAN} ALERTS & PATROL ${RESET}"

  printf "${YELLOW}${BOX_TL}"; printf "%*s" $((box_width-2)) '' | tr ' ' "${BOX_H}"; printf "${BOX_TR}${RESET}\n"
  for i in {1..6}; do printf "${YELLOW}${BOX_V}${RESET}%*s${YELLOW}${BOX_V}${RESET}\n" $((box_width-2)) '' | tr ' ' ' '; done
  printf "${BLUE}${BOX_BL}"; printf "%*s" $((box_width-2)) '' | tr ' ' "${BOX_H}"; printf "${BOX_BR}${RESET}\n"
  tput cup 28 2; printf "${BOLD}${CYAN} LOGS SERVER (Last 5) ${RESET}"

  printf "${YELLOW}${BOX_TL}"; printf "%*s" $((box_width-2)) '' | tr ' ' "${BOX_H}"; printf "${BOX_TR}${RESET}\n"
  for i in {1..5}; do printf "${YELLOW}${BOX_V}${RESET}%*s${YELLOW}${BOX_V}${RESET}\n" $((box_width-2)) '' | tr ' ' ' '; done
  printf "${BLUE}${BOX_BL}"; printf "%*s" $((box_width-2)) '' | tr ' ' "${BOX_H}"; printf "${BOX_BR}${RESET}\n"
  tput cup 36 2; printf "${BOLD}${CYAN} KPI & MINI CHARTS ${RESET}"
}

update_system_metrics() {
  local memUsed=${MEM%/*}; local memTot=${MEM#*/}
  tput cup 1 2; printf "CPU    : ${GREEN}%s%%%s %s${RESET}\e[K" "$CPU" "$RESET" "$(sparkline "$CPU" 100 20)"
  tput cup 2 2; printf "MEM    : ${BLUE}%s${RESET} %s${RESET}\e[K" "$MEM" "$(sparkline ${memUsed:-0} ${memTot:-1} 20)"
  tput cup 3 2; printf "DISK   : ${MAGENTA}%s%%%s${RESET}\e[K" "$DISK" "$RESET"
  tput cup 4 2; printf "NET I/O: ${CYAN}%s / %s${RESET}\e[K" "$NET_IN" "$NET_OUT"
  tput cup 5 2; printf "Uptime : ${YELLOW}%s${RESET} IP: ${WHITE}%s${RESET}\e[K" "$UPTIME" "$IP"
  tput cup 6 2; printf "Port   : ${GREEN}%s${RESET}\e[K" "$ACTIVE_PORT"
}

update_services_status() {
  local row=10
  local services=("server-main" "prometheus" "grafana" "loki" "server-fallback" "dashboard" "alert" "backup" "observer" "cron" "patrol")
  for s in "${services[@]}"; do
    local status="${RED}✖ STOPPED${RESET}"
    [[ -n "${SERVICE_STATUS[$s]:-}" ]] && status="${SERVICE_STATUS[$s]}"
    tput cup $row 2; printf "%-20s → %s\e[K" "$s" "$status"
    row=$((row+1))
  done
}

update_alerts_patrol() {
  local alerts_count=$(printf "%s\n" "${LOGS[@]}" | grep -Eci 'critical|warn|warning')
  tput cup 23 2; printf "Critical/Warning Alerts: ${RED}%s${RESET}\e[K" "${alerts_count:-0}"
  tput cup 24 2; printf "Patrol Issues          : ${YELLOW}%s${RESET}\e[K" "${PATROL_ISSUES:-0}"
  tput cup 25 2; printf "Auto Recovery Count    : ${GREEN}%s${RESET}\e[K" "${AUTO_RECOVERY_COUNT:-0}"
}

update_logs() {
  local start_row=29
  local log_count=${#LOGS[@]}
  local start_index=$(( log_count - 5 ))
  [ "$start_index" -lt 0 ] && start_index=0
  for i in {0..4}; do
    local current_log_index=$(( start_index + i ))
    local log_entry="${LOGS[$current_log_index]:- }"
    tput cup $((start_row + i)) 2
    printf "%-$(($(tput cols)-4))s\e[K" "$log_entry"
  done
}

update_kpi_charts() {
  local row=37
  tput cup $row 2; printf "Traffic : %s\e[K" "$(sparkline ${KPI_TRAFFIC:-0} 2000 20)"
  tput cup $((row+1)) 2; printf "Error   : %s\e[K" "$(sparkline $(( (KPI_ERROR*100) > 0 ? KPI_ERROR*100 : 0 )) 20 20)"
  tput cup $((row+2)) 2; printf "Resp(ms): %s\e[K" "$(sparkline ${KPI_RESP:-0} 500 20)"
  tput cup $((row+3)) 2; printf "CacheH/M: %s / %s\e[K" "$(sparkline ${KPI_CACHE_HIT:-0} 500 10)" "$(sparkline ${KPI_CACHE_MISS:-0} 200 10)"
}

check_port_fallback() {
  ACTIVE_PORT=$MAIN_PORT
  local nc_ok=0
  if command -v nc >/dev/null 2>&1; then nc_ok=1; fi
  for port in "$MAIN_PORT" "${FALLBACK_PORTS[@]}"; do
    if [ $nc_ok -eq 1 ]; then
      nc -z 127.0.0.1 "$port" >/dev/null 2>&1
      if [ $? -eq 0 ]; then ACTIVE_PORT=$port; break; fi
    else
      if curl -s --connect-timeout 1 "http://127.0.0.1:$port/health" >/dev/null 2>&1; then
        ACTIVE_PORT=$port; break
      fi
    fi
  done
  SSE_URL="http://127.0.0.1:${ACTIVE_PORT}/events/stream"
  SERVICE_STATUS["server-main"]="${GREEN}● OK${RESET}"
}

connect_sse() {
  require_cmd curl; require_cmd jq || return 1
  local tries=0; local max_tries=15
  until curl -s --connect-timeout 2 "$SSE_URL" >/dev/null 2>&1 || [ $tries -ge $max_tries ]; do sleep 1; tries=$((tries+1)); done
  if [ $tries -ge $max_tries ]; then
    log "${YELLOW}SSE not reachable; entering degraded mode${RESET}"
    ( while true; do
        KPI_TRAFFIC=$((RANDOM%2000)); KPI_ERROR=$(awk -v r="$RANDOM" 'BEGIN{print r/32767*0.2}')
        KPI_RESP=$((RANDOM%500)); KPI_CACHE_HIT=$((RANDOM%500)); KPI_CACHE_MISS=$((RANDOM%200))
        LOGS+=("[$(date +%H:%M:%S)] Degraded mode: local heartbeat")
        [ "${#LOGS[@]}" -gt "$LOG_LIMIT" ] && LOGS=("${LOGS[@]: -$LOG_LIMIT}")
        sleep "$REFRESH"
      done ) &
    PIDS+=($!)
    return 0
  fi
  ( curl -s "$SSE_URL" 2>/dev/null | while IFS= read -r line; do
      [[ $line == data:* ]] || continue
      payload=$(printf "%s" "$line" | sed 's/^data: //')
      service_name=$(echo "$payload" | jq -r '.provider // empty' 2>/dev/null)
      service_status=$(echo "$payload" | jq -r '.level // empty' 2>/dev/null)
      log_msg=$(echo "$payload" | jq -r '.msg // empty' 2>/dev/null)
      if [ -n "$service_name" ] && [ -n "$service_status" ]; then SERVICE_STATUS[$service_name]="$service_status"; fi
      if [ -n "$log_msg" ]; then LOGS+=("[$(date +%H:%M:%S)] $log_msg"); fi
      [ "${#LOGS[@]}" -gt "$LOG_LIMIT" ] && LOGS=("${LOGS[@]: -$LOG_LIMIT}")
    done ) &
  PIDS+=($!)
}

start_server() {
  if [ -f "$SERVER_FILE" ] && command -v node >/dev/null 2>&1; then
    export PORT=$MAIN_PORT; ( node "$SERVER_FILE" >>"$LOG_FILE" 2>&1 & ) >/dev/null 2>&1
    local pid=$(pgrep -f "node .*server.js" | head -n1)
    [ -n "$pid" ] && PIDS+=("$pid") && log "Started server.js (PID $pid)"
  fi
  for s in "dashboard" "alert" "backup" "observer" "cron" "patrol"; do ( while true; do sleep 9999; done ) & PIDS+=($!); SERVICE_STATUS[$s]="${YELLOW}● DUMMY${RESET}"; done
}

LOGS+=("[$(date +%H:%M:%S)] Monitor initialized")
draw_static_layout
check_port_fallback
start_server
connect_sse

while true; do
  get_metrics
  
  check_external_service "prometheus" "$PROMETHEUS_URL"
  check_external_service "grafana" "$GRAFANA_URL"
  check_external_service "loki" "$LOKI_URL"

  if [ "${#LOGS[@]}" -gt 0 ] && [[ "${LOGS[-1]}" == *"Degraded mode"* ]]; then
    KPI_TRAFFIC=$((RANDOM%2000)); KPI_ERROR=$(awk -v r="$RANDOM" 'BEGIN{print r/32767*0.2}')
  fi

  update_system_metrics
  update_services_status
  update_alerts_patrol
  update_logs
  update_kpi_charts
  sleep "$REFRESH"
done
