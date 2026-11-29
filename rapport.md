# Projet 9 — Équilibrage de charge et haute disponibilité des services réseau
## Compte rendu des architectures A2 et A3

> **État du document : provisoire.** Les mesures de charge et de panne ont été exécutées
> les 29/11/2026 (16:15 → 19:27, voir `results/journal_mesures.log`). Quatre points
> empêchent de conclure définitivement :voir §13 « Limites et travaux restants ».
> Les tableaux ci-dessous ne contiennent que des valeurs mesurées ; les cellules non
> mesurées sont marquées explicitement.

---

## 1. Contenu du dépôt

```
├── docker-compose.a1.yml      A1 — référence (phase 1)
├── docker-compose.a2.yml      A2 — répartition de charge
├── docker-compose.a3.yml      A3 — haute disponibilité + supervision
├── web/                       Nginx : /, /health, /slow (njs), /big.bin, stub_status
├── client/                    hey v0.1.4, curl, iperf3, sonde.sh
├── lb/                        HAProxy 3.0.27 + Keepalived (image lb-haproxy:1)
│   ├── haproxy.cfg            algorithme et poids pilotés par variables d'environnement
│   ├── keepalived.conf.template
│   └── entrypoint.sh          détection d'interface par IP, HAProxy en arrière-plan
├── monitoring/                Prometheus v3.5.0, Grafana 12.1.0, dashboard provisionné
├── scripts/                   run_load.sh, run_panne.sh, run_phase2.sh, analyze_sonde.sh,
│                              distribution.sh, summarize.py
├── results/                   sorties brutes hey, CSV sonde, journaux, digests
└── captures/                  W1, W6 (A1). W2–W5 non réalisées (voir §13)
```

## 2. Démarrage

```bash
sudo pacman -S --needed git docker docker-compose docker-buildx
sudo systemctl enable --now docker && sudo usermod -aG docker $USER   # relogin
sudo modprobe sch_netem                                             # requis pour P9

./scripts/run_phase2.sh check
./scripts/run_phase2.sh a2-up && ./scripts/run_phase2.sh a2-smoke
./scripts/run_phase2.sh a3-up && ./scripts/run_phase2.sh a3-smoke
```

Variables de configuration :`BALANCE` (roundrobin|leastconn|source), `W1/W2/W3` (poids),
`RETRIES` (0 = sans redispatch), `WEB3_CPUS`, `NOPREEMPT`, `LB1_STATE`.
**Une seule architecture à la fois** (mêmes sous-réseaux, même port 8404).

## 3. Architectures et adressage

| Architecture | Équipements | Point d'entrée | SPOF |
|---|---|---|---|
| A1 | client, web1 | 10.10.0.21 | web1 |
| A2 | client, lb1, web1–web3 | 10.10.0.11 | lb1 |
| A3 | client, lb1, lb2, web1–web3, supervision | 10.10.0.100 (VIP) | aucun |

Trois réseaux bridge :`net_front` 10.10.0.0/24 (clients, VIP, VRRP),
`net_back` 10.20.0.0/24 (répartiteurs → serveurs), `net_mgmt` 10.30.0.0/24 (supervision).
Adresses statiques, dernier octet = rôle (.11–.19 répartiteurs, .21–.29 web, .31–.39 supervision, .50 client, .100 VIP).

**Vérification d'isolation (exécutée, journal 16:19:07)** :le client ne peut pas joindre
`http://10.20.0.21/` — les serveurs web ne sont plus sur `net_front` en A2/A3.

Paramètres conservés du rapport de conception :health checks `inter 2s fall 3 rise 2`
(détection ≤ 6 s, réintégration ≤ 4 s), VRRP unicast VRID 51, priorités 150/100,
`advert_int 1`, `vrrp_script` interval 1 / fall 2 / weight −60.
**Écart** :`cap_add` inclut `NET_RAW` en plus de `NET_ADMIN` (socket VRRP protocole 112
et ARP gratuit).

## 4. Protocole de mesure

Repris de A1 pour rester comparable :préchauffage de 10 s **avec les mêmes paramètres**,
non comptabilisé ;3 essais e1/e2/e3 ;pause ≥ 30 s ;`tee` systématique ;
convention `ARCHI_scénario_algorithme_essai` ;journal horodaté.

`-q 200` par client en C1/C2/C6 (charge imposée), **pas de `-q`** en C3/C5 (capacité maximale).
Seuil de saturation :CPU ≥ 90 % de la limite (soit 45 % pour un web à 0,5 CPU)
**ou** p95 ≥ 5 × celui de C1.

**Écarts de protocole par rapport à A1, tous consignés :**

| Écart | Motif |
|---|---|
| C3 :8 s au lieu de 25 s | plafond de 1 000 000 résultats conservés par hey. **Insuffisant pour lc et A3 :voir §13.2** |
| C4 :10 s par palier au lieu de 25 s | même plafond |
| C4 :un seul essai (e1) | comme en A1, limitation de la durée d'expérimentation |
| Pannes :1 essai pour P1/P3/P4 (A2) | écart au §7.7 (×3 attendu), à corriger |
| P9 :non exécuté | module `sch_netem` absent au moment de la campagne |

---

## 5. A2 — Scénarios de charge

### C0 — Validation de la chaîne

**Objectif.** Vérifier que lb1 répond et que chaque réponse identifie le serveur.

```bash
docker exec client curl -sI http://10.10.0.11/ | grep -i x-server   # ×6
./scripts/distribution.sh http://10.10.0.11/ 300
docker exec client hey -n 100 -c 1 http://10.10.0.11/
```

| Indicateur | e1 | e2 | e3 | Médiane | Min–max |
|---|---|---|---|---|---|
| Débit (req/s) | 18 744,85 | 18 822,73 | 17 461,45 | 18 744,85 | 17 461,45–18 822,73 |
| p95 (ms) | 0,1 | 0,1 | 0,2 | 0,1 | 0,1–0,2 |
| p99 (ms) | 0,6 | 0,5 | 0,5 | 0,5 | 0,5–0,6 |

**Interprétation.** Les 100 requêtes aboutissent en 5,3 ms environ, sans intermédiaire
autre que lb1. La sonde de répartition (§6) confirme l'alternance web1 → web2 → web3.
La chaîne client → lb1 → webX est validée.

