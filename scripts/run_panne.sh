#!/usr/bin/env bash
# Usage : ./scripts/run_panne.sh <A1|A2|A3> <algo> <P0..P9> <e1|e2|e3>
# P2 est le retour observé pendant P1.
set -euo pipefail
source "$(dirname "$0")/measurement.sh"
ARCH=${1:?architecture} ALGO=${2:?algorithme} P=${3:?panne} E=${4:?essai}
set_target
OWNER=lb1
case "$ARCH:$P" in
A1:P0) FAULT=(docker stop web1); FIX=(docker start web1);;
A2:P1|A3:P1) FAULT=(docker stop web2); FIX=(docker start web2);;
A2:P3|A3:P3) FAULT=(docker stop web2 web3); FIX=(docker start web2 web3);;
A2:P4|A3:P5) FAULT=(docker stop lb1); FIX=(docker start lb1);;
A3:P6) FAULT=(docker kill lb1); FIX=(docker start lb1);;
A3:P7) OWNER=lb2; FAULT=(docker start lb1); FIX=(docker start lb1);;
A3:P8) FAULT=(docker exec lb1 pkill -x haproxy); FIX=(docker restart lb1);;
A2:P9) ;;
*) fail "Panne invalide pour l’architecture : $ARCH $P";;
esac

EXPORTERS=()
case "$ARCH:$P" in
A3:P1) EXPORTERS=(exp-web2);;
A3:P3) EXPORTERS=(exp-web2 exp-web3);;
esac

