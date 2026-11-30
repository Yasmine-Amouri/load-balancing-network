#!/usr/bin/env bash
#   ./scripts/run_phase2.sh check | down
#   ./scripts/run_phase2.sh a1-up | a1-loads | a1-pannes
#   ./scripts/run_phase2.sh a2-up | a2-smoke | a2-loads rr | a2-pannes rr | a2-compare
#   ./scripts/run_phase2.sh a3-up | a3-smoke | a3-loads lc | a3-pannes lc | a3-captures
#   ./scripts/run_phase2.sh a3-capture-p5 lc e1
# Réglages des architectures : BALANCE RETRIES W1..W3 WEB3_CPUS NOPREEMPT LB1_STATE.
set -euo pipefail
cd "$(dirname "$0")/.."
source scripts/measurement.sh

cmd=${1:-help}
algo=${2:-rr}
if [[ $cmd == help || $cmd == --help ]]; then sed -n '/^#   /s/^#   //p' "$0"; exit; fi
if docker compose version >/dev/null 2>&1; then
  DC=(docker compose)
elif command -v docker-compose >/dev/null 2>&1; then
  DC=(docker-compose)
else
  fail 'Docker Compose v2 est requis.'
fi

up() {
  local arch=$1
  shift
  "${DC[@]}" -f "docker-compose.$arch.yml" up -d --build "$@"
}

reload_balancers() {
  local arch=$1
  shift
  "${DC[@]}" -f "docker-compose.$arch.yml" up -d --no-build --no-deps "$@"
}

down() { "${DC[@]}" -f "docker-compose.$1.yml" down --remove-orphans; }

pause() { sleep 30; }
run3() {
  local i
  for i in e1 e2 e3; do
    "$@" "$i"
    pause
  done
}

algo_env() {
  case "$1" in
    rr) BALANCE=roundrobin W1=1 W2=1 W3=1;;
    wrr) BALANCE=roundrobin W1=2 W2=2 W3=1;;
    lc) BALANCE=leastconn W1=1 W2=1 W3=1;;
    src) BALANCE=source W1=1 W2=1 W3=1;;
    *) fail "Algorithme inconnu : $1";;
  esac
  export BALANCE W1 W2 W3
}

smoke() {
  ARCH=$1 ALGO=$2 E=e1
  set_target
  wait_endpoint lb1
  wait_backends
  if [[ $ARCH != A1 ]]; then
    local url
    for url in http://10.20.0.21/ http://10.10.0.11:8404/ http://10.10.0.11:8405/metrics; do
      if docker exec client curl -s --max-time 2 -o /dev/null "$url"; then
        fail "Isolation : le client atteint $url"
      fi
    done
    server_stats lb1 >/dev/null
  fi
  if [[ $ARCH == A3 ]]; then
    for url in http://10.10.0.12:8404/ http://10.10.0.12:8405/metrics; do
      if docker exec client curl -s --max-time 2 -o /dev/null "$url"; then
        fail "Isolation : le client atteint $url"
      fi
    done
    server_stats lb2 >/dev/null
    local targets end=$((SECONDS + 90))
    while (( SECONDS < end )); do
      targets=$(curl -fsS --max-time 2 http://127.0.0.1:9090/api/v1/targets) || targets=''
      if python3 -c 'import json,sys; t=json.load(sys.stdin)["data"]["activeTargets"]; sys.exit(len(t)!=6 or any(x["health"]!="up" for x in t))' <<<"$targets" 2>/dev/null &&
         curl -fsS --max-time 2 http://127.0.0.1:3000/api/health >/dev/null; then
        journal 'A3 : VIP lb1, en-têtes X-Server et X-LB, six cibles UP, interfaces admin isolées'
        return
      fi
      sleep 5
    done
    fail 'Les six cibles Prometheus doivent être UP.'
  fi
  journal "$ARCH : service prêt"
}

capture() {
  local container=$1 seconds=$2 name=$3 filter=$4 status=0 path
  mkdir -p "${CAPTURE_DIR:-captures/final}"
  path="${CAPTURE_DIR:-captures/final}/$name.pcap"
  (
    set -o noclobber
    docker exec "$container" timeout -s INT "$seconds" tcpdump -i any -s 256 -U -w - "$filter" >"$path"
  ) || status=$?
  if [[ $status != 0 && $status != 124 && $status != 130 ]]; then return "$status"; fi
  [[ -s $path ]]
}

captured_trial() {
  local lb=$1 name=$2 filter=$3
  shift 3
  [[ ! -e "${CAPTURE_DIR:-captures/final}/$name.pcap" ]] || fail "Capture existante : $name"
  capture "$lb" 140 "$name" "$filter" &
  local capture_pid=$! status=0
  "$@" || status=$?
  wait "$capture_pid" || status=$?
  return "$status"
}

p7() {
  local mode=$1 trial=$2
  docker stop lb1
  RUN_DIR="$RUN_DIR/p7-nopreempt-$mode" ./scripts/run_panne.sh A3 "$algo" P7 "$trial"
}

case "$cmd" in
check)
  docker info >/dev/null
  for arch in a1 a2 a3; do "${DC[@]}" -f "docker-compose.$arch.yml" config --quiet; done
  journal "hôte $(hostname), $(nproc) CPU logiques, noyau $(uname -r), Docker $(docker version --format '{{.Server.Version}}'), Compose $("${DC[@]}" version --short), commit $(git rev-parse --short HEAD)"
  routes=$(ip route)
  if grep -E '10\.(10|20|30)\.0\.' <<<"$routes"; then
    journal 'Attention aux routes existantes sur les sous-réseaux du projet.'
  fi
  ;;