### C1 — Charge faible (10 clients, 200 req/s chacun, 60 s)

**Objectif.** Référence hors saturation, comparable à A1.

```bash
./scripts/run_load.sh A2 rr C1 e1     # préchauffage 10 s mêmes paramètres, puis 60 s
```

| Indicateur | e1 | e2 | e3 | Médiane | Min–max |
|---|---|---|---|---|---|
| Débit (req/s) | 1 999,93 | 1 999,91 | 1 999,89 | 1 999,91 | 1 999,89–1 999,93 |
| p50 (ms) | 0,2 | 0,2 | 0,2 | 0,2 | 0,2 |
| p95 (ms) | 0,4 | 0,4 | 0,5 | 0,4 | 0,4–0,5 |
| p99 (ms) | 0,5 | 0,6 | 0,6 | 0,6 | 0,5–0,6 |
| Plus lente (ms) | 0,9 | 1,4 | 1,3 | 1,3 | 0,9–1,4 |
| Requêtes totales† | 120 000 | 120 000 | 120 000 | — | — |

CPU médian :web1 1,3 %, web2 1,2 %, web3 1,2 %, lb1 12,8 %, client 10,5 %.

**Interprétation.**
- **Le répartiteur n'ajoute pas de latence mesurable.** p95 0,4 ms et p99 0,6 ms,
  contre 0,4 ms et 0,5 ms en A1 :l'écart est à la résolution de hey (0,1 ms).
- Débit :99,996 % des 2 000 req/s demandés. Écart entre essais 0,002 % :reproductible.
- Aucun serveur n'est proche de la saturation (1,2–1,3 % pour un plafond à 50 %).
- **Coût du répartiteur en CPU** :lb1 consomme 12,8 %, soit environ 10 fois un serveur web.
  À charge égale, A2 consomme davantage de CPU total qu'A1 — c'est le prix de la couche
  de répartition, à mettre en regard du gain en capacité (C3).

### C2 — Charge nominale (50 clients, 200 req/s, 60 s)

**Objectif.** Fonctionnement normal ;sert de charge de fond aux scénarios de panne.

| Indicateur | e1 | e2 | e3 | Médiane | Min–max |
|---|---|---|---|---|---|
| Débit (req/s) | 9 999,56 | 9 999,66 | 9 999,70 | 9 999,66 | 9 999,56–9 999,70 |
| p50 (ms) | 0,2 | 0,2 | 0,2 | 0,2 | 0,2 |
| p95 (ms) | 0,4 | 0,4 | 0,4 | 0,4 | 0,4 |
| p99 (ms) | 0,9 | 0,9 | 0,9 | 0,9 | 0,9 |
| Plus lente (ms) | 3,7 | 3,4 | 4,1 | 3,7 | 3,4–4,1 |
| Requêtes totales† | 600 000 | 600 000 | 600 000 | — | — |

CPU médian :web1 4,0 %, web2 3,9 %, web3 4,0 %, lb1 37,3 %, client 35,2 %.

**Interprétation.**
- 99,997 % de la cible ;écart entre essais 0,001 %. Les mesures sont complètes et reproductibles.
- **Les serveurs sont très loin de la saturation** :4 % pour un plafond de 50 %, soit 8 %
  de leur capacité. En A1, la même charge de 10 000 req/s mettait web1 à 18–34 %.
  La charge est ici divisée par trois.
- p95 identique à A1 (0,4 ms) ;p99 légèrement supérieur (0,9 contre 0,7 ms), écart de
  0,2 ms qui reste du même ordre que la gigue observée sur la requête la plus lente.
- Le générateur n'est pas le goulot :35,2 % d'un cœur, soit environ 1,8 % d'un hôte
  de 20 cœurs, très loin de la limite de 80 %.
- **Attention** :ces fichiers proviennent de la campagne de comparaison (web3 à 0,25 CPU,
  §6). À 10 000 req/s aucun serveur n'est saturé, donc la différence de quota ne change
  pas le résultat — mais la configuration nominale doit être rétablie pour les essais
  de panne (voir §13.1).

### C3 — Charge forte (200 clients, sans `-q`, 8 s)

**Objectif.** Débit maximal d'A2, référence pour H1 et H2.

| Indicateur | e1 | e2 | e3 | Médiane | Min–max |
|---|---|---|---|---|---|
| Débit (req/s) | 100 067,35 | 99 941,10 | 100 406,61 | 100 067,35 | 99 941,10–100 406,61 |
| p50 (ms) | 0,4 | 0,4 | 0,4 | 0,4 | 0,4 |
| p95 (ms) | 2,5 | 2,5 | 2,3 | 2,5 | 2,3–2,5 |
| p99 (ms) | 67,4 | 67,8 | 68,3 | 67,8 | 67,4–68,3 |
| Plus lente (ms) | 83,7 | 83,3 | 85,8 | 83,7 | 83,3–85,8 |
| Requêtes totales† | ≈ 800 000 | ≈ 799 000 | ≈ 803 000 | — | — |

**Interprétation.**
- **H1 :débit multiplié par 2,98** par rapport à A1 (33 554 req/s), soit exactement la
  borne haute de la fourchette 2,5–3 attendue. 100 067 ≈ 3 × 33 554 à 0,6 % près.
  **Réserve importante** :cet essai a été écrasé par la campagne de comparaison, où
  web3 est limité à 0,25 CPU (§13.1). Le chiffre doit être reconduit en configuration
  homogène avant d'être retenu comme résultat nominal.
- **H2 :p95 divisé par 34** (2,5 ms contre 84,5 ms en A1). C'est le résultat le plus net
  de la campagne :à charge maximale, A1 fait la queue, A2 non.
- **La latence reste bimodale**, comme en A1 :p50 0,4 ms et p95 2,5 ms, mais p99 67,8 ms.
  Environ 1 à 2 % des requêtes tombent vers 67–86 ms, contre 6 % en A1. Cause probable
  (non vérifiée) :le quota CFS de 0,5 CPU est consommé sur une période de 100 ms, et les
  requêtes arrivées entre-temps attendent la période suivante. La répartition sur trois
  serveurs réduit la fréquence de cet événement sans le supprimer.