RESTORE=0 LOAD_PID='' PROBE_PID='' TIMER_PID='' STATS_PID=''
collect_logs() {
  local lb status=0
  if [[ $ARCH == A1 || -z ${started_at:-} ]]; then return; fi
  for lb in "${CONTAINERS[@]}"; do
    if [[ $lb != lb* ]]; then continue; fi
    docker logs --timestamps --since "$started_at" "$lb" >"${tag}_${lb}.log" 2>&1 || status=1
  done
  return "$status"
}
cleanup() {
  local status=$?
  trap - EXIT
  local pid
  for pid in "$LOAD_PID" "$PROBE_PID" "$TIMER_PID" "$STATS_PID"; do
    if [[ -n $pid ]]; then kill "$pid" 2>/dev/null || true; fi
  done
  if [[ ${trial_active:-0} == 1 ]]; then
    if (( status != 0 )); then
      docker exec client pkill -x rxload >/dev/null 2>&1 || true
      docker exec client pkill -x sonde.sh >/dev/null 2>&1 || true
    fi
    if (( RESTORE )); then
      if [[ $P == P9 ]]; then
        if docker exec web1 tc qdisc show dev "$iface" | grep -q '^qdisc netem 9a00:'; then
          "${FIX[@]}" || journal "échec restauration de $P"
        fi
      else
        "${FIX[@]}" || journal "échec restauration de $P"
      fi
    fi
    if (( status != 0 )) && (( ${#EXPORTERS[@]} )) && [[ -f ${tag}_t_stop.txt ]]; then
      docker restart "${EXPORTERS[@]}" >/dev/null || journal "échec restauration des exporters"
    fi
    if ! collect_logs && (( status == 0 )); then status=1; fi
  fi
  wait 2>/dev/null || true
  finish_trial "$status"
  exit "$status"
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

if [[ $P == P7 ]]; then
  [[ $(docker inspect -f '{{.State.Running}}' lb1) == false ]] || fail 'P7 : lb1 doit être arrêté.'
  mode=$(container_env lb1 NOPREEMPT)
  case "$mode:$(container_env lb1 STATE)" in
    0:*) expected_after=lb1;;
    1:BACKUP) expected_after=lb2;;
    *) fail 'P7 nopreempt exige lb1 en état BACKUP.';;
  esac
fi
if [[ $P == P9 ]]; then
  addresses=$(docker exec web1 ip -o -4 addr show)
  iface=$(awk '$4 ~ /^10\.20\.0\.21\// {print $2}' <<<"$addresses")
  [[ -n $iface ]] || fail 'Interface net_back de web1 introuvable.'
  if docker exec web1 tc qdisc show dev "$iface" | grep -q ' netem '; then
    fail 'Une règle netem existe déjà sur web1.'
  fi
  FAULT=(docker exec web1 tc qdisc add dev "$iface" root handle 9a00: netem delay 200ms)
  FIX=(docker exec web1 tc qdisc del dev "$iface" root handle 9a00:)
fi

profile='s=120 c=50 q=200; événements à t=30 et t=90'
if [[ $P == P7 ]]; then profile='s=120 c=50 q=200; retour de lb1 à t=30'; fi
trial_open "$P" "$profile" "$OWNER"
if [[ $P == P7 ]]; then RESTORE=1; fi
run_generator -z 10s -c 10 "$BASE/" >/dev/null
started_at=$(date +%s.%N)
docker exec client sonde.sh 120 "$BASE/" >"${tag}_sonde.csv" &
PROBE_PID=$!
run_generator -z 120s -c 50 -q 200 "$BASE/" >"${tag}_hey.txt" &
LOAD_PID=$!

wait_until() {
  local t=$1 delay
  delay=$(awk -v t="$t" -v start="$started_at" -v now="$(date +%s.%N)" 'BEGIN {printf "%.3f", (start+t>now ? start+t-now : 0)}')
  sleep "$delay" &
  TIMER_PID=$!
  wait "$TIMER_PID"
  TIMER_PID=''
}

wait_until 30
date +%s.%N >"${tag}_t_stop.txt"
RESTORE=1
"${FAULT[@]}" >"${tag}_fault.log" 2>&1
date +%s.%N >"${tag}_t_stop_done.txt"
if [[ $P == P9 ]]; then
  snapshot_stats fault_begin
  (
    for (( i=0; i<12; i++ )); do
      now=$(date +%s.%N)
      server_stats "$OWNER" | awk -F, -v now="$now" '$1=="be_web" && $2~/^web[123]$/ {print now, $2, $18}'
      sleep 5
    done
  ) >"${tag}_backend_status.txt" 9>&- &
  STATS_PID=$!
fi

wait_until 90
if [[ $P == P9 ]]; then
  snapshot_stats fault_end
  kill "$STATS_PID" 2>/dev/null || true
  wait "$STATS_PID" 2>/dev/null || true
  STATS_PID=''
fi
if [[ $P != P7 ]]; then
  date +%s.%N >"${tag}_t_start.txt"
  "${FIX[@]}" >"${tag}_restore.log" 2>&1
  date +%s.%N >"${tag}_t_start_done.txt"
fi
RESTORE=0
wait "$LOAD_PID"
LOAD_PID=''
wait "$PROBE_PID"
PROBE_PID=''
if (( ${#EXPORTERS[@]} )); then docker restart "${EXPORTERS[@]}" >"${tag}_exporters.log" 2>&1; fi
analysis=("${tag}_sonde.csv" "${tag}_t_stop.txt")
if [[ $P != P7 ]]; then analysis+=("${tag}_t_start.txt"); fi
"$PROJECT_ROOT/scripts/analyze_sonde.sh" "${analysis[@]}" | tee "${tag}_analyse.txt"
if [[ $P == P7 ]]; then
  wait_endpoint "$expected_after"
  printf 'vip_after=%s\n' "$expected_after" >>"${tag}_meta.txt"
elif [[ $P == P9 ]]; then
  awk '$2 == "web1" {n++; if ($3 != "UP") down=1} END {exit (down || !n)}' "${tag}_backend_status.txt" ||
    fail 'Les relevés ne confirment pas que web1 est resté UP.'
  if docker exec web1 tc qdisc show dev "$iface" | grep -q '^qdisc netem 9a00:'; then
    fail 'La règle netem est toujours présente.'
  fi
fi