a1-up) up a1; smoke A1 na;;
a2-up) up a2; smoke A2 "$algo";;
a3-up) up a3; smoke A3 lc;;
a2-smoke) smoke A2 "$algo"; ./scripts/distribution.sh http://10.10.0.11/ 300;;
a3-smoke) smoke A3 "$algo";;
a1-loads)
  for scenario in C0 C1 C2 C3 C4 C5 C6 R0; do run3 ./scripts/run_load.sh A1 na "$scenario"; done
  ;;
a1-pannes) run3 ./scripts/run_panne.sh A1 na P0;;
a2-loads)
  algo_env "$algo"
  WEB3_CPUS=0.5 RETRIES=3 up a2
  for scenario in C0 C1 C2 C3 C4 C5 C6; do run3 ./scripts/run_load.sh A2 "$algo" "$scenario"; done
  ;;
a2-compare)
  for algo in rr wrr lc src; do
    algo_env "$algo"
    WEB3_CPUS=0.25 RETRIES=3 up a2
    for scenario in C2 C3 C6; do run3 ./scripts/run_load.sh A2 "$algo" "$scenario"; done
  done
  ;;
a2-pannes)
  original=$RUN_DIR
  algo_env "$algo"
  WEB3_CPUS=0.5 RETRIES=3 up a2
  captured_trial lb1 A2_W3_P1_e1 'arp or (host 10.20.0.22 and tcp port 80 and tcp[tcpflags] & tcp-syn != 0)' \
    env RUN_DIR="$original/retries-3" ./scripts/run_panne.sh A2 "$algo" P1 e1
  pause
  for trial in e2 e3; do RUN_DIR="$original/retries-3" ./scripts/run_panne.sh A2 "$algo" P1 "$trial"; pause; done
  WEB3_CPUS=0.5 RETRIES=0 reload_balancers a2 lb1
  RUN_DIR="$original/retries-0" run3 ./scripts/run_panne.sh A2 "$algo" P1
  WEB3_CPUS=0.5 RETRIES=3 reload_balancers a2 lb1
  for scenario in P3 P4; do run3 ./scripts/run_panne.sh A2 "$algo" "$scenario"; done
  for algo in rr lc; do
    algo_env "$algo"
    WEB3_CPUS=0.5 RETRIES=3 reload_balancers a2 lb1
    run3 ./scripts/run_panne.sh A2 "$algo" P9
  done
  algo_env rr
  WEB3_CPUS=0.5 RETRIES=3 reload_balancers a2 lb1
  ;;
a3-loads)
  if [[ $# == 1 ]]; then algo=lc; fi
  for scenario in C0 C2 C3 C6; do run3 ./scripts/run_load.sh A3 "$algo" "$scenario"; done
  ;;
a3-captures)
  capture lb1 8 A3_W2_health 'tcp port 80 and net 10.20.0.0/24'
  capture lb2 8 A3_W4_VRRP 'ip proto 112'
  ;;
a3-capture-p5)
  trial=${3:-e1}
  captured_trial lb2 "A3_W5_P5_$trial" 'ip proto 112 or arp' \
    ./scripts/run_panne.sh A3 "$algo" P5 "$trial"
  ;;
a3-pannes)
  if [[ $# == 1 ]]; then algo=lc; fi
  if [[ ${SKIP_A3_P1:-0} != 1 ]]; then run3 ./scripts/run_panne.sh A3 "$algo" P1; fi
  for scenario in P5 P6 P8; do
    captured_trial lb2 "A3_W5_${scenario}_e1" 'ip proto 112 or arp' \
      ./scripts/run_panne.sh A3 "$algo" "$scenario" e1
    pause
    for trial in e2 e3; do ./scripts/run_panne.sh A3 "$algo" "$scenario" "$trial"; pause; done
  done
  for mode in 0 1; do
    state=MASTER
    if [[ $mode == 1 ]]; then state=BACKUP; fi
    NOPREEMPT=$mode LB1_STATE=$state reload_balancers a3 lb1 lb2
    run3 p7 "$mode"
  done
  NOPREEMPT=0 LB1_STATE=MASTER reload_balancers a3 lb1 lb2
  smoke A3 "$algo"
  ;;
down)
  for arch in a1 a2 a3; do down "$arch"; done
  journal 'Plateforme arrêtée'
  ;;
*) fail "Commande inconnue : $cmd";;
esac
