#!/bin/sh
set -eu

if [ "${RETRIES:-3}" -eq 0 ]; then
  redispatch='no option redispatch'
else
  redispatch='option redispatch'
fi
export RETRIES=${RETRIES:-3}
config=/tmp/haproxy.cfg
sed "s/@REDISPATCH@/$redispatch/" /usr/local/etc/haproxy/haproxy.cfg >"$config"
haproxy -c -f "$config"

if [ "${ENABLE_KEEPALIVED:-0}" = "1" ]; then
  # L'ordre eth0/eth1/eth2 n'est pas garanti : on trouve l'interface par son IP
  IFACE=$(ip -o -4 addr show | awk -v ip="$FRONT_IP" '$4 ~ "^"ip"/" {print $2}')
  [ -n "$IFACE" ] || {
    echo "interface pour $FRONT_IP introuvable" >&2
    exit 1
  }
  NP=""
  [ "${NOPREEMPT:-0}" = "1" ] && NP="nopreempt"
  sed -e "s/@IFACE@/$IFACE/g" \
    -e "s/@STATE@/${STATE:-BACKUP}/" \
    -e "s/@PRIORITY@/${PRIORITY:-100}/" \
    -e "s/@SRC_IP@/$FRONT_IP/" \
    -e "s/@PEER_IP@/$PEER_IP/" \
    -e "s/@NOPREEMPT@/$NP/" \
    /etc/keepalived/keepalived.conf.template >/etc/keepalived/keepalived.conf

  keepalived --dont-fork --log-console -f /etc/keepalived/keepalived.conf &
  KPID=$!
  haproxy -db -f "$config" &
  HPID=$!

  # docker stop => SIGTERM : keepalived émet une annonce priorité 0 (P5)
  trap 'kill -TERM "$KPID" 2>/dev/null || true; wait "$KPID" || true; kill -TERM "$HPID" 2>/dev/null || true; wait "$HPID" || true; exit 0' TERM INT

  # Le conteneur vit tant que keepalived vit : P8 (pkill haproxy) ne le tue pas
  while kill -0 "$KPID" 2>/dev/null; do
    sleep 1 &
    wait "$!"
  done
else
  exec haproxy -db -f "$config"
fi
