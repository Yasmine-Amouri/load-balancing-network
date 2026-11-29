#!/usr/bin/env bash
# Usage : ./scripts/run_load.sh <A1|A2|A3> <na|rr|wrr|lc|src> <C0..C6> <e1|e2|e3>
set -euo pipefail
ARCH=${1:?A1|A2|A3}
ALGO=${2:?algo}
SC=${3:?C0..C6}
E=${4:?e1..e3}
case "$ARCH" in
A1) BASE=http://10.10.0.21 ;;
A2) BASE=http://10.10.0.11 ;;
A3) BASE=http://10.10.0.100 ;;
*) exit 1 ;;
esac
# hey ne conserve que 1 000 000 résultats : durées réduites si risque de dépassement
DUR_SAT=25
DUR_PALIER=25
if [ "$ARCH" != A1 ]; then
  DUR_SAT=8
  DUR_PALIER=10
fi # ~100k req/s en A2/A3
mkdir -p results
tag="results/${ARCH}_${SC}_${ALGO}_${E}"

stats() { # échantillonne docker stats pendant $1 s -> $2
  local end=$((SECONDS + $1))
  { while [ "$SECONDS" -lt "$end" ]; do
    printf '%s ' "$(date +%s)"
    docker stats --no-stream --format '{{.Name}}={{.CPUPerc}}/{{.MemUsage}}' | tr '\n' ' '
    echo
    sleep 5
  done; } >"$2" &
  STATS_PID=$!
}

run() { # run <durée_s> <url> <fichier> [args hey] — préchauffage 10 s MÊMES paramètres
  local dur=$1 url=$2 out=$3
  shift 3
  docker exec client hey -z 10s "$@" "$url" >/dev/null
  stats "$dur" "${out%.txt}_stats.txt"
  docker exec client hey -z "${dur}s" "$@" "$url" | tee "$out"
  wait "$STATS_PID" 2>/dev/null || true
}

case "$SC" in
C0)
  docker exec client hey -z 10s -c 1 -q 200 "$BASE/" >/dev/null
  docker exec client hey -n 100 -c 1 "$BASE/" | tee "${tag}.txt"
  ;;
C1) run 60 "$BASE/" "${tag}.txt" -c 10 -q 200 ;;
C2) run 60 "$BASE/" "${tag}.txt" -c 50 -q 200 ;;
C3) run "$DUR_SAT" "$BASE/" "${tag}.txt" -c 200 ;; # sans -q (capacité max)
C5) run 60 "$BASE/big.bin" "${tag}.txt" -c 20 ;;
C4)
  mkdir -p "$tag"
  for c in 10 50 100 200 400; do
    run "$DUR_PALIER" "$BASE/" "$tag/c$c.txt" -c "$c" -q 200
    sleep 30
  done
  ;;
C6)
  docker exec client hey -z 10s -c 45 -q 200 "$BASE/" >/dev/null &
  docker exec client hey -z 10s -c 5 "$BASE/slow" >/dev/null &
  wait
  stats 60 "${tag}_stats.txt"
  docker exec client hey -z 60s -c 45 -q 200 "$BASE/" >"${tag}_court.txt" &
  docker exec client hey -z 60s -c 5 "$BASE/slow" >"${tag}_lent.txt" &
  wait
  ;;
*)
  echo "scénario inconnu : $SC"
  exit 1
  ;;
esac
echo "OK — pause >= 30 s avant l'essai suivant (protocole §7.7)"