- Reproductibilité :écart de débit 0,47 %, percentiles stables à 1 ms près.
- **Les CPU relevés sur ce scénario ne sont pas exploitables** (voir §13.3).

### C4 — Montée en charge (10 → 400 clients, 10 s par palier, e1)

| Clients | Débit (req/s) | p50 (ms) | p95 (ms) | p99 (ms) |
|---|---|---|---|---|
| 10 | 1 999,52 | 0,2 | 0,4 | 0,6 |
| 50 | 9 997,49 | 0,2 | 0,4 | 0,9 |
| 100 | 19 988,61 | 0,3 | 0,6 | 1,2 |
| 200 | 39 987,47 | 0,4 | 0,8 | 1,7 |
| 400 | 79 842,93 | 0,6 | 1,7 | 2,7 |

**Interprétation.**
- **Aucun point de rupture jusqu'à 400 clients.** Le seuil défini (p95 ≥ 1 s ou erreurs ≥ 1 %)
  n'est jamais approché :le p95 culmine à 1,7 ms.
- **A1 se dégradait dès 100 clients** (p95 23,8 ms) ;A2 y reste à 0,6 ms, soit 40 fois moins.
  À 400 clients, A1 plafonnait à 21 579 req/s avec un p95 de 82,7 ms ;A2 sert 79 843 req/s
  avec 1,7 ms — **3,7 fois le débit et 49 fois moins de latence**.
- Le palier 400 atteint 79 843 req/s pour une cible de 80 000 (400 × 200) :la limite
  observée est celle du générateur, pas de la plateforme. **La capacité réelle d'A2
  n'est donc pas atteinte par C4** ;c'est C3 (sans `-q`) qui la mesure.
- Chaque palier reste sous le plafond de 1M résultats (798 429 au maximum).

### C5 — Transferts lourds (20 clients, `/big.bin` 10 Mo, 60 s)

| Indicateur | e1 | e2 | e3 | Médiane | Min–max |
|---|---|---|---|---|---|
| Débit de transfert (Mb/s) | 188 795 | 186 624 | 157 196 | 186 624 | 157 196–188 795 |
| Requêtes/s | 2 250,61 | 2 224,73 | 1 873,92 | 2 224,73 | 1 873,92–2 250,61 |
| p50 (ms) | 8,5 | 8,5 | 9,1 | 8,5 | 8,5–9,1 |
| p95 (ms) | 14,0 | 14,4 | 21,7 | 14,4 | 14,0–21,7 |
| p99 (ms) | 17,1 | 17,4 | 30,3 | 17,4 | 17,1–30,3 |
| Plus lente (ms) | 31,6 | 29,4 | 54,2 | 31,6 | 29,4–54,2 |

Formule :`Total data × 8 ÷ Total ÷ 1 000 000`.
CPU médian :web1 26,0 %, web2 25,4 %, web3 24,8 %, **lb1 748,1 %**, client 504,1 %.

**Interprétation.**
- **Débit multiplié par 4,28** par rapport à A1 (43 610 Mb/s).
- **Le facteur limitant s'est déplacé vers lb1.** Les trois serveurs sont à 25–26 % pour
  un plafond de 50 %, donc à moitié de leur capacité ;lb1 consomme 7,5 cœurs. En A1,
  c'était web1 qui plafonnait. Le gain de 4,3× est donc borné par le répartiteur, pas
  par la ferme — ce qui suggère qu'une ferme plus large continuerait à monter.
- **Le profil de latence change de nature.** A1 avait deux groupes (6,6 ms et 90–100 ms,
  signature du quota CPU). A2 a une distribution resserrée :p50 8,5 ms, p95 14,4 ms,
  p99 17,4 ms. Les serveurs ne sont plus throttled ;le temps est dominé par le transfert.
- **Reproductibilité moindre** :17 % d'écart entre e1 et e3 (188 795 contre 157 196),
  avec un p99 qui double sur e3. À 22 Go/s de copie mémoire, la mesure devient sensible
  à l'activité de l'hôte. Trois essais ne suffisent pas à stabiliser cette valeur.
- Ces débits se mesurent sur un pont virtuel Docker, en mémoire. Ils n'ont de sens
  que相对比较 entre architectures. **R0 n'a pas été rejoué en A2** :on ne peut donc pas
  affirmer, comme en A1, que le réseau n'est pas le facteur limitant.

### C6 — Trafic mixte (45 clients sur `/`, 5 sur `/slow`, 60 s)

Requêtes courtes (`/`) :

| Indicateur | e1 | e2 | e3 | Médiane | Min–max |
|---|---|---|---|---|---|
| Débit (req/s) | 8 999,58 | 8 999,71 | 8 999,68 | 8 999,68 | 8 999,58–8 999,71 |
| p50 (ms) | 0,2 | 0,2 | 0,2 | 0,2 | 0,2 |
| p95 (ms) | 0,4 | 0,4 | 0,4 | 0,4 | 0,4 |
| p99 (ms) | 0,8 | 0,8 | 0,8 | 0,8 | 0,8 |
| Plus lente (ms) | 3,0 | 2,6 | 2,5 | 2,6 | 2,5–3,0 |

Requêtes longues (`/slow`) :

| Indicateur | e1 | e2 | e3 | Médiane | Min–max |
|---|---|---|---|---|---|
| Débit (req/s) | 2,50 | 2,50 | 2,50 | 2,50 | 2,50 |
| p50 (ms) | 2 000,4 | 2 000,2 | 2 000,3 | 2 000,3 | 2 000,2–2 000,4 |
| p95 (ms) | 2 002,0 | 2 001,7 | 2 001,5 | 2 001,7 | 2 001,5–2 002,0 |
| p99 (ms) | 2 002,7 | 2 002,1 | 2 002,2 | 2 002,2 | 2 002,1–2 002,7 |

CPU médian :webs 3,7–3,8 %, lb1 35,1 %, client 32,5 %.

