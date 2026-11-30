#!/usr/bin/env bash
# Fonctions communes aux essais de charge et de panne.

PROJECT_ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
export RUN_DIR=${RUN_DIR:-"$PROJECT_ROOT/results/local"}

fail() { printf '%s\n' "$*" >&2; exit 1; }
journal() {
  mkdir -p "$RUN_DIR"
  printf '%s | %s\n' "$(date -u +'%FT%TZ')" "$*" | tee -a "$RUN_DIR/journal_mesures.log"
}

check_option() {
  [[ $1 =~ ^[1-9][0-9]*$ ]] || fail "Durée entière positive attendue : $1"
}

set_target() {
  case "$ARCH:$ALGO" in
    A1:na) BASE=http://10.10.0.21; CONTAINERS=(client web1);;
    A2:rr|A2:wrr|A2:lc|A2:src) BASE=http://10.10.0.11; CONTAINERS=(client web1 web2 web3 lb1);;
    A3:rr|A3:wrr|A3:lc|A3:src) BASE=http://10.10.0.100; CONTAINERS=(client web1 web2 web3 lb1 lb2);;
    *) fail "Architecture ou algorithme invalide : $ARCH $ALGO";;
  esac
  [[ $E =~ ^e[1-9][0-9]*$ ]] || fail "Identifiant d'essai invalide : $E"
}

container_env() {
  docker inspect --format '{{range .Config.Env}}{{println .}}{{end}}' "$1" |
    sed -n "s/^$2=//p"
}

lb_configuration() {
  local lb=$1 key
  for key in BALANCE W1 W2 W3 RETRIES; do
    printf '%s\n' "$(container_env "$lb" "$key")"
  done
}

vip_owner() {
  local lb addresses
  for lb in lb1 lb2; do
    addresses=$(docker exec "$lb" ip -o -4 addr show 2>/dev/null) || continue
    if awk '$4 == "10.10.0.100/24" {found=1} END {exit !found}' <<<"$addresses"; then
      printf '%s\n' "$lb"
    fi
  done
}

wait_endpoint() {
  local expected=$1 end=$((SECONDS + 40)) headers
  while (( SECONDS < end )); do
    if [[ $ARCH == A3 ]] && [[ $(vip_owner) != "$expected" ]]; then
      sleep 1
      continue
    fi
    if headers=$(docker exec client curl -fsSI --max-time 2 "$BASE/") &&
       grep -qi '^X-Server:' <<<"$headers"; then
      if [[ $ARCH != A3 ]] || grep -qiE "^X-LB: $expected[[:space:]]*$" <<<"$headers"; then
        return
      fi
    fi
    sleep 1
  done
  fail "Service indisponible ($BASE, VIP attendue : ${expected:-sans VIP})"
}

stats_port() { case "$1" in lb1) echo 8404;; lb2) echo 8414;; esac; }
server_stats() {
  local lb=$1
  curl -fsS --max-time 2 "http://127.0.0.1:$(stats_port "$lb")/;csv"
}

wait_backends() {
  local end=$((SECONDS + 30)) lb csv count ready
  local load_balancers=(lb1)
  if [[ $ARCH == A1 ]]; then return; fi
  if [[ $ARCH == A3 && ${1:-lb1} == lb1 ]]; then load_balancers+=(lb2); fi
  if [[ ${1:-lb1} == lb2 ]]; then load_balancers=(lb2); fi
  while (( SECONDS < end )); do
    ready=1
    for lb in "${load_balancers[@]}"; do
      csv=$(server_stats "$lb") || { ready=0; break; }
      count=$(awk -F, '$1=="be_web" && $2~/^web[123]$/ && $18=="UP" {n++} END {print n+0}' <<<"$csv")
      if [[ $count != 3 ]]; then ready=0; break; fi
    done
    if (( ready )); then return; fi
    sleep 1
  done
  fail 'Les trois serveurs doivent être UP avant le préchauffage.'
}

