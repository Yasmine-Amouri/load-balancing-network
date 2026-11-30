# Digest A2 — final-comparison

Les statistiques de groupe utilisent les essais complets. Les comptes marqués « plafonné » décrivent les résultats conservés. — indique une mesure indisponible.

## Charges

### C3 lc

| Indicateur | e1 | e2 | e3 | Médiane | Min–max |
|---|---|---|---|---|---|
| Durée réelle (s) | 60.09 | 60.10 | 60.08 | 60.09 | 60.08–60.10 |
| Débit 2xx (req/s) | 26,177.04 | 26,258.90 | 28,251.45 | 26,258.90 | 26,177.04–28,251.45 |
| Taux d’erreur (%) | 0.000 | 0.000 | 0.000 | 0.000 | 0.000–0.000 |
| Moyenne HTTP (ms) | 7.630 | 7.607 | 7.070 | 7.607 | 7.070–7.630 |
| p50 HTTP (ms) | 1.671 | 1.678 | 1.465 | 1.671 | 1.465–1.678 |
| p95 HTTP (ms) | 73.795 | 73.538 | 73.930 | 73.795 | 73.538–73.930 |
| p99 HTTP (ms) | 89.274 | 89.291 | 89.415 | 89.291 | 89.274–89.415 |
| Maximum HTTP (ms) | 190.686 | 194.270 | 189.651 | 190.686 | 189.651–194.270 |
| Réponses 200 | 1,573,017 | 1,578,143 | 1,697,485 | 1,578,143 | 1,573,017–1,697,485 |
| Réponses 2xx | 1,573,017 | 1,578,143 | 1,697,485 | 1,578,143 | 1,573,017–1,697,485 |
| Réponses 503 | 0 | 0 | 0 | 0 | 0–0 |
| HTTP non-2xx | 0 | 0 | 0 | 0 | 0–0 |
| Erreurs de transport | 0 | 0 | 0 | 0 | 0–0 |
| Échecs totaux | 0 | 0 | 0 | 0 | 0–0 |
| État | complet | complet | complet | — | — |

- [A2_C3_lc_e1.txt](../final-comparison/A2_C3_lc_e1.txt) · [Configuration](../final-comparison/A2_C3_lc_e1_meta.txt) · [CPU brut](../final-comparison/A2_C3_lc_e1_stats.txt)
  - client méd. 392.1 %, max. 456.6 %, lb1 méd. 306.1 %, max. 314.6 %, web1 méd. 49.8 %, max. 53.2 %, web2 méd. 49.3 %, max. 52.5 %, web3 méd. 24.4 %, max. 26.9 %
- [A2_C3_lc_e2.txt](../final-comparison/A2_C3_lc_e2.txt) · [Configuration](../final-comparison/A2_C3_lc_e2_meta.txt) · [CPU brut](../final-comparison/A2_C3_lc_e2_stats.txt)
  - client méd. 393.0 %, max. 448.5 %, lb1 méd. 308.1 %, max. 319.5 %, web1 méd. 50.0 %, max. 53.3 %, web2 méd. 49.0 %, max. 52.6 %, web3 méd. 24.4 %, max. 26.9 %
- [A2_C3_lc_e3.txt](../final-comparison/A2_C3_lc_e3.txt) · [Configuration](../final-comparison/A2_C3_lc_e3_meta.txt) · [CPU brut](../final-comparison/A2_C3_lc_e3_stats.txt)
  - client méd. 401.7 %, max. 452.2 %, lb1 méd. 310.3 %, max. 316.3 %, web1 méd. 49.5 %, max. 53.0 %, web2 méd. 49.6 %, max. 52.3 %, web3 méd. 24.6 %, max. 26.7 %
- A2_C3_lc_e1, lb1 : web1 640,931 (40.75 %), web2 626,136 (39.80 %), web3 305,950 (19.45 %). [Avant](../final-comparison/A2_C3_lc_e1_before_lb1.csv) · [Après](../final-comparison/A2_C3_lc_e1_after_lb1.csv)
- A2_C3_lc_e2, lb1 : web1 642,223 (40.69 %), web2 628,731 (39.84 %), web3 307,189 (19.47 %). [Avant](../final-comparison/A2_C3_lc_e2_before_lb1.csv) · [Après](../final-comparison/A2_C3_lc_e2_after_lb1.csv)
- A2_C3_lc_e3, lb1 : web1 702,460 (41.38 %), web2 669,578 (39.45 %), web3 325,447 (19.17 %). [Avant](../final-comparison/A2_C3_lc_e3_before_lb1.csv) · [Après](../final-comparison/A2_C3_lc_e3_after_lb1.csv)

