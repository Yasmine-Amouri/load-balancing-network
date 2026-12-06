#!/usr/bin/env bash
# Répartition : ./scripts/distribution.sh <url> [n]   (H3 : 33 % ± 2)
URL=${1:?url}
N=${2:-300}
for _ in $(seq "$N"); do
  docker exec client curl -sI "$URL" | tr -d '\r' | awk 'tolower($1)=="x-server:"{print $2}'
done | sort | uniq -c
echo "--- Cumul HAProxy (stot) ---"
curl -s "http://localhost:8404/;csv" 2>/dev/null | awk -F, '$1=="be_web" && $2 ~ /^web/ {print $2, $8}' || true