**Interprétation.**
- Les requêtes longues n'affectent pas les courtes :p95 0,4 ms, identique à C2 et à A1.
- `/slow` répond en 2 000,3 ms, soit 2 s + 0,3 ms de traitement. Le `timeout server 30s`
  d'HAProxy ne coupe pas ces requêtes, et le surcoût du répartiteur sur une requête
  longue est inférieur à celui mesuré en A1 (1,2 ms) — non significatif à cette résolution.
- Débits attendus atteints :99,996 % sur `/`, 100 % sur `/slow`.
- **Ce scénario ne stresse pas assez la ferme pour départager les algorithmes** (§7, H10).

---

## 6. A2 — Répartition et comparaison d'algorithmes

### Répartition nominale (H3)

```bash
./scripts/distribution.sh http://10.10.0.11/ 300
```

| Algorithme | web1 | web2 | web3 | Écart à 33,33 % |
|---|---|---|---|---|
| roundrobin | 100 | 100 | 100 | 0,00 % |
| leastconn | 100 | 100 | 100 | 0,00 % |
| roundrobin pondéré 2/2/1 | 120 | 120 | 60 | conforme aux poids (40/40/20) |
| source | 0 | 300 | 0 | 100 % sur un seul serveur |

Compteurs cumulés HAProxy (`stot`) en roundrobin :web1 98 860, web2 98 859, web3 98 859,
soit **33,333 % chacun, écart 0,001 %**.

**Interprétation.**
- **H3 confirmée**, mais par deux instruments indirects :une sonde de 300 requêtes hors
  charge, et les compteurs cumulés du backend. **La mesure dédiée sous C2 n'a pas été
  faite** (voir §13.4) ;la conclusion est solide mais la méthode doit être alignée sur §7.2.
- **`source` illustre exactement sa limite** :avec un seul conteneur client, donc une
  seule IP source, le hachage envoie **tout** le trafic sur web2. Les CPU le confirment
  sans ambiguïté :web1 et web3 à 0,0 %, web2 à 9,6 %. Ce n'est pas un défaut de
  configuration, c'est le comportement attendu de l'affinité de session avec peu de clients.

### Comparaison — web3 limité à 0,25 CPU

Configuration :`WEB3_CPUS=0.25`, poids 2/2/1 pour wrr, C2 + C3 + C6, trois essais chacun.

**C3 — débit maximal et latence**

| Algorithme | Débit médian (req/s) | Min–max | p95 médian (ms) | p99 médian (ms) |
|---|---|---|---|---|
| roundrobin | 100 067,35 | 99 941–100 407 | 2,5 | 67,8 |
| roundrobin pondéré 2/2/1 | 135 215,94 | 131 624–140 152 | 2,5 | 51,1 |
| leastconn | 205 434,82 | 204 289–206 203 | 1,7 | 6,1 |
| source | 98 914,16 | 98 488–101 004 | 2,1 | 71,5 |

CPU maximum relevé (échantillonnage peu fiable, §13.3) :en rr, web3 atteint 25,5 %
— son plafond à 0,25 CPU — pendant que web1/web2 restent vers 24 %. En lc, web1 et web2
montent à 50 % et web3 reste à 24,8 %.

**Interprétation.**
- **La hiérarchie est nette et cohérente avec la théorie** :quand un serveur est deux fois
  moins capable, roundrobin l'ignore et se cale sur lui (100k) ;le pondéré lui donne
  moins de parts (+35 %, 135k) ;leastconn observe les connexions actives et se réajuste
  seul (+105 %, 205k).
- **leastconn est le seul à exploiter pleinement les deux serveurs rapides** :web1 et
  web2 atteignent leur plafond de 50 %, web3 reste au sien. C'est le comportement
  attendu d'un algorithme sensible à la charge réelle.
- **H4 partiellement confirmée.** leastconn améliore bien le p95 (1,7 contre 2,5 ms,
  −32 %) et surtout le p99 (6,1 contre 67,8 ms, ÷11). Le pondéré **n'améliore pas le p95**
  (2,5 ms, identique) mais améliore le p99 (51,1 contre 67,8 ms, −25 %) et le débit.
  L'hypothèse était formulée sur le p95 seul :elle est vérifiée pour lc, infirmée pour wrr.
- **Réserves** :les percentiles de lc sont calculés sur les seules 1 000 000 premières
  requêtes sur 1 643 000 (§13.2) ;ceux de wrr sur 1 000 000 sur 1 082 000. Le classement
  des débits est fiable, celui des p99 pour lc ne l'est pas.
- `source` à 98 914 req/s sert de contrôle :tout sur web2 (0,5 CPU), on retrouve
  sensiblement le débit d'un serveur unique — mais 2,95 fois celui mesuré en A1 pour
  un serveur identique. Cet écart inexpliqué est discuté en §13.5.

**C2 et C6 — charge nominale et trafic mixte**

| Algorithme | C2 débit (req/s) | C2 p95 (ms) | C6 `/` p95 (ms) | C6 `/` p99 (ms) |
|---|---|---|---|---|
| roundrobin | 9 999,66 | 0,4 | 0,4 | 0,8 |
| pondéré 2/2/1 | 9 999,72 | 0,4 | 0,4 | 0,9 |
| leastconn | 9 999,69 | 0,4 | 0,4 | 1,0 |
| source | 9 999,63 | 0,3 | 0,3 | 0,5 |

**Interprétation.**
- **À charge nominale, tous les algorithmes se valent.** Le débit est imposé par `-q 200`
  et les serveurs sont à moins de 6 % de CPU :aucun n'est saturé, donc aucune stratégie
  n'a d'occasion de se distinguer. C'est un résultat en soi :le choix de l'algorithme
  ne compte qu'à l'approche de la saturation.
- **H10 non concluante.** Le p95 de `/` en C6 vaut 0,4 ms en leastconn comme en
  roundrobin. L'écart recherché est sous la résolution de hey (0,1 ms). Les cinq
  connexions `/slow` ne suffisent pas, à 9 000 req/s répartis sur trois serveurs, à
  occuper un serveur au point de pénaliser les requêtes courtes. **Le scénario C6
  devrait être durci** (davantage de `/slow`, ou charge proche de la saturation) pour
  tester cette hypothèse.