### C3 rr

| Indicateur | e1 | e2 | e3 | Médiane | Min–max |
|---|---|---|---|---|---|
| Durée réelle (s) | 60.15 | 60.12 | 60.17 | 60.15 | 60.12–60.17 |
| Débit 2xx (req/s) | 15,295.21 | 16,216.04 | 15,180.12 | 15,295.21 | 15,180.12–16,216.04 |
| Taux d’erreur (%) | 0.000 | 0.000 | 0.000 | 0.000 | 0.000–0.000 |
| Moyenne HTTP (ms) | 13.048 | 12.316 | 13.147 | 13.048 | 12.316–13.147 |
| p50 HTTP (ms) | 3.718 | 3.368 | 3.700 | 3.700 | 3.368–3.718 |
| p95 HTTP (ms) | 74.390 | 74.421 | 74.982 | 74.421 | 74.390–74.982 |
| p99 HTTP (ms) | 85.484 | 84.685 | 85.809 | 85.484 | 84.685–85.809 |
| Maximum HTTP (ms) | 187.900 | 195.550 | 198.991 | 195.550 | 187.900–198.991 |
| Réponses 200 | 920,020 | 974,979 | 913,378 | 920,020 | 913,378–974,979 |
| Réponses 2xx | 920,020 | 974,979 | 913,378 | 920,020 | 913,378–974,979 |
| Réponses 503 | 0 | 0 | 0 | 0 | 0–0 |
| HTTP non-2xx | 0 | 0 | 0 | 0 | 0–0 |
| Erreurs de transport | 0 | 0 | 0 | 0 | 0–0 |
| Échecs totaux | 0 | 0 | 0 | 0 | 0–0 |
| État | complet | complet | complet | — | — |

- [A2_C3_rr_e1.txt](../final-comparison/A2_C3_rr_e1.txt) · [Configuration](../final-comparison/A2_C3_rr_e1_meta.txt) · [CPU brut](../final-comparison/A2_C3_rr_e1_stats.txt)
  - client méd. 221.2 %, max. 274.2 %, lb1 méd. 175.0 %, max. 189.8 %, web1 méd. 27.6 %, max. 31.1 %, web2 méd. 27.8 %, max. 30.8 %, web3 méd. 24.5 %, max. 25.9 %
- [A2_C3_rr_e2.txt](../final-comparison/A2_C3_rr_e2.txt) · [Configuration](../final-comparison/A2_C3_rr_e2_meta.txt) · [CPU brut](../final-comparison/A2_C3_rr_e2_stats.txt)
  - client méd. 225.0 %, max. 268.9 %, lb1 méd. 176.3 %, max. 185.4 %, web1 méd. 26.7 %, max. 30.4 %, web2 méd. 26.6 %, max. 29.7 %, web3 méd. 24.6 %, max. 26.1 %
- [A2_C3_rr_e3.txt](../final-comparison/A2_C3_rr_e3.txt) · [Configuration](../final-comparison/A2_C3_rr_e3_meta.txt) · [CPU brut](../final-comparison/A2_C3_rr_e3_stats.txt)
  - client méd. 221.3 %, max. 265.2 %, lb1 méd. 175.0 %, max. 181.8 %, web1 méd. 27.0 %, max. 28.9 %, web2 méd. 27.1 %, max. 28.6 %, web3 méd. 24.5 %, max. 26.2 %
- A2_C3_rr_e1, lb1 : web1 306,673 (33.33 %), web2 306,673 (33.33 %), web3 306,674 (33.33 %). [Avant](../final-comparison/A2_C3_rr_e1_before_lb1.csv) · [Après](../final-comparison/A2_C3_rr_e1_after_lb1.csv)
- A2_C3_rr_e2, lb1 : web1 324,993 (33.33 %), web2 324,993 (33.33 %), web3 324,993 (33.33 %). [Avant](../final-comparison/A2_C3_rr_e2_before_lb1.csv) · [Après](../final-comparison/A2_C3_rr_e2_after_lb1.csv)
- A2_C3_rr_e3, lb1 : web1 304,460 (33.33 %), web2 304,459 (33.33 %), web3 304,459 (33.33 %). [Avant](../final-comparison/A2_C3_rr_e3_before_lb1.csv) · [Après](../final-comparison/A2_C3_rr_e3_after_lb1.csv)

