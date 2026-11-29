#!/usr/bin/env bash
# Usage : ./scripts/run_panne.sh <A1|A2|A3> <algo> <P0..P9> <e1..e3>
# C2 prolongé 120 s ; panne à t=30 s ; réparation à t=90 s ; sonde en parallèle.
set -euo pipefail
ARCH=${1:?}
ALGO=${2:?}
P=${3:?}
E=${4:?}
case "$ARCH" in
A1) URL=http://10.10.0.21/ ;;
A2) URL=http://10.10.0.11/ ;;
A3) URL=http://10.10.0.100/ ;;
*) exit 1 ;;
esac
tag="results/${ARCH}_${P}_${ALGO}_${E}"
mkdir -p results

case "$P" in
P0)
  FAULT="docker stop web1"
  FIX="docker start web1"
  ;;
P1)
  FAULT="docker stop web2"
  FIX="docker start web2"
  ;; # P2 = réintégration (même essai)
P3)
  FAULT="docker stop web2 web3"
  FIX="docker start web2 web3"
  ;;
P4 | P5)
  FAULT="docker stop lb1"
  FIX="docker start lb1"
  ;;
P6)
  FAULT="docker kill lb1"
  FIX="docker start lb1"
  ;;
P7)
  FAULT="docker start lb1"
  FIX="true"
  ;; # lb1 doit être ARRÊTÉ avant
P8)
  FAULT="docker exec lb1 pkill haproxy"
  FIX="docker restart lb1"
  ;;
P9)
  IF=$(docker exec web1 sh -c "ip -o -4 addr show | awk '\$4 ~ /^10\\.20\\.0\\.21\\// {print \$2}'")
  FAULT="docker exec web1 tc qdisc add dev $IF root netem delay 200ms"
  FIX="docker exec web1 tc qdisc del dev $IF root"
  ;;
*)
  echo "panne inconnue"
  exit 1
  ;;
esac
if [ "$P" = P7 ]; then
  [ "$(docker inspect -f '{{.State.Running}}' lb1)" = false ] || {
    echo "P7 : arrêter lb1 d'abord"
    exit 1
  }
fi

docker exec client hey -z 10s -c 50 -q 200 "$URL" >/dev/null
docker exec client sonde.sh 120 "$URL" >"${tag}_sonde.csv" &
docker exec client hey -z 120s -c 50 -q 200 "$URL" >"${tag}_hey.txt" &
sleep 30
date +%s.%N >"${tag}_t_stop.txt"
eval "$FAULT"
[ "$P" = P9 ] && ./scripts/distribution.sh "$URL" 200 >"${tag}_dist.txt" &
sleep 60
date +%s.%N >"${tag}_t_start.txt"
eval "$FIX"
wait
./scripts/analyze_sonde.sh "${tag}_sonde.csv" | tee "${tag}_analyse.txt"