- `source` affiche les meilleurs p95/p99 (0,3 / 0,5 ms) :tout le trafic va sur un seul
  serveur, il n'y a donc ni contention entre serveurs ni file d'attente répartie. Ce
  n'est pas un avantage exploitable — c'est le symptôme du déséquilibre, et cette
  configuration n'a aucune tolérance à la panne de web2.

**Algorithme retenu pour A3 :`leastconn`**, pour son débit (+105 % en C3 hétérogène),
son p99 et sa capacité à s'adapter sans réglage manuel.

---

## 7. A2 — Scénarios de panne

Charge de fond C2 prolongée à 120 s ;panne à t = 30 s ;réparation à t = 90 s ;
sonde en parallèle (1 requête / 0,1 s, timeout 0,5 s).

**Méthode.** Comme en A1 (P0), la disponibilité est calculée **à partir de la sonde**,
pas de hey :pendant une panne, hey bloque ses workers sur des connexions en attente et
sous-compte les échecs. Deux disponibilités sont données :par requêtes (définition du
sujet) et temporelle (plus représentative, la sonde émettant moins de requêtes pendant
la panne puisque chacune peut attendre 0,5 s).

| Scénario | Essais | Coupure (sonde) | Dispo par requêtes | Dispo temporelle | Échecs sonde |
|---|---|---|---|---|---|
| P1 — arrêt de web2, `retries 3` + redispatch | e1 | 0,71 s | 98,68 % | 99,40 % | 14 / 1059 |
| P1 — arrêt de web2, `retries 0` (sans redispatch) | e2 | 0,71 s | 98,68 % | 99,40 % | 14 / 1061 |
| P3 — arrêt de web2 **et** web3 | e1 | 1,32 s | 98,38 % | 98,89 % | 17 / 1049 |
| P4 — arrêt de lb1 | e1 | **60,53 s** | 84,47 % | **49,17 %** | 102 / 657 |
| P9 — latence 200 ms sur web1 | — | **non exécuté** | — | — | — |

### P1 et P2 — Panne d'un serveur et retour

**Interprétation.**
- **Le service survit à la perte d'un serveur** :coupure de 0,71 s, contre 60,6 s en A1
  pour la perte de web1. Le trafic bascule sur web1 et web3, puis web2 est réintégré
  automatiquement au `docker start` — c'est P2, observé dans le même essai.
- **La coupure de 0,71 s est bien inférieure au délai de détection de 6 s.** Elle
  correspond aux requêtes envoyées à web2 entre l'arrêt du conteneur et son retrait
  effectif de la rotation, plus le temps de bascule. La fenêtre de 6 s est un majorant
  théorique (3 échecs × 2 s), pas la durée d'indisponibilité perçue.
- **H5 non concluante.** Les essais avec et sans redispatch donnent des résultats
  **identiques** :0,71 s et 14 échecs dans les deux cas. L'effet attendu (des erreurs
  sans redispatch, quasi nulles avec) n'est pas observable avec cette sonde :à 10 req/s,
  la résolution de 0,1 s est trop grossière pour départager deux fenêtres sub-secondes.
  **L'instrument adapté serait le compteur d'erreurs de hey**, dont l'extraction est
  actuellement cassée (§13.3). En l'état, on ne peut ni confirmer ni infirmer H5.
- Les temps de détection et de réintégration côté HAProxy (journaux `DOWN`/`UP`
  horodatés) **n'ont pas été sauvegardés**, et le conteneur lb1 a été recréé depuis :
  ces valeurs ne sont plus récupérables pour ces essais.

### P3 — Panne de deux serveurs

**Interprétation.** Le service est maintenu par web1 seul, avec une coupure de 1,32 s
— moins du double de P1, alors que deux serveurs tombent simultanément. La hausse de
latence attendue n'est pas mesurable ici :avec `-q 200`, la charge de 10 000 req/s reste
inférieure à ce qu'un serveur unique peut absorber hors saturation. **Le scénario serait
plus discriminant sans `-q`.**

### P4 — Panne du répartiteur (SPOF)

| Indicateur | e1 |
|---|---|
| Arrêt de lb1 | t = 30 s |
| Redémarrage | 60,25 s plus tard |
| Coupure mesurée (sonde) | **60,53 s** |
| Disponibilité temporelle | **49,17 %** |
| Disponibilité par requêtes | 84,47 % |
| Réponses 200 pendant la coupure | 0 |

**Interprétation.**
- **H6 confirmée.** La coupure (60,53 s) couvre **toute** la durée d'arrêt de lb1
  (60,25 s), à 0,3 s près. Aucune réponse 200 pendant la fenêtre. Le service ne reprend
  qu'au redémarrage manuel :il n'existe aucun mécanisme de récupération.
- **Le SPOF s'est déplacé, il n'a pas disparu.** A1 tombait avec web1 ;A2 tombe avec lb1.
  C'est la justification directe d'A3.
- Comme en A1, l'écart entre les deux disponibilités (84,47 % contre 49,17 %) vient de
  la sonde :pendant la panne chaque requête peut attendre 0,5 s avant d'échouer, contre
  environ 1 ms en fonctionnement normal. Elle émet donc moins de requêtes pendant la
  panne, ce qui sous-représente les échecs. **La disponibilité temporelle est la valeur
  à retenir.**

---

## 8. A3 — Haute disponibilité

### Vérifications préalables

```bash
docker exec lb1 ip -4 addr show | grep 10.10.0.100      # VIP sur lb1 (journal 18:39:26)
docker exec client curl -sI http://10.10.0.100/         # X-Server + X-LB
curl -s http://localhost:9090/api/v1/targets            # 6 cibles "up"
```

Les six cibles Prometheus sont `up` (journal 18:39:49) :lb1:8405, lb2:8405,
web1–3:9113, cadvisor:8080. Grafana est joignable sur `localhost:3000`, dashboard
« Projet 9 — LB & HA » provisionné.

### Charges