### C3 src

| Indicateur | e1 | e2 | e3 | Médiane | Min–max |
|---|---|---|---|---|---|
| Durée réelle (s) | 60.13 | 60.16 | 60.09 | 60.13 | 60.09–60.16 |
| Débit 2xx (req/s) | 13,720.97 | 13,597.31 | 13,749.60 | 13,720.97 | 13,597.31–13,749.60 |
| Taux d’erreur (%) | 0.000 | 0.000 | 0.000 | 0.000 | 0.000–0.000 |
| Moyenne HTTP (ms) | 14.554 | 14.681 | 14.522 | 14.554 | 14.522–14.681 |
| p50 HTTP (ms) | 3.487 | 3.504 | 3.390 | 3.487 | 3.390–3.504 |
| p95 HTTP (ms) | 79.262 | 79.518 | 79.771 | 79.518 | 79.262–79.771 |
| p99 HTTP (ms) | 85.786 | 85.725 | 86.113 | 85.786 | 85.725–86.113 |
| Maximum HTTP (ms) | 108.426 | 114.871 | 114.101 | 114.101 | 108.426–114.871 |
| Réponses 200 | 825,109 | 817,980 | 826,175 | 825,109 | 817,980–826,175 |
| Réponses 2xx | 825,109 | 817,980 | 826,175 | 825,109 | 817,980–826,175 |
| Réponses 503 | 0 | 0 | 0 | 0 | 0–0 |
| HTTP non-2xx | 0 | 0 | 0 | 0 | 0–0 |
| Erreurs de transport | 0 | 0 | 0 | 0 | 0–0 |
| Échecs totaux | 0 | 0 | 0 | 0 | 0–0 |
| État | complet | complet | complet | — | — |

- [A2_C3_src_e1.txt](../final-comparison/A2_C3_src_e1.txt) · [Configuration](../final-comparison/A2_C3_src_e1_meta.txt) · [CPU brut](../final-comparison/A2_C3_src_e1_stats.txt)
  - client méd. 177.3 %, max. 211.1 %, lb1 méd. 126.0 %, max. 129.7 %, web1 méd. 0.0 %, max. 0.0 %, web2 méd. 49.1 %, max. 49.7 %, web3 méd. 0.0 %, max. 0.0 %
- [A2_C3_src_e2.txt](../final-comparison/A2_C3_src_e2.txt) · [Configuration](../final-comparison/A2_C3_src_e2_meta.txt) · [CPU brut](../final-comparison/A2_C3_src_e2_stats.txt)
  - client méd. 181.4 %, max. 205.0 %, lb1 méd. 127.5 %, max. 132.0 %, web1 méd. 0.0 %, max. 0.0 %, web2 méd. 49.1 %, max. 50.2 %, web3 méd. 0.0 %, max. 0.0 %
- [A2_C3_src_e3.txt](../final-comparison/A2_C3_src_e3.txt) · [Configuration](../final-comparison/A2_C3_src_e3_meta.txt) · [CPU brut](../final-comparison/A2_C3_src_e3_stats.txt)
  - client méd. 180.2 %, max. 207.0 %, lb1 méd. 127.1 %, max. 131.9 %, web1 méd. 0.0 %, max. 0.0 %, web2 méd. 49.1 %, max. 52.6 %, web3 méd. 0.0 %, max. 0.0 %
- A2_C3_src_e1, lb1 : web1 0 (0.00 %), web2 825,109 (100.00 %), web3 0 (0.00 %). [Avant](../final-comparison/A2_C3_src_e1_before_lb1.csv) · [Après](../final-comparison/A2_C3_src_e1_after_lb1.csv)
- A2_C3_src_e2, lb1 : web1 0 (0.00 %), web2 817,980 (100.00 %), web3 0 (0.00 %). [Avant](../final-comparison/A2_C3_src_e2_before_lb1.csv) · [Après](../final-comparison/A2_C3_src_e2_after_lb1.csv)
- A2_C3_src_e3, lb1 : web1 0 (0.00 %), web2 826,175 (100.00 %), web3 0 (0.00 %). [Avant](../final-comparison/A2_C3_src_e3_before_lb1.csv) · [Après](../final-comparison/A2_C3_src_e3_after_lb1.csv)

### C3 wrr

