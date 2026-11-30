# Projet 9 — Équilibrage de charge et haute disponibilité

Le laboratoire compare un serveur Nginx seul, trois serveurs derrière HAProxy et
deux répartiteurs HAProxy avec une VIP Keepalived. Le [rapport](rapport.md)
présente les mesures et les hypothèses H1–H10. Les sorties brutes sont dans
[`results/`](results/) et les traces réseau dans [`captures/`](captures/).

## Prérequis

- Hôte Linux natif avec Docker Engine, Docker Compose v2.33.1 ou ultérieur
  (prise en charge de `gw_priority`) et Buildx. L'utilisateur doit pouvoir
  exécuter `docker info`.
- Avec l'exécutable Compose autonome, utiliser `docker-compose` dans les
  commandes qui appellent directement Compose.
- Bash, Python 3.11+, curl et `flock` sur l'hôte. Wireshark ou `tcpdump` permet
  de lire les captures. La capture depuis les répartiteurs utilise leur
  `tcpdump` embarqué.
- Les réseaux `10.10.0.0/24`, `10.20.0.0/24` et `10.30.0.0/24` doivent être
  disponibles. Exécuter une seule architecture à la fois. Les scénarios
  agissent sur les conteneurs nommés `web1`, `web2`, `web3`, `lb1` et `lb2`.
- P9 nécessite `sch_netem` sur l'hôte. Au besoin, le charger avec
  `sudo modprobe sch_netem` avant le premier essai.

```bash
./scripts/run_phase2.sh check
```

## Démarrage et démo

| Architecture | Adresse depuis `client` | Points d'accès sur l'hôte |
|---|---|---|
| A1 — Nginx seul | `http://10.10.0.21/` | iperf3 sur `10.10.0.21:5201` depuis le client |
| A2 — HAProxy | `http://10.10.0.11/` | [Stats lb1](http://127.0.0.1:8404/) |
| A3 — HAProxy et VRRP | `http://10.10.0.100/` | [Stats lb1](http://127.0.0.1:8404/), [stats lb2](http://127.0.0.1:8414/), [Prometheus](http://127.0.0.1:9090/targets), [Grafana](http://127.0.0.1:3000/d/projet9/projet9) |

Les routes HTTP utiles sont `/` (identité du serveur), `/health`,
`/slow` (délai de 2 s) et `/big.bin` (10 Mio). Les identifiants de Grafana
pour ce labo local sont `admin` / `admin`.

```bash
./scripts/run_phase2.sh a1-up
docker exec client curl -fsSI http://10.10.0.21/
docker compose -f docker-compose.a1.yml down

./scripts/run_phase2.sh a2-up
./scripts/run_phase2.sh a2-smoke rr
for i in {1..6}; do
  docker exec client curl -fsSI http://10.10.0.11/ | grep -i '^X-Server:'
done
docker compose -f docker-compose.a2.yml down

./scripts/run_phase2.sh a3-up
./scripts/run_phase2.sh a3-smoke lc
docker exec client curl -fsSI http://10.10.0.100/ | grep -iE '^X-(LB|Server):'
docker stop lb1
for i in {1..20}; do
  if docker exec client curl -fsSI --max-time 1 http://10.10.0.100/ | grep -qi '^X-LB: lb2'; then
    docker exec client curl -fsSI http://10.10.0.100/ | grep -iE '^X-(LB|Server):'
    break
  fi
  sleep 1
done
docker start lb1
docker compose -f docker-compose.a3.yml down
```

Le même VIP est servi par `lb2` après l'arrêt de `lb1`. La configuration
nominale rend la VIP à `lb1` après son retour. Toutes les briques partagent
l'hôte Docker.

## Rejouer les mesures

Utiliser un nouveau répertoire par configuration. Chaque identifiant d'essai
est réservé au sein de sa campagne. Les fichiers de `results/` à la racine
constituent l'archive `hey`. Les nouvelles sorties utilisent `rxload`, qui
agrège tous les résultats par code HTTP, compte séparément les échecs de
transport et calcule les percentiles HTTP en regroupant les latences par
microseconde. Un essai nominal enchaîne 10 s de préchauffage, la fenêtre de
mesure et au moins 30 s de pause avant le prochain essai.

```bash
./scripts/run_phase2.sh a1-up
RUN_DIR=results/ma-campagne-nominale ./scripts/run_phase2.sh a1-loads
RUN_DIR=results/ma-campagne-pannes ./scripts/run_phase2.sh a1-pannes
docker compose -f docker-compose.a1.yml down

./scripts/run_phase2.sh a2-up
RUN_DIR=results/ma-campagne-nominale ./scripts/run_phase2.sh a2-loads rr
RUN_DIR=results/ma-campagne-algos ./scripts/run_phase2.sh a2-compare
RUN_DIR=results/ma-campagne-pannes CAPTURE_DIR=captures/ma-campagne \
  ./scripts/run_phase2.sh a2-pannes rr
# H9 : partager exactement l'algorithme, les poids et la limite CPU d'A3.
BALANCE=leastconn WEB3_CPUS=0.5 ./scripts/run_phase2.sh a2-up
for i in e1 e2 e3; do
  RUN_DIR=results/ma-campagne-h9 ./scripts/run_load.sh A2 lc C2 "$i" || break
  sleep 30
done
docker compose -f docker-compose.a2.yml down

./scripts/run_phase2.sh a3-up
RUN_DIR=results/ma-campagne-nominale ./scripts/run_phase2.sh a3-loads lc
CAPTURE_DIR=captures/ma-campagne ./scripts/run_phase2.sh a3-captures
RUN_DIR=results/ma-campagne-pannes CAPTURE_DIR=captures/ma-campagne \
  ./scripts/run_phase2.sh a3-pannes lc
docker compose -f docker-compose.a3.yml down
```

C3 et C4 utilisent 60 s et 30 s par palier. La pause de 30 s s'applique
entre les séries C4 complètes. Les variables `C3_SECONDS` et
`C4_SECONDS` permettent un pilote isolé dans un répertoire distinct. Le profil
C2 et celui des pannes limitent chaque worker à 200 req/s. P1 inclut le
redémarrage de `web2` pour P2. Les répertoires `retries-0`, `retries-3` et
`p7-nopreempt-*` conservent les variantes séparément. Les deux HAProxy
partagent les paramètres `BALANCE`, `W1`, `W2`, `W3` et `RETRIES`. Pour
rejouer un arrêt A3 avec une capture W5 unique, exécuter
`./scripts/run_phase2.sh a3-capture-p5 lc e1` avec de nouveaux répertoires.

```bash
RUN_DIR=results/ma-campagne-nominale ./scripts/summarize.py A2
RUN_DIR=results ./scripts/summarize.py A2 --output /tmp/digest-A2-historique.md
./scripts/analyze_sonde.sh essai_sonde.csv essai_t_stop.txt essai_t_start.txt
```

La sonde attend la fin de chaque requête (timeout de 0,5 s), puis 0,1 s avant
de reprendre. En régime nominal, les sondes sont espacées d'environ 0,1 s.
Lorsqu'une requête expire, cet espacement approche 0,6 s. Les horodatages
désignent le début des requêtes. La disponibilité est la proportion de
réponses 200. Une interruption observée est bornée par les réponses 200
qui encadrent une série d'échecs. Les horodatages de commande et de retour
de commande sont conservés séparément. Prometheus a un intervalle de
collecte de 5 s. Utiliser le CSV de la sonde et le pcap pour analyser les
événements plus courts.
