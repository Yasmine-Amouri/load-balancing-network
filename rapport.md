# Projet 9 — Équilibrage de charge et haute disponibilité des services réseau

En charge forte C3, A2 atteint 1,93 fois le débit applicatif d'A1 et
réduit le p95 de 66,5 % dans les conditions de ce banc. En A3, la
correction du signal d'arrêt ramène l'interruption médiane de P5
à 0,768 s. Un arrêt brutal donne 3,497 s et l'arrêt du seul processus
HAProxy 4,869 s.

## Architectures

| Montage | Chemin des requêtes | Configuration nominale |
|---|---|---|
| A1 | `client → 10.10.0.21 → web1` | Un Nginx, limité à 0,5 CPU et 256 Mio |
| A2 | `client → 10.10.0.11 → lb1 → web1…web3` | HAProxy en round robin et trois Nginx à 0,5 CPU |
| A3 | `client → 10.10.0.100 → lb1 ou lb2 → web1…web3` | Keepalived et HAProxy `leastconn`, trois Nginx à 0,5 CPU |

Les répartiteurs joignent les serveurs sur `10.20.0.0/24`. Les statistiques et
les collecteurs utilisent `10.30.0.0/24`. Sur A3, Keepalived échange des
annonces VRRP unicast en front toutes les secondes. `lb1` part avec une
priorité de 150, `lb2` avec 100. Deux échecs du suivi HAProxy abaissent la
priorité de `lb1` à 90. A3 tolère l'arrêt d'un conteneur répartiteur. Les
conteneurs partagent le même hôte Docker, qui reste un point de défaillance
commun. Les commandes de démarrage, de démo et de reproduction figurent dans
le [README](README.md).

## Protocole

Les profils suivent la conception (§7.2–7.8). C2 envoie jusqu'à 10 000
requêtes par seconde avec 50 workers plafonnés à 200 req/s chacun. C3 lance
200 workers sans plafonnement pendant 60 s. C4 applique 10, 50, 100, 200 puis
400 workers pendant 30 s par palier. Le seuil retenu en C4 est le premier
palier dont le p95 dépasse 1 s ou le taux d'échec dépasse 1 %. Les essais
de panne utilisent C2 durant 120 s avec une action à 30 s et, lorsque le
scénario le prévoit, une restauration à 90 s. La campagne prévoit trois
essais, un préchauffage de 10 s, des pauses d'au moins 30 s et un retour
à l'état nominal entre essais. Les résultats de groupe utilisent la médiane
et le minimum–maximum.

Le générateur `rxload` compte l'ensemble des réponses HTTP et des erreurs
de transport, en agrégeant les latences HTTP par microseconde. Le débit
applicatif divise les réponses 2xx par le temps effectif du générateur. Le
taux d'erreur inclut les réponses hors 2xx et les erreurs de transport.
Les percentiles portent sur les réponses HTTP entièrement reçues. Les
fichiers de configuration par essai donnent les durées, algorithmes, poids,
limites CPU, paramètres de retry et, pour A3, le propriétaire initial de
la VIP. Les sorties historiques utilisent `hey` et sont analysées
indépendamment. Le plafond de conservation des détails peut laisser
des comptes HTTP exploitables et rendre indisponibles les taux, les débits 2xx et
les percentiles pour l'ensemble de l'essai.

La sonde enregistre le début de chaque requête. Elle attend la réponse ou
son timeout de 0,5 s, puis 0,1 s avant l'envoi suivant. La résolution dépend
donc de la réponse. La disponibilité est calculée sur les requêtes de la
sonde. Une coupure correspond à une série d'échecs entre deux réponses 200.
Les délais entre l'appel Docker et l'état `DOWN` ou `UP` viennent des logs
HAProxy, avec les horodatages de début et de fin de commande conservés dans
des fichiers distincts.