| Scénario | Débit médian | Min–max | p95 médian | p99 médian |
|---|---|---|---|---|
| C0 (100 requêtes) | 17 409,39 req/s | 16 802–18 520 | 0,1 ms | 0,6 ms |
| C2 (50 clients, `-q 200`, 60 s) | 9 999,49 req/s | 9 999,10–9 999,69 | 0,4 ms | 0,9 ms |
| C3 (200 clients, sans `-q`, 8 s) | 232 075,71 req/s | 229 167–235 419 | 2,3 ms | 5,5 ms |
| C6 `/` (45 clients, 60 s) | 8 999,67 req/s | 8 999,67–8 999,78 | 0,4 ms | 0,9 ms |
| C6 `/slow` (5 clients, 60 s) | 2,50 req/s | 2,50–2,50 | 2 001,4 ms | 2 002,3 ms |

CPU médian en C2 :lb1 40,0 %, **lb2 0,2 %**, webs 4,3–4,5 %, client 37,6 %.
CPU médian en C3 :lb1 672 %, lb2 0,1 %, **web1 49,7 %, web2 50,0 %, web3 49,2 %**, client 419 %.

**Interprétation.**
- **H9 confirmée.** En C2, A3 sert 9 999,49 req/s contre 9 999,69 en A2 (écart 0,002 %),
  avec un p95 identique (0,4 ms). **Le coût de la redondance est nul à la résolution de
  l'outil**, très en deçà des 5 % tolérés. Le CPU le confirme :lb2 consomme 0,2 % d'un
  cœur en veille, il ne fait qu'écouter les annonces VRRP.
- **C3 :les trois serveurs sont saturés** (49,2–50,0 % pour un plafond de 50 %). C'est
  la seule mesure de saturation propre de toute la campagne :configuration homogène,
  critère CPU rempli. Le débit de 232 076 req/s est donc bien la capacité de la ferme.
- **Le débit représente 6,92 fois celui d'A1**, très au-delà des 2,5–3 de H1. Cet écart
  avec l'hypothèse est discuté en §13.5 — il ne peut pas être attribué à la seule
  répartition.
- **Réserves** :les percentiles de C3 portent sur 1 000 000 de requêtes sur environ
  1 857 000 (§13.2) ;les CPU de C3 sont sous-échantillonnés (§13.3), mais l'accord entre
  les trois serveurs et le plafond théorique les rend crédibles sur ce scénario précis.
- Le générateur n'est pas le goulot :419 % d'un cœur, soit environ 21 % d'un hôte de
  20 cœurs, sous la limite de 80 %.

### Pannes du répartiteur

| Scénario | Essais | Coupure (sonde) | Dispo temporelle | Échecs sonde | Attendu (conception) |
|---|---|---|---|---|---|
| P5 — `docker stop lb1` (arrêt propre) | e1, e2, e3 | **3,25 s** (3,25 / 3,25 / 3,25) | 97,28 % | 6 | **< 1 s** |
| P6 — `docker kill lb1` (panne brutale) | e1, e2, e3 | **3,25 s** (3,25 / 3,25 / 3,25) | 97,27 % | 6 | ≈ 3,6 s |
| P7 — retour, préemption | e1 | aucune | 100 % | 0 / 1132 | brève coupure possible |
| P7 — retour, `nopreempt` | e2 | aucune | 100 % | 0 / 1133 | pas de coupure |
| P8 — `pkill haproxy` sur lb1 | e1, e2, e3 | **4,96 s** (4,96 / 4,96 / 4,94) | 95,85 % | 46 | ≤ 2 à 3 s |

**P6 — panne brutale :accord avec la théorie.**
La RFC 5798 donne `Master_Down_Interval = 3 × advert_int + (256 − priorité)/256`
= 3 + 156/256 = **3,61 s**, comptées à partir de la **dernière annonce reçue**. Or la
panne survient à un instant quelconque de l'intervalle d'annonce d'1 s ;la coupure
mesurée depuis l'instant du `kill` vaut donc en moyenne 3,61 − 0,5 ≈ **3,11 s**. Les
3,25 s mesurées, identiques sur les trois essais, sont cohérentes avec ce modèle.
**H7 confirmée pour P6.**

**P5 — arrêt propre :H7 infirmée.**
P5 donne **exactement la même coupure que P6** (3,25 s sur les trois essais). C'est la
signature d'une absence d'annonce de priorité 0 :si lb1 en avait émis une, lb2 aurait
pris la VIP après le seul `skew_time` (0,61 s), et la coupure aurait été inférieure à 1 s.
Le mécanisme d'arrêt propre ne fonctionne donc pas dans cette configuration.
**La cause reste à trancher** — annonce non émise par Keepalived à la réception du
SIGTERM, ou émise mais perdue lors de la destruction du namespace réseau du conteneur.
**La capture W5, qui doit montrer la priorité 0, n'a pas été réalisée** :c'est elle qui
permettrait de conclure. En l'état, on constate le symptôme sans en avoir la preuve.

**P7 — retour du MASTER.**
- Préemption :la VIP revient sur lb1 (journal 19:15:06), **sans aucune erreur de sonde**
  sur 1 132 requêtes.
- `nopreempt` :la VIP reste sur lb2 (journal 19:18:14), également sans erreur.
- **La valeur « plus longue coupure 0,11 s » de ces deux essais n'est pas une coupure** :
  c'est l'intervalle normal entre deux sondes (0,1 s de sommeil + temps de réponse). Elle
  apparaît d'ailleurs **avant** l'injection de la panne (t = 1795975963,6 contre
  t_stop = 1795975986,2). Avec zéro échec, il n'y a pas d'indisponibilité.
- Conclusion :dans cette plateforme, le retour du MASTER ne coûte rien de mesurable,
  avec ou sans préemption. `nopreempt` reste recommandable pour éviter une seconde
  bascule inutile, mais son bénéfice n'est pas démontré ici.

**P8 — panne d'HAProxy seul.**
- **Le conteneur lb1 survit à la mort de son processus HAProxy** :c'est le rôle de
  l'`entrypoint.sh`, qui fait tourner HAProxy en arrière-plan et garde Keepalived comme
  processus de surveillance. Avec l'image HAProxy standard, `pkill haproxy` aurait tué
  le conteneur, transformant P8 en P6.