trial_open() {
  local scenario=$1 duration=$2 expected_owner=${3:-lb1}
  local key config cpu actual weight1 weight2 weight3 other
  local -a existing load_balancers=() nominal=()
  mkdir -p "$RUN_DIR"
  exec 9>"${TMPDIR:-/tmp}/projet9-measurement-${UID}.lock"
  flock -n 9 || fail 'Un essai utilise déjà la plateforme locale.'
  tag="$RUN_DIR/${ARCH}_${scenario}_${ALGO}_${E}"
  shopt -s nullglob
  existing=("$tag" "$tag".* "$tag"_*)
  shopt -u nullglob
  for key in "${existing[@]}"; do
    [[ ! -e $key && ! -L $key ]] || fail "Identifiant déjà utilisé : $tag"
  done

  if [[ $ARCH != A1 ]]; then
    load_balancers=(lb1)
    config=$(lb_configuration lb1)
    mapfile -t nominal <<<"$config"
    [[ ${#nominal[@]} == 5 ]] || fail 'Configuration HAProxy incomplète.'
    actual=${nominal[0]} weight1=${nominal[1]} weight2=${nominal[2]} weight3=${nominal[3]}
    case "$ALGO:$actual" in
      rr:roundrobin) [[ $weight1 == "$weight2" && $weight2 == "$weight3" ]] || fail 'rr exige des poids égaux.';;
      wrr:roundrobin) [[ $weight1 != "$weight2" || $weight2 != "$weight3" ]] || fail 'wrr exige des poids différents.';;
      lc:leastconn|src:source) ;;
      *) fail "L’algorithme déployé ($actual) ne correspond pas à $ALGO.";;
    esac
    if [[ $ARCH == A3 ]]; then
      load_balancers+=(lb2)
      other=$(lb_configuration lb2)
      [[ $config == "$other" ]] || fail 'Configurations de lb1 et lb2 différentes.'
    fi
  fi
  wait_endpoint "$expected_owner"
  wait_backends "$expected_owner"

  (
    set -o noclobber
    printf 'architecture=%s\nscenario=%s\nessai=%s\nalgo=%s\ngenerator=rxload\nprofil=%s\n' "$ARCH" "$scenario" "$E" "$ALGO" "$duration"
    printf 'host=%s\nkernel=%s\nlogical_cpus=%s\ncommit=%s\n' "$(hostname)" "$(uname -r)" "$(nproc)" "$(git -C "$PROJECT_ROOT" rev-parse --short HEAD 2>/dev/null || printf inconnu)"
    printf 'docker=%s\n' "$(docker version --format '{{.Server.Version}}')"
    printf 'warmup_seconds=10\nstarted_at=%s\n' "$(date -u +'%FT%TZ')"
    for key in "${CONTAINERS[@]}"; do
      cpu=$(docker inspect --format '{{.HostConfig.NanoCpus}}' "$key")
      printf '%s.nano_cpus=%s\n' "$key" "$cpu"
    done
    for key in "${load_balancers[@]}"; do
      printf '%s.image=%s\n%s.stop_signal=%s\n' "$key" "$(docker inspect --format '{{.Image}}' "$key")" \
        "$key" "$(docker inspect --format '{{.Config.StopSignal}}' "$key")"
      printf '%s.balance=%s\n%s.weights=%s/%s/%s\n%s.retries=%s\n' \
        "$key" "$actual" "$key" "$weight1" "$weight2" "$weight3" "$key" "${nominal[4]}"
      if [[ ${nominal[4]} == 0 ]]; then
        printf '%s.redispatch=off\n' "$key"
      else
        printf '%s.redispatch=on\n' "$key"
      fi
      if [[ $ARCH == A3 ]]; then
        printf '%s.state=%s\n%s.nopreempt=%s\n' \
          "$key" "$(container_env "$key" STATE)" "$key" "$(container_env "$key" NOPREEMPT)"
      fi
    done
    if [[ $ARCH == A3 ]]; then printf 'vip_before=%s\n' "$expected_owner"; fi
  ) >"${tag}_meta.txt"
  trial_active=1
  journal "début ${tag##*/} ($duration)"
}

finish_trial() {
  local status=$1
  if [[ ${trial_active:-0} == 1 ]]; then
    printf 'exit_status=%s\nfinished_at=%s\n' "$status" "$(date -u +'%FT%TZ')" >>"${tag}_meta.txt"
    journal "fin ${tag##*/} (code $status)"
  fi
}

snapshot_stats() {
  local suffix=$1
  server_stats "$OWNER" >"${tag}_${suffix}_${OWNER}.csv"
}

run_generator() { docker exec client rxload "$@"; }