La campagne a été exécutée sur Fedora, noyau `7.2.5-200.fc44.x86_64`,
avec 16 CPU logiques, Docker 29.8.2 et Compose 2.40.3. Les journaux d'accès
HTTP par requête sont désactivés sur les nouvelles mesures afin de limiter
les écritures sur l'hôte. Les événements HAProxy et Keepalived restent
journalisés. Les mesures d'archive restent liées à leurs profils historiques,
notamment C3 court, C4 incomplet et un seul essai P0. Les valeurs d'archive
ne sont pas combinées aux nouvelles séries statistiques. [Archive brute](results/) ·
[Première étude A1](projetRX0.pdf) · [Journal nominal](results/final-nominal/journal_mesures.log)

Les séries A3 C2 et C3 ainsi que P1 précèdent le changement du signal
d'arrêt de lb1. P5 à P8 ont été rejoués avec le signal corrigé. Les premières
sorties rxload pour A3 conservent les percentiles. La moyenne côté client
est enregistrée dans les séries suivantes et Grafana affiche les moyennes
par serveur fournies par HAProxy.

L'hôte a été mis en veille avant la fenêtre mesurée du deuxième C3 A1.
Le journal de préparation conserve l'horodatage antérieur à la veille.
La sortie du générateur date le début de la mesure après la reprise
(09:58:11 UTC) et enregistre 60,065 s de charge continue.
Les autres fenêtres C3 A1 durent aussi 60 s.
[Reprise de l'hôte](results/final-nominal/hote-veille.log) ·
[Sortie de C3 A1 e2](results/final-nominal/A1_C3_na_e2.txt)

La troisième série C4 A1 a été interrompue avant la fin du palier
à 200 clients. Après redémarrage de l'hôte, elle a été rejouée en entier.
[Essai partiel](results/diagnostic-redemarrage/)

## Charges et répartition

Chaque cellule indique la médiane (minimum–maximum). Les lignes d'archive décrivent uniquement le profil indiqué.

| Configuration et scénario | Essais | Débit 2xx (req/s) | p95 (ms) | p99 (ms) | Échecs (%) | Source |
|---|---:|---:|---:|---:|---:|---|
| A1 C0, contrôle | 3/3 | 17,857.14 (14,705.88–27,027.03) | 0.100 (0.100–0.100) | 0.600 (0.600–0.600) | 0.000 (0.000–0.000) | [Archive réanalysée](results/reanalyse/A1.md) |
| A1 C1, faible | 3/3 | 1,999.93 (1,999.90–1,999.94) | 0.400 (0.400–0.400) | 0.500 (0.500–0.500) | 0.000 (0.000–0.000) | [Archive réanalysée](results/reanalyse/A1.md) |
| A1 C2, nominal (hey) | 3/3 | 9,999.43 (9,999.38–9,999.58) | 0.500 (0.500–0.500) | 0.700 (0.700–0.700) | 0.000 (0.000–0.000) | [Archive réanalysée](results/reanalyse/A1.md) |
| A1 C3, 60 s | 3/3 | 13,533.46 (13,377.51–14,794.46) | 85.304 (84.899–85.487) | 95.150 (94.063–95.761) | 0.000 (0.000–0.000) | [CSV et sorties](results/final-nominal) |
| A1 C5, `/big.bin` | 3/3 | 519.87 (506.18–524.84) | 97.800 (96.600–99.600) | 103.400 (101.000–177.500) | 0.000 (0.000–0.000) | [Archive réanalysée](results/reanalyse/A1.md) |
| A1 C6, court (hey) | 3/3 | 8,999.57 (8,999.51–8,999.67) | 0.500 (0.400–0.500) | 0.600 (0.600–0.600) | 0.000 (0.000–0.000) | [Archive réanalysée](results/reanalyse/A1.md) |
| A2 C0, contrôle | 3/3 | 18,867.92 (17,543.86–18,867.92) | 0.100 (0.100–0.200) | 0.500 (0.500–0.600) | 0.000 (0.000–0.000) | [Archive réanalysée](results/reanalyse/A2.md) |
| A2 C1, faible | 3/3 | 1,999.91 (1,999.89–1,999.93) | 0.400 (0.400–0.500) | 0.600 (0.500–0.600) | 0.000 (0.000–0.000) | [Archive réanalysée](results/reanalyse/A2.md) |
| A2 C2, round robin à 0,5 CPU | 3/3 | 9,990.70 (9,969.19–9,991.00) | 3.055 (2.931–3.448) | 4.844 (4.734–5.715) | 0.000 (0.000–0.000) | [CSV et sorties](results/final-nominal) |
| A2 C3, round robin à 0,5 CPU | 3/3 | 26,183.23 (25,606.47–28,240.50) | 28.580 (27.771–28.723) | 36.597 (35.532–36.731) | 0.000 (0.000–0.000) | [CSV et sorties](results/final-nominal) |
| A2 C5, `/big.bin` | 3/3 | 2,224.73 (1,873.92–2,250.61) | 14.400 (14.000–21.700) | 17.400 (17.100–30.300) | 0.000 (0.000–0.000) | [Archive réanalysée](results/reanalyse/A2.md) |
| A2 C6, court à 0,5 CPU | 3/3 | 8,990.93 (8,971.32–8,996.21) | 2.618 (2.429–2.984) | 3.935 (3.817–4.828) | 0.000 (0.000–0.000) | [CSV et sorties](results/final-nominal) |
| A2 C2, `leastconn` à 0,5 CPU (H9) | 3/3 | 9,991.53 (9,988.78–9,993.26) | 2.623 (2.564–2.681) | 4.237 (4.167–4.247) | 0.000 (0.000–0.000) | [CSV et sorties](results/final-h9) |
| A3 C0 (hey) | 3/3 | 17,543.86 (16,666.67–18,518.52) | 0.100 (0.100–0.100) | 0.600 (0.600–0.900) | 0.000 (0.000–0.000) | [Archive réanalysée](results/reanalyse/A3.md) |
| A3 C2, `leastconn` | 3/3 | 9,991.52 (9,969.91–9,995.29) | 2.457 (2.403–3.531) | 3.839 (3.786–5.753) | 0.000 (0.000–0.000) | [CSV et sorties](results/final-nominal) |
| A3 C3, `leastconn`, 60 s | 3/3 | 31,060.10 (30,822.78–32,052.83) | 47.496 (45.829–49.678) | 72.537 (72.259–73.531) | 0.000 (0.000–0.000) | [CSV et sorties](results/final-nominal) |
| A3 C6, court (hey) | 3/3 | 8,999.67 (8,999.67–8,999.78) | 0.400 (0.400–0.400) | 0.900 (0.900–1.000) | 0.000 (0.000–0.000) | [Archive réanalysée](results/reanalyse/A3.md) |

### A2 avec web3 limité à 0,25 CPU

| Configuration et scénario | Essais | Débit 2xx (req/s) | p95 (ms) | p99 (ms) | Échecs (%) | Source |
|---|---:|---:|---:|---:|---:|---|
| C3 `rr` | 3/3 | 15,295.21 (15,180.12–16,216.04) | 74.421 (74.390–74.982) | 85.484 (84.685–85.809) | 0.000 (0.000–0.000) | [CSV et sorties](results/final-comparison) |
| C3 `wrr` | 3/3 | 22,310.64 (22,306.38–22,391.25) | 33.145 (33.023–33.162) | 58.922 (58.762–59.567) | 0.000 (0.000–0.000) | [CSV et sorties](results/final-comparison) |
| C3 `lc` | 3/3 | 26,258.90 (26,177.04–28,251.45) | 73.795 (73.538–73.930) | 89.291 (89.274–89.415) | 0.000 (0.000–0.000) | [CSV et sorties](results/final-comparison) |
| C3 `src` | 3/3 | 13,720.97 (13,597.31–13,749.60) | 79.518 (79.262–79.771) | 85.786 (85.725–86.113) | 0.000 (0.000–0.000) | [CSV et sorties](results/final-comparison) |

### Paliers C4

| Architecture | e1 | e2 | e3 |
|---|---|---|---|
| A1 | [non observé](results/final-nominal/A1_C4_na_e1) | [non observé](results/final-nominal/A1_C4_na_e2) | [non observé](results/final-nominal/A1_C4_na_e3) |
| A2 | [non observé](results/final-nominal/A2_C4_rr_e1) | [non observé](results/final-nominal/A2_C4_rr_e2) | [non observé](results/final-nominal/A2_C4_rr_e3) |

### Débit de transfert et trafic mixte

| Mesure | A1 | A2 | A3 |
|---|---:|---:|---:|
| C5, transfert sur /big.bin (Mb/s) | 43,610.2 (42,461.4–44,026.8) | 186,624.3 (157,196.1–188,794.6) | Hors matrice |
| C6, p95 sur /slow (ms) | 2,002.200 (2,002.200–2,002.400) | 2,002.779 (2,002.738–2,002.985) | 2,001.400 (2,001.400–2,001.800) |

En C3 e2, chaque Nginx utilise en médiane 48,7 à 49,9 % d'un cœur
dans les trois architectures, près de sa limite de 0,5 CPU. En A2,
`lb1` utilise 3,06 cœurs en médiane pendant le même essai. Le
générateur monte au maximum à 5,17 cœurs en A3 e2 sur les 16 CPU
logiques de l'hôte. Le débit du montage comprend le coût de tous les
composants qui partagent le processeur.
[CPU A1](results/final-nominal/A1_C3_na_e2_stats.txt) ·
[CPU A2](results/final-nominal/A2_C3_rr_e2_stats.txt) ·
[CPU A3](results/final-nominal/A3_C3_lc_e2_stats.txt)

A3 conserve `leastconn`. Avec un backend bridé, cet algorithme offre
le débit 2xx médian le plus élevé en C3. Le round robin pondéré donne
le p95 et le p99 les plus bas de cette série. Sous la dégradation P9,
`leastconn` réduit la part de requêtes envoyées au backend lent alors
que les contrôles de santé continuent à le classer UP.
[Comparaison C3](results/final-digests/A2-comparaison-C3.md) ·
[Mesures de P9](results/final-digests/A2-pannes.md)

Le rejeu de R0 en A1 donne un débit TCP émis médian de
16 510,4 (15 920,9–16 878,6) Mb/s sur 3/3 essais de 30 s. Les 10 premières
secondes de chaque session sont omises par iperf3.
[Sorties R0](results/final-digests/A1-charges.md)

Pour le réseau brut R0, la première campagne A1 mesure 42 100 Mb/s
(41 900–42 300, trois essais). W6 est une capture courte de 20 Mio qui
illustre la session TCP et l'évolution de la fenêtre. [Rapport A1, R0](projetRX0.pdf) ·
[W6](captures/A1_W6_na_e1.pcap)

Les archives C2 et C6 d'A2 avec `web3` à 0,25 CPU restent exploitables
pour comparer les quatre politiques avec le même générateur historique.
En C6, le p95 des requêtes courtes est de 0,4 ms en round robin et en
`leastconn`, à la résolution de l'outil. Le hachage `source` a dirigé les
300 requêtes de contrôle vers `web2`, puisque le générateur présente une
seule adresse IP. [Distribution source](results/A2_dist_src.txt) ·
[Réanalyse A2](results/reanalyse/A2.md)

## Pannes

Disponibilité par requêtes et interruption la plus longue autour de l'événement. Les latences et les erreurs de la charge de fond figurent dans les digests.

| Scénario | Essais | Disponibilité sonde (%) | Plus longue interruption (s) | Échecs de charge (%) |
|---|---:|---:|---:|---:|
| [A1 P0 — serveur unique](results/final-digests/A1-pannes.md) | 3/3 | 82,601 (82,517–82,723) | 60,503 (60,432–60,504) | 0,854 (0,563–0,912) |
| [A2 P1/P2 — 3 retries + redispatch](results/final-failures/retries-3) | 3/3 | 98.495 (98.494–98.982) | 0.757 (0.750–0.762) | 0.000 (0.000–0.001) |
| [A2 P1/P2 — sans retry ni redispatch](results/final-failures/retries-0) | 3/3 | 98.383 (98.355–98.494) | 0.758 (0.756–0.760) | 0.063 (0.058–0.073) |
| [A2 P3 — deux backends arrêtés](results/final-failures) | 3/3 | 98.079 (98.050–98.169) | 1.384 (1.367–1.390) | 0.022 (0.020–0.027) |
| [A2 P4 — répartiteur unique arrêté](results/final-failures) | 3/3 | 85.927 (85.500–86.076) | 50.873 (50.742–51.141) | 1.297 (0.925–1.658) |
| [A2 P9 — 200 ms sur web1, `rr`](results/final-failures) | 3/3 | 100.000 (99.855–100.000) | 0.000 (0.000–0.753) | 0.000 (0.000–0.000) |
| [A2 P9 — 200 ms sur web1, `leastconn`](results/final-failures) | 3/3 | 100.000 (100.000–100.000) | 0.000 (0.000–0.000) | 0.000 (0.000–0.000) |
| [A3 P1/P2 — backend arrêté puis réintégré](results/final-failures) | 3/3 | 100.000 (100.000–100.000) | 0.000 (0.000–0.000) | 0.000 (0.000–0.001) |
| [A3 P5 — arrêt propre](results/final-failures) | 3/3 | 99.887 (99.884–99.887) | 0.768 (0.760–0.769) | 0.000 (0.000–0.000) |
| [A3 P6 — arrêt brutal](results/final-failures) | 3/3 | 99.206 (99.090–99.222) | 3.497 (3.069–3.658) | 0.311 (0.283–0.324) |
| [A3 P7 — avec préemption](results/final-failures/p7-nopreempt-0) | 3/3 | 100.000 (100.000–100.000) | 0.000 (0.000–0.000) | 0.000 (0.000–0.000) |
| [A3 P7 — avec `nopreempt`](results/final-failures/p7-nopreempt-1) | 3/3 | 100.000 (100.000–100.000) | 0.000 (0.000–0.000) | 0.000 (0.000–0.000) |
| [A3 P8 — processus HAProxy arrêté](results/final-failures) | 3/3 | 95.773 (95.768–95.909) | 4.869 (4.767–5.237) | 3.954 (3.935–4.203) |

P1/P2 A2, 3 retries, détection après l'appel d'arrêt 11.417 (8.242–11.495) s, réintégration après l'appel de démarrage 3.508 (3.427–4.473) s, p95 HTTP 2.354 (2.341–2.395) ms, maximum HTTP 5,003.303 (5,003.295–5,003.470) ms. [Sondes et logs](results/final-failures/retries-3)

P1/P2 A2, 0 retry, détection après l'appel d'arrêt 11.710 (11.169–11.983) s, réintégration après l'appel de démarrage 3.999 (3.182–4.482) s, p95 HTTP 2.441 (2.377–2.791) ms, maximum HTTP 15,006.083 (15,005.928–15,007.447) ms. [Sondes et logs](results/final-failures/retries-0)

En P7, la VIP était sur lb2 au lancement des six essais. Elle revient sur lb1 dans 3/3 essais avec préemption et reste sur lb2 dans 3/3 essais avec `nopreempt`. La sonde compte 0 échec sur les six essais. [Préemption](results/final-failures/p7-nopreempt-0) · [nopreempt](results/final-failures/p7-nopreempt-1)

En P0, la sonde donne 0/287 réponses 200 entre la fin
de l'arrêt de Nginx et l'appel de démarrage. Les trois sondes retrouvent
le serveur après redémarrage.
[Preuves P0](results/final-digests/A1-pannes.md)

Le premier P5 instrumenté reproduit la panne lente. Le conteneur hérite de
`SIGUSR1` et `docker stop` prend 10,75 s. Le récepteur voit la dernière
annonce de priorité 150, suivie 3,610 s plus tard de sa propre annonce de
priorité 100 et d'un ARP gratuit, sans annonce de priorité zéro. La sonde
observe 3,667 s de coupure et 860 succès sur 868 requêtes. Le réglage
`STOPSIGNAL SIGTERM` transmet l'arrêt à Keepalived et attend sa fin avant
d'arrêter HAProxy. [Capture P5 initiale](captures/final/A3_W5_P5_sigusr1.pcap) ·
[Sorties P5 initiales](results/diagnostic-sigusr1/)

P2 est observé à la remise en service de P1. Sur A3, les trois essais
préservent le service de la VIP à la résolution de la sonde. Les événements
HAProxy situent le passage à DOWN environ 10,5 à 11,4 s après l'appel
`docker stop`, et le retour à UP environ 4,4 à 4,8 s après l'appel
`docker start`. Le traitement de connexions pendant l'arrêt de Nginx et
les timeouts de contrôle peuvent contribuer à ces délais. [Logs et sondes P1/P2](results/final-failures/)

## Hypothèses H1–H10

| ID | Prédiction | Résultat |
|---|---|---|
| H1 | A2 délivre 2,5 à 3× le débit A1 en C3. | Infirmée, débit A2/A1 de **1.93×**. |
| H2 | A2 réduit le p95 de C3. | p95 inférieur, **85.304 ms** en A1 et **28.580 ms** en A2, écart de -66.5 %. |
| H3 | Chaque serveur reçoit 33 % ± 2 points en C2 round robin. | Confirmée, web1 33.333 (33.333–33.333) %, web2 33.333 (33.333–33.333) %, web3 33.333 (33.333–33.333) %. [Compteurs C2](results/final-nominal) |
| H4 | `wrr` et `leastconn` améliorent le p95 lorsque web3 est bridé. | Confirmée, p95 `rr` 74.421, `wrr` 33.145, `lc` 73.795 ms. [Comparaison](results/final-comparison) |
| H5 | Les retries et le redispatch réduisent les erreurs de P1. | Confirmée pour les erreurs, 0.063 % sans retry, 0.000 % avec retry et redispatch. Les délais et p95 figurent dans les résultats P1/P2. |
| H6 | L'arrêt de l'unique répartiteur A2 coupe le service. | Confirmée, **0/236** réponses 200 entre la fin de l’arrêt et l’appel de démarrage. La coupure mesurée dure 50.873 (50.742–51.141) s. La commande d’arrêt prend 10.637 (10.593–10.692) s. |
| H7 | P5 < 1 s et P6 autour du délai VRRP de 3,6 s. | P5 après correction 0.768 (0.760–0.769) s, P6 3.497 (3.069–3.658) s. Le délai VRRP de P6 se compte depuis la dernière annonce reçue. |
| H8 | En P9 `leastconn` écarte le backend lent et réduit le p95. | Confirmée, part de web1 `rr` 33.33 (33.33–33.33) %, `lc` 0.92 (0.92–0.92) %. p95 global `rr` 3.237 (3.209–3.276) ms, `lc` 2.288 (2.250–2.289) ms. Le p99 médian passe de 200.925 à 4.164 ms. Les 72 relevés indiquent web1 UP. |
| H9 | Entre A2 et A3, l'écart de débit et p95 reste sous 5 %. | Infirmée, A3 contre A2 à configuration appariée, **-0.0002 %** en débit 2xx et **-6.33 %** en p95. |
| H10 | En C6 `leastconn` réduit le p95 des requêtes courtes. | Non concluante avec le trafic prescrit. p95 de 0,4 ms pour les deux algorithmes. [C6 archive](results/reanalyse/A2.md) |

## Captures et supervision

| Trace | Point d'écoute | Observation |
|---|---|---|
| [W1](captures/A1_W1_na_e1.pcap) | `client`, en A1 | Échange HTTP nominal et réponse 200 avec `X-Server` |
| [W2](captures/final/A3_W2_health.pcap) | `lb1`, en A3 | `GET /health` environ toutes les 2 s vers chaque serveur, avec retour 200 |
| [W3](captures/final/A2_W3_P1_e1.pcap) | `lb1`, en A2 | ARP et SYN vers `web2` pendant P1 |
| [W4](captures/final/A3_W4_VRRP.pcap) | `lb2`, en A3 | Annonces `10.10.0.11 → 10.10.0.12`, priorité 150 et espacement de 1 s |
| [W5 initiale](captures/final/A3_W5_P5_sigusr1.pcap) | `lb2`, en A3 | Silence des annonces de `lb1`, prise de contrôle de `lb2` et ARP gratuit |
| [W6](captures/A1_W6_na_e1.pcap) | `web1`, en A1 | Connexion de contrôle et flux de données TCP d'iperf3 sur le port 5201 |

A3 a présenté six cibles Prometheus `UP`. Depuis le client, les tests
d'isolation des backends et des ports d'administration des deux
répartiteurs échouent comme prévu, tandis que l'hôte peut ouvrir les deux
pages de statistiques. Grafana affiche les réponses 2xx par serveur,
l'état des backends, le débit entrant, le CPU, les temps de réponse HAProxy
et la proportion de réponses HTTP hors 2xx. Le taux HTTP renseigne sur les
réponses observées par HAProxy. Les erreurs de transport sont mesurées
depuis le client. La collecte Prometheus a une résolution de 5 s. La sonde
et les pcaps servent à dater les bascules plus courtes. [Journal A3](results/final-failures/journal_mesures.log)

### Chronologie VRRP dans les captures W5

Les trois captures sont prises sur `lb2`. Les temps sont relatifs à
l'appel de la commande de panne en e1.

| Scénario | Dernière annonce de priorité 150 | Événement VRRP | Première annonce de lb2 | Premier ARP gratuit |
|---|---:|---|---:|---:|
| [P5](captures/final/A3_W5_P5_e1.pcap) | −0,301 s | Priorité zéro reçue à +0,115 s | +0,725 s | +0,725 s |
| [P6](captures/final/A3_W5_P6_e1.pcap) | −0,592 s | Fin des annonces de lb1 | +3,018 s | +3,019 s |
| [P8](captures/final/A3_W5_P8_e1.pcap) | +1,655 s | Annonces suivantes de priorité 90 | +5,265 s | +5,266 s |

P5 utilise le délai de décalage VRRP `(256 − 100) / 256`, soit 0,609 s
après l'annonce de priorité zéro. P6 expire 3,610 s après la dernière
annonce reçue, avec trois intervalles d'une seconde et le décalage.
Dans P8, les annonces de priorité 90 ne réarment pas le délai de `lb2`.
Il prend la VIP 3,610 s après la dernière annonce à 150, elle-même
émise 1,655 s après la commande. Cette chronologie explique pourquoi
le temps total dépasse la prévision initiale de 2 à 3 s. En e3, la
sonde observe également 0,271 s d'interruption après le retour de lb1.
[CSV de P8 e3](results/final-failures/A3_P8_lc_e3_sonde.csv)

W3, pendant P1 A2 avec retries, montre des SYN vers `10.20.0.22:80`
réémis avec le même port source et le même numéro de séquence. HAProxy
marque `web2` DOWN 11,495 s après l'appel d'arrêt. La capture contient
encore des SYN et des requêtes ARP sans réponse après cet événement,
pendant l'expiration des connexions en cours et les contrôles de santé.
[W3](captures/final/A2_W3_P1_e1.pcap) ·
[Journal HAProxy P1](results/final-failures/retries-3/A2_P1_rr_e1_lb1.log)

Les courbes du même exercice P5 documentent l'avant et l'après de l'arrêt,
avec le passage de l'activité frontend de lb1 à lb2. La part non-2xx
reste à zéro quand le répartiteur joignable renvoie uniquement des
succès. Un intervalle dépourvu de réponses HTTP apparaît sans valeur.
[Charge nominale C2 avant P5](captures/final/monitoring/A3_C2_nominal.png) ·
[Bascule P5](captures/final/monitoring/A3_P5_bascule.png) ·
[Prise en charge de Docker 29 dans cAdvisor](https://github.com/google/cadvisor/pull/3709)

## Vérification de la démo

Le démarrage, les en-têtes HTTP et l'arrêt de chaque montage ont été
vérifiés dans une copie locale fraîche contenant le code final. Les
réponses A2 alternent entre web1, web2 et web3. L'adresse virtuelle
A3 répond d'abord avec `X-LB: lb1`, puis avec `X-LB: lb2` après
arrêt de lb1. Le contrôle de restauration P9 interrompt volontairement
un essai par SIGTERM et confirme le retrait de la règle netem.
[Journal de vérification](results/verification-demo.txt) ·
[Digests des mesures](results/final-digests/)
