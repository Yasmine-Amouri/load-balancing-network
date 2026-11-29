#!/usr/bin/env bash
# Phase 2 — orchestrateur. UNE étape à la fois :
#   ./scripts/run_phase2.sh check
#   ./scripts/run_phase2.sh a2-up | a2-smoke | a2-loads rr | a2-pannes rr | a2-compare
#   ./scripts/run_phase2.sh a3-up | a3-smoke | a3-loads lc | a3-pannes lc | down
# Env : BALANCE RETRIES W1..W3 WEB3_CPUS NOPREEMPT LB1_STATE — FORCE=1 saute les confirmations
set -euo pipefail
cd "$(dirname "$0")/.."

if docker compose version >/dev/null 2>&1; then
  DC=(docker compose)
elif command -v docker-compose >/dev/null 2>&1; then
  DC=(docker-compose)
else
  echo "Compose absent : sudo pacman -S --needed docker-compose docker-buildx"
  exit 1
fi

mkdir -p results captures
LOG=results/journal_mesures.log
log() { printf '%s | %s\n' "$(date '+%F %T')" "$*" | tee -a "$LOG"; }
pause() {
  log "pause 30 s (§7.7)"
  sleep 30
}
confirm() {
  [ "${FORCE:-0}" = 1 ] && return 0
  read -rp "$1 [o/N] " r
  case "$r" in o | O | oui | y | yes) ;; *) exit 0 ;; esac
}
up2() { "${DC[@]}" -f docker-compose.a2.yml up -d --build "$@"; }
up3() { "${DC[@]}" -f docker-compose.a3.yml up -d --build "$@"; }
vip_owner() {
  for n in lb1 lb2; do
    if docker exec "$n" ip -4 addr show 2>/dev/null | grep -q 10.10.0.100; then
      echo "$n"
      return 0
    fi
  done
  echo "aucun"
}
a3_nominal() {
  NOPREEMPT=0 LB1_STATE=MASTER up3 lb1 lb2
  sleep 3
  log "VIP sur : $(vip_owner) (attendu lb1)"
}
algo_env() { case "$1" in
  rr) B=roundrobin W1=1 W2=1 W3=1 ;;
  wrr) B=roundrobin W1=2 W2=2 W3=1 ;;
  lc) B=leastconn W1=1 W2=1 W3=1 ;;
  src) B=source W1=1 W2=1 W3=1 ;;
  *)
    echo "algo inconnu : $1 (rr|wrr|lc|src)"
    exit 1
    ;;
  esac }

cmd=${1:-help}
algo=${2:-rr}
case "$cmd" in