| Indicateur | e1 | e2 | e3 | Médiane | Min–max |
|---|---|---|---|---|---|
| Durée réelle (s) | 60.11 | 60.12 | 60.12 | 60.12 | 60.11–60.12 |
| Débit 2xx (req/s) | 22,310.64 | 22,391.25 | 22,306.38 | 22,310.64 | 22,306.38–22,391.25 |
| Taux d’erreur (%) | 0.000 | 0.000 | 0.000 | 0.000 | 0.000–0.000 |
| Moyenne HTTP (ms) | 8.945 | 8.913 | 8.946 | 8.945 | 8.913–8.946 |
| p50 HTTP (ms) | 3.235 | 3.187 | 3.183 | 3.187 | 3.183–3.235 |
| p95 HTTP (ms) | 33.145 | 33.162 | 33.023 | 33.145 | 33.023–33.162 |
| p99 HTTP (ms) | 58.762 | 59.567 | 58.922 | 58.922 | 58.762–59.567 |
| Maximum HTTP (ms) | 164.103 | 238.453 | 138.841 | 164.103 | 138.841–238.453 |
| Réponses 200 | 1,341,077 | 1,346,237 | 1,341,160 | 1,341,160 | 1,341,077–1,346,237 |
| Réponses 2xx | 1,341,077 | 1,346,237 | 1,341,160 | 1,341,160 | 1,341,077–1,346,237 |
| Réponses 503 | 0 | 0 | 0 | 0 | 0–0 |
| HTTP non-2xx | 0 | 0 | 0 | 0 | 0–0 |
| Erreurs de transport | 0 | 0 | 0 | 0 | 0–0 |
| Échecs totaux | 0 | 0 | 0 | 0 | 0–0 |
| État | complet | complet | complet | — | — |

- [A2_C3_wrr_e1.txt](../final-comparison/A2_C3_wrr_e1.txt) · [Configuration](../final-comparison/A2_C3_wrr_e1_meta.txt) · [CPU brut](../final-comparison/A2_C3_wrr_e1_stats.txt)
  - client méd. 337.2 %, max. 391.1 %, lb1 méd. 258.7 %, max. 265.3 %, web1 méd. 49.7 %, max. 50.6 %, web2 méd. 49.8 %, max. 50.5 %, web3 méd. 24.9 %, max. 25.7 %
- [A2_C3_wrr_e2.txt](../final-comparison/A2_C3_wrr_e2.txt) · [Configuration](../final-comparison/A2_C3_wrr_e2_meta.txt) · [CPU brut](../final-comparison/A2_C3_wrr_e2_stats.txt)
  - client méd. 338.7 %, max. 390.6 %, lb1 méd. 259.0 %, max. 272.2 %, web1 méd. 49.5 %, max. 50.6 %, web2 méd. 49.5 %, max. 51.1 %, web3 méd. 24.7 %, max. 25.7 %
- [A2_C3_wrr_e3.txt](../final-comparison/A2_C3_wrr_e3.txt) · [Configuration](../final-comparison/A2_C3_wrr_e3_meta.txt) · [CPU brut](../final-comparison/A2_C3_wrr_e3_stats.txt)
  - client méd. 336.7 %, max. 370.9 %, lb1 méd. 260.1 %, max. 267.1 %, web1 méd. 49.9 %, max. 50.5 %, web2 méd. 49.6 %, max. 51.3 %, web3 méd. 24.8 %, max. 25.7 %
- A2_C3_wrr_e1, lb1 : web1 536,431 (40.00 %), web2 536,430 (40.00 %), web3 268,216 (20.00 %). [Avant](../final-comparison/A2_C3_wrr_e1_before_lb1.csv) · [Après](../final-comparison/A2_C3_wrr_e1_after_lb1.csv)
- A2_C3_wrr_e2, lb1 : web1 538,495 (40.00 %), web2 538,495 (40.00 %), web3 269,247 (20.00 %). [Avant](../final-comparison/A2_C3_wrr_e2_before_lb1.csv) · [Après](../final-comparison/A2_C3_wrr_e2_after_lb1.csv)
- A2_C3_wrr_e3, lb1 : web1 536,464 (40.00 %), web2 536,464 (40.00 %), web3 268,232 (20.00 %). [Avant](../final-comparison/A2_C3_wrr_e3_before_lb1.csv) · [Après](../final-comparison/A2_C3_wrr_e3_after_lb1.csv)

## Pannes