- La bascule a bien lieu :lb2 prend la VIP, 1 084 réponses 200 sur 1 130 après l'incident.
- **La coupure de 4,96 s dépasse les 2 à 3 s attendues.** Décomposition probable :2 s de
  détection par le `vrrp_script` (interval 1 × fall 2), puis la descente de priorité
  150 → 90, puis la préemption par lb2 (100) à l'annonce suivante (≤ 1 s), puis la mise
  à jour ARP côté client. Le total théorique avoisine 3 s ;l'écart d'environ 2 s reste
  à expliquer, là encore par la capture W5.
- Reproductibilité remarquable :4,96 / 4,96 / 4,94 s.

**Bilan disponibilité.** A2 :60,53 s de coupure sur la panne du répartiteur (49,17 %).
A3 :3,25 s au pire (97,27 %), et zéro sur le retour du MASTER. **La redondance divise
l'indisponibilité par environ 19** sur le scénario qui mettait A2 à terre.

---

## 9. Synthèse des hypothèses

| ID | Hypothèse | Mesure | Verdict |
|---|---|---|---|
| **H1** | C3 :A2 = 2,5 à 3 × A1 | 2,98 × (rr, config hétérogène) ;6,12 × (lc) ;6,92 × (A3) | **À reconfirmer** — chiffre nominal écrasé, §13.1 et §13.5 |
| **H2** | C3 :p95 A2 ≪ p95 A1 | 2,5 ms contre 84,5 ms (÷34) | **Confirmée** |
| **H3** | rr en C2 :33 % ± 2 par serveur | 33,333 % chacun (écart 0,001 %) | **Confirmée** (méthode indirecte, §13.4) |
| **H4** | wrr et lc :meilleur p95 que rr en C3 | lc 1,7 vs 2,5 ms ✓ ;wrr 2,5 = 2,5 ms ✗ (p99 −25 %) | **Partiellement confirmée** |
| **H5** | Erreurs sans redispatch, ~0 % avec | 0,71 s et 14 échecs dans les deux cas | **Non concluante** — résolution de la sonde insuffisante |
| **H6** | P4 :disponibilité nulle tant que lb1 est arrêté | coupure 60,53 s = durée d'arrêt ;49,17 % temporel | **Confirmée** |
| **H7** | P5 < 1 s ;P6 ≈ 3,6 s | P5 3,25 s ✗ ;P6 3,25 s ✓ (modèle 3,11 s) | **Infirmée pour P5, confirmée pour P6** |
| **H8** | P9 :lc pénalise moins le serveur ralenti | — | **Non testée** (P9 non exécuté) |
| **H9** | C2 :coût d'A3 < 5 % vs A2 | 0,002 % sur le débit, p95 identique | **Confirmée** |
| **H10** | C6 :p95 de `/` plus bas avec lc | 0,4 ms dans les deux cas | **Non concluante** — scénario pas assez stressant |

## 10. Supervision

Prometheus collecte toutes les 5 s sur `net_mgmt`, invisible du client. Six cibles
vérifiées `up`. Le dashboard Grafana « Projet 9 — LB & HA » expose :req/s 2xx par
serveur, état UP/DOWN des serveurs, débit frontend, CPU par conteneur (cAdvisor),
temps de réponse moyen par serveur (HAProxy).

**Aucune capture d'écran n'a été exportée** ;les courbes ne figurent donc pas au
rapport. Elles sont reproductibles en rejouant un C2 ou un C6 avec A3 démarrée.

## 11. Captures Wireshark

| ID | Objet | État |
|---|---|---|
| W1 | Requête HTTP nominale (A1) | réalisée, phase 1 |
| W2 | Health checks `/health` toutes les 2 s | **non réalisée** |
| W3 | Panne d'un serveur (P1) | **non réalisée** |
| W4 | Annonces VRRP, priorité 150 | **non réalisée** |
| W5 | Bascule :priorité 0 et ARP gratuit | **non réalisée — bloque la conclusion sur P5 et P8** |
| W6 | Flux iperf3 (A1) | réalisée, phase 1 |

Commandes prêtes à l'emploi :

```bash
# W2 — health checks vus depuis lb1
docker run -d --rm --name tcpdump-w2 --network container:lb1 -v $PWD/captures:/captures:z \
  nicolaka/netshoot tcpdump -i any -U -Z root -w /captures/A2_W2_rr_e1.pcap \
  'tcp port 80 and net 10.20.0.0/24'
sleep 12; docker stop tcpdump-w2

# W4 — annonces VRRP au repos
docker run -d --rm --name tcpdump-w4 --network container:lb2 -v $PWD/captures:/captures:z \
  nicolaka/netshoot tcpdump -i any -U -Z root -w /captures/A3_W4_lc_e1.pcap ip proto 112
sleep 12; docker stop tcpdump-w4

# W5 — bascule pendant P5 (le scénario qui doit montrer la priorité 0)
docker run -d --rm --name tcpdump-w5 --network container:lb2 -v $PWD/captures:/captures:z \
  nicolaka/netshoot tcpdump -i any -U -Z root -w /captures/A3_W5_lc_e1.pcap 'ip proto 112 or arp'
./scripts/run_panne.sh A3 lc P5 e4
docker stop tcpdump-w5
```

Filtres Wireshark :`http.request.uri == "/health"` (W2),
`arp || tcp.analysis.retransmission` (W3), `vrrp` (W4), `vrrp || arp` (W5).

## 12. Journal des anomalies

Extrait de `results/journal_mesures.log`, campagne du 29/11/2026.

| Heure | Anomalie | Traitement |
|---|---|---|
| 16:15 | `sch_netem` absent | signalé par `check`, non corrigé avant `a2-pannes` |
| 16:59 → 17:05 | `a2-pannes` s'interrompt sur le garde `sch_netem` ;**P9 non exécuté** | à rejouer |
| 17:05 → 17:58 | `a2-compare` réécrit les fichiers de `a2-loads` (même nom) | écrasement, §13.1 |
| 18:01 | `VIP injoignable` — pile A3 absente | `a3-smoke` lancé sans `a3-up` |
| 18:06, 18:17, 18:37 | échecs `a3-up` :services au niveau racine du YAML | fichier corrigé, §13.6 |
| 18:39 | pile A3 opérationnelle, VIP sur lb1, 6 cibles up | — |
| 18:54 → 19:26 | `VIP sur : aucun` répété | artefact de la sonde de contrôle, §13.7 |