check)
  docker info >/dev/null 2>&1 || {
    echo "daemon inaccessible : systemctl start docker + groupe docker"
    exit 1
  }
  log "Compose : $("${DC[@]}" version | head -1)"
  for f in docker-compose.a2.yml docker-compose.a3.yml lb/haproxy.cfg lb/entrypoint.sh \
    scripts/run_load.sh scripts/run_panne.sh scripts/distribution.sh scripts/analyze_sonde.sh; do
    [ -f "$f" ] || {
      echo "MANQUANT : $f"
      exit 1
    }
  done
  chmod +x scripts/*.sh lb/entrypoint.sh
  if ip route | grep -E '10\.(10|20|30)\.0\.' | grep -v 'br-'; then
    log "ATTENTION : conflit de sous-réseau possible (lignes ci-dessus)"
  else log "pas de conflit de sous-réseau"; fi
  if lsmod | grep -q sch_netem; then log "sch_netem OK"; else log "P9 : lance 'sudo modprobe sch_netem' avant a2-pannes"; fi
  log "check OK"
  ;;

a2-up)
  log "A2 up (BALANCE=${BALANCE:-roundrobin} WEB3_CPUS=${WEB3_CPUS:-0.5} RETRIES=${RETRIES:-3})"
  up2
  sleep 5
  "${DC[@]}" -f docker-compose.a2.yml ps
  ;;

a2-smoke)
  for _ in $(seq 6); do
    docker exec client curl -sI http://10.10.0.11/ | tr -d '\r' | grep -i '^x-server' ||
      {
        log "C0 ÉCHEC : pas d'en-tête X-Server"
        exit 1
      }
  done
  if docker exec client curl -s -m 2 -o /dev/null http://10.20.0.21/; then
    log "ISOLATION ÉCHEC : le client joint web1 directement"
    exit 1
  else log "isolation OK (client -/-> web1)"; fi
  ./scripts/distribution.sh http://10.10.0.11/ 300 | tee "results/A2_H3_${algo}_e1.txt"
  ;;

a2-loads)
  confirm "Charges A2 ($algo), ≈ 30 min. Lancer ?"
  algo_env "$algo"
  WEB3_CPUS=0.5 BALANCE=$B W1=$W1 W2=$W2 W3=$W3 RETRIES=3 up2
  sleep 5
  for e in e1 e2 e3; do ./scripts/run_load.sh A2 "$algo" C0 "$e"; done
  for SC in C1 C2 C3 C5 C6; do for e in e1 e2 e3; do
    log "A2 $SC $algo $e"
    ./scripts/run_load.sh A2 "$algo" "$SC" "$e"
    pause
  done; done
  log "A2 C4 $algo (1 seul essai, paliers 10→400)"
  ./scripts/run_load.sh A2 "$algo" C4 e1
  log "charges A2 terminées"
  ;;

a2-pannes)
  confirm "Pannes A2 ($algo), ≈ 20 min. Lancer ?"
  WEB3_CPUS=0.5 BALANCE=roundrobin W1=1 W2=1 W3=1 RETRIES=3 up2
  sleep 5 # état nominal §7.7
  ./scripts/run_panne.sh A2 "$algo" P1 e1
  pause
  log "H5 : sans redispatch (RETRIES=0)"
  RETRIES=0 up2 lb1
  sleep 3
  ./scripts/run_panne.sh A2 "$algo" P1 e2
  pause
  RETRIES=3 up2 lb1
  sleep 3
  ./scripts/run_panne.sh A2 "$algo" P3 e1
  pause
  ./scripts/run_panne.sh A2 "$algo" P4 e1
  pause
  lsmod | grep -q sch_netem || {
    echo "sudo modprobe sch_netem puis relancer a2-pannes"
    exit 1
  }
  ./scripts/run_panne.sh A2 "$algo" P9 e1
  pause
  log "P9 avec leastconn (H8)"
  BALANCE=leastconn up2 lb1
  sleep 3
  ./scripts/run_panne.sh A2 lc P9 e1
  pause
  BALANCE=roundrobin up2 lb1
  log "pannes A2 terminées (P2 = réintégration observée dans les essais P1)"
  ;;

a2-compare)
  confirm "Comparaison rr/wrr/lc/src, web3=0.25 CPU, C2+C3+C6 ×3, ≈ 1 h. Lancer ?"
  for cfg in "rr roundrobin 1 1 1" "wrr roundrobin 2 2 1" "lc leastconn 1 1 1" "src source 1 1 1"; do
    set -- $cfg
    a=$1
    log "=== comparaison $a : BALANCE=$2 poids $3/$4/$5, web3 0.25 CPU ==="
    WEB3_CPUS=0.25 BALANCE=$2 W1=$3 W2=$4 W3=$5 RETRIES=3 up2
    sleep 5
    ./scripts/distribution.sh http://10.10.0.11/ 300 >"results/A2_dist_${a}.txt"
    for SC in C2 C3 C6; do for e in e1 e2 e3; do
      log "A2 $SC $a $e"
      ./scripts/run_load.sh A2 "$a" "$SC" "$e"
      pause
    done; done
  done
  log "comparaison terminée — état nominal : ./scripts/run_phase2.sh a2-up"
  ;;

a3-up)
  log "arrêt A1/A2 (mêmes sous-réseaux, port 8404)"
  "${DC[@]}" -f docker-compose.a1.yml down --remove-orphans || true
  "${DC[@]}" -f docker-compose.a2.yml down --remove-orphans || true
  up3
  sleep 8
  log "VIP sur : $(vip_owner) (attendu lb1)"
  ;;

a3-smoke)
  docker exec client curl -sI http://10.10.0.100/ | tr -d '\r' | grep -iE '^(x-server|x-lb)' ||
    {
      log "VIP injoignable"
      exit 1
    }
  curl -fs http://localhost:9090/api/v1/targets | grep -o '"health":"[a-z]*"' | sort | uniq -c | tee -a "$LOG"
  log "Grafana : http://localhost:3000 (admin/admin) — dashboard 'Projet 9'"
  ;;

a3-loads)
  confirm "Charges A3 ($algo), ≈ 15 min. Lancer ?"
  for e in e1 e2 e3; do ./scripts/run_load.sh A3 "$algo" C0 "$e"; done
  for SC in C2 C3 C6; do for e in e1 e2 e3; do
    log "A3 $SC $algo $e"
    ./scripts/run_load.sh A3 "$algo" "$SC" "$e"
    pause
  done; done
  ;;

a3-pannes)
  confirm "Pannes A3 ($algo), ≈ 30 min. Lancer ?"
  for P in P5 P6; do for e in e1 e2 e3; do
    a3_nominal
    ./scripts/run_panne.sh A3 "$algo" "$P" "$e"
    pause
  done; done
  log "P7 préemption"
  a3_nominal
  docker stop lb1
  sleep 3
  log "VIP sur : $(vip_owner) (attendu lb2)"
  ./scripts/run_panne.sh A3 "$algo" P7 e1
  pause
  log "VIP sur : $(vip_owner) (attendu lb1 : préemption)"
  log "P7 nopreempt"
  docker stop lb1
  sleep 3
  NOPREEMPT=1 LB1_STATE=BACKUP up3 lb1
  docker stop lb1
  sleep 2
  ./scripts/run_panne.sh A3 "$algo" P7 e2
  pause
  log "VIP sur : $(vip_owner) (attendu lb2 : nopreempt)"
  a3_nominal
  for e in e1 e2 e3; do
    ./scripts/run_panne.sh A3 "$algo" P8 "$e"
    a3_nominal
    pause
  done
  log "pannes A3 terminées"
  ;;

down)
  for f in docker-compose.a1.yml docker-compose.a2.yml docker-compose.a3.yml; do
    "${DC[@]}" -f "$f" down --remove-orphans || true
  done
  log "plateforme arrêtée"
  ;;

*) grep '^#   ' "$0" ;;
esac
