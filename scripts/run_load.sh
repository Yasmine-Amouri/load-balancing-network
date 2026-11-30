#!/usr/bin/env bash
# Usage : ./scripts/run_load.sh <A1|A2|A3> <na|rr|wrr|lc|src> <C0..C6|R0> <e1|e2|e3>
set -euo pipefail
source "$(dirname "$0")/measurement.sh"
ARCH=${1:?A1|A2|A3} ALGO=${2:?algorithme} SC=${3:?C0..C6|R0} E=${4:?essai}
set_target
C3_SECONDS=${C3_SECONDS:-60}
C4_SECONDS=${C4_SECONDS:-30}
check_option "$C3_SECONDS"
check_option "$C4_SECONDS"

case "$SC" in
C0) profile="n=100 c=1";;
C1) profile="s=60 c=10 q=200";;
C2) profile="s=60 c=50 q=200";;
C3) profile="s=$C3_SECONDS c=200";;
C4) profile="s=$C4_SECONDS c=10,50,100,200,400 q=200";;
C5) profile="s=60 c=20 /big.bin";;
C6) profile="s=60 c=45 q=200 / + c=5 /slow";;
R0) [[ $ARCH == A1 ]] || fail 'R0 est réservé à A1.'; profile="iperf3 s=30 c=1";;
*) fail "Scénario inconnu : $SC";;
esac

STATS_PID='' MEASURE_PID='' SECOND_PID=''
cleanup() {
  local status=$?
  trap - EXIT
  local pid
  for pid in "$STATS_PID" "$MEASURE_PID" "$SECOND_PID"; do
    if [[ -n $pid ]]; then kill "$pid" 2>/dev/null || true; fi
  done
  if (( status != 0 )) && [[ ${trial_active:-0} == 1 ]]; then
    docker exec client pkill -x rxload >/dev/null 2>&1 || true
    if [[ $SC == R0 ]]; then docker exec client pkill -x iperf3 >/dev/null 2>&1 || true; fi
  fi
  wait 2>/dev/null || true
  finish_trial "$status"
  exit "$status"
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

trial_open "$SC" "$profile"
OWNER=lb1
if [[ $SC != R0 ]]; then run_generator -z 10s -c 10 "$BASE/" >/dev/null; fi

start_stats() {
  (
    while :; do
      now=$(date +%s.%N)
      docker stats --no-stream --format '{{.Name}}={{.CPUPerc}}/{{.MemUsage}}' "${CONTAINERS[@]}" |
        awk -v now="$now" '{print now, $0}'
      sleep 1
    done
  ) >"$1" 9>&- &
  STATS_PID=$!
  # Ne commence pas la fenêtre mesurée avant le premier relevé.
  for _ in {1..20}; do
    if [[ -s $1 ]]; then return; fi
    kill -0 "$STATS_PID" 2>/dev/null || fail 'Collecte CPU interrompue.'
    sleep 0.25
  done
  fail 'Pas de relevé CPU avant la mesure.'
}

stop_stats() {
  kill "$STATS_PID" 2>/dev/null || true
  wait "$STATS_PID" 2>/dev/null || true
  STATS_PID=''
}

run() {
  local out=$1 stop_after=0
  shift
  if [[ -z $STATS_PID ]]; then
    start_stats "${out%.txt}_stats.txt"
    stop_after=1
  fi
  run_generator "$@" >"$out" &
  MEASURE_PID=$!
  wait "$MEASURE_PID"
  MEASURE_PID=''
  kill -0 "$STATS_PID" 2>/dev/null || fail 'Collecte CPU interrompue.'
  if (( stop_after )); then stop_stats; fi
  cat "$out"
}

case "$SC" in
C0) run_generator -n 100 -c 1 "$BASE/" | tee "${tag}.txt";;
C1) run "${tag}.txt" -z 60s -c 10 -q 200 "$BASE/";;
C2|C3)
  if [[ $ARCH != A1 ]]; then snapshot_stats before; fi
  if [[ $SC == C2 ]]; then
    run "${tag}.txt" -z 60s -c 50 -q 200 "$BASE/"
  else
    run "${tag}.txt" -z "${C3_SECONDS}s" -c 200 "$BASE/"
  fi
  if [[ $ARCH != A1 ]]; then snapshot_stats after; fi
  ;;
C4)
  mkdir "$tag"
  start_stats "${tag}_stats.txt"
  for c in 10 50 100 200 400; do
    run "$tag/c$c.txt" -z "${C4_SECONDS}s" -c "$c" -q 200 "$BASE/"
  done
  stop_stats
  ;;
C5) run "${tag}.txt" -z 60s -c 20 "$BASE/big.bin";;
C6)
  start_stats "${tag}_stats.txt"
  run_generator -z 60s -c 45 -q 200 "$BASE/" >"${tag}_court.txt" &
  MEASURE_PID=$!
  run_generator -z 60s -c 5 "$BASE/slow" >"${tag}_lent.txt" &
  SECOND_PID=$!
  wait "$MEASURE_PID"
  MEASURE_PID=''
  wait "$SECOND_PID"
  SECOND_PID=''
  kill -0 "$STATS_PID" 2>/dev/null || fail 'Collecte CPU interrompue.'
  stop_stats
  ;;
R0)
  docker exec client iperf3 -c 10.10.0.21 -t 30 -O 10 -J >"${tag}.json" &
  MEASURE_PID=$!
  wait "$MEASURE_PID"
  MEASURE_PID=''
  ;;
esac