## 13. Limites et travaux restants

### 13.1 Écrasement des fichiers de configuration nominale
`a2-loads rr` et `a2-compare` (rr, web3 = 0,25 CPU) écrivent tous deux
`results/A2_C{2,3,6}_rr_e{1,2,3}.txt`. **Les fichiers actuels sont ceux de la
comparaison.** C1, C4 et C5 ne sont pas touchés. Conséquence :le C3 rr de 100 067 req/s
n'est pas une mesure en configuration homogène.
*Correction* :suffixer les noms, puis rejouer C3 rr nominal (et C2/C6 pour la propreté).

### 13.2 Plafond de 1 000 000 résultats de hey — à nouveau dépassé
La durée de 8 s avait été calibrée pour ≈ 100 000 req/s. Or :

| Essai | Débit | Requêtes sur 8 s | Percentiles valides ? |
|---|---|---|---|
| A2 C3 rr | 100 067 | ≈ 800 000 | oui |
| A2 C3 src | 98 914 | ≈ 791 000 | oui |
| A2 C3 wrr | 135 216 | ≈ 1 082 000 | non (92 %) |
| A2 C3 lc | 205 435 | ≈ 1 643 000 | **non (61 %)** |
| A3 C3 lc | 232 076 | ≈ 1 857 000 | **non (54 %))** |

*Correction* :passer C3 à **4 s** (232 076 × 4 ≈ 928 000, sous le plafond) et rejouer
les essais concernés. Les **débits** restent valides ;seuls les **percentiles** sont
à refaire.

### 13.3 Deux instruments défaillants
- **Extraction des codes HTTP** :`summarize.py` n'extrait pas la distribution des codes,
  d'où les colonnes « Réponses 200 » et « Erreurs » à 0 dans les digests. **Ce n'est pas
  un taux d'erreur nul, c'est une valeur non extraite.** Les totaux marqués † dans ce
  document sont reconstitués (débit × durée) et doivent être vérifiés :
  ```bash
  for f in results/A2_C*.txt results/A3_C*.txt; do
    printf '%s\n' "$f"; grep -A4 'Status code distribution' "$f"
    grep -A6 'Error distribution' "$f"
  done
  ```
  Les chiffres de la sonde (disponibilités, coupures) ne dépendent pas de ce parseur
  et sont fiables.
- **Échantillonnage CPU** :la boucle `docker stats --no-stream` toutes les 5 s ne produit
  que 1 à 2 relevés sur un essai de 8 à 10 s, et chaque appel bloque environ 2 s.
  **Les CPU de C3 et C4 ne sont pas exploitables.** Ceux des scénarios de 60 s
  (C1, C2, C5, C6) portent sur une dizaine de relevés et sont utilisables.
  *Correction* :échantillonner en continu pendant l'essai.

### 13.4 Mesures de protocole non conformes au §7.7
- P1, P3, P4 (A2) :un seul essai au lieu de trois.
- P1 (A3) :non exécuté.
- H3 :mesurée hors charge et via les compteurs cumulés, au lieu d'une fenêtre dédiée sous C2.
- Temps de détection / réintégration HAProxy :journaux `DOWN`/`UP` non sauvegardés.
- R0 non rejoué en A2/A3 :pas de référence réseau pour interpréter C5.

### 13.5 Comparabilité A1 ↔ A2/A3 — réserve de fond
Le débit par serveur est incohérent entre les deux phases :A1 sert 33 554 req/s avec
**un** web à 0,5 CPU saturé ;A3 sert 232 076 req/s avec **trois** webs à 0,5 CPU saturés,
soit 77 359 req/s par serveur — **2,3 fois plus, à quota identique**. L'essai `source`
(tout sur web2 seul) donne le même ordre :98 914 req/s pour un serveur unique.
Deux explications possibles, non départagées :
1. **Durée différente** (25 s en A1, 8 s ici) :le throttling CFS s'accumule sur la durée,
   un essai court en subit moins.
2. **Réutilisation des connexions côté backend** :HAProxy mutualise ses connexions vers
   Nginx, qui traite moins d'ouvertures/fermetures par requête qu'en accès direct.

Tant que ce point n'est pas tranché, **le facteur 6,9 ne peut pas être attribué à la
seule répartition**. Le facteur 2,98 du C3 rr est cohérent avec H1, mais repose sur un
fichier écrasé (§13.1). *Correction* :rejouer **A1 C3 et A2 C3 nominal avec la même
durée**, sur le même hôte, et vérifier `nproc` (le rapport A1 mentionne 20 cœurs).

### 13.6 Incident de configuration corrigé
`docker-compose.a3.yml` avait ses services au niveau racine instead de sous `services:`.
Erreur :`additional properties 'lb1', 'lb2', ... not allowed`. Corrigé le 29/11 à 18:37.

### 13.7 Artefact de la sonde « VIP sur : aucun »
`vip_owner` interroge les conteneurs 3 s après un `docker compose up -d --build`, qui
les recrée ;Keepalived n'a pas encore installé la VIP. **La plateforme fonctionnait** :
chaque essai suivant montre une disponibilité de 95 à 100 %. La fonction est fiable
après un `docker stop`/`start` explicite (P7 :lb2 puis lb1 correctement détectés).
*Correction* :porter l'attente à 10 s et boucler jusqu'à détection.

### 13.8 Travaux restants, par priorité

1. Rejouer **C3 à 4 s** en A2 (rr nominal, wrr, lc, src) et A3 — lève §13.1 et §13.2.
2. Rejouer **A1 C3 à durée égale** — lève §13.5, conditionne H1.
3. Exécuter **P9** (`sudo modprobe sch_netem`) en rr et lc — H8, jamais testée.
4. Réaliser **W5**, puis W2, W3, W4 — conditionne la conclusion sur P5 et P8.
5. Compléter les **pannes ×3** (P1/P3/P4 en A2, P1 en A3) et sauvegarder les journaux HAProxy.
6. Corriger les deux instruments (§13.3) et re-extraire les taux d'erreur — conditionne H5.
7. Mesurer **H3 sous C2** et exporter les **captures Grafana**.
