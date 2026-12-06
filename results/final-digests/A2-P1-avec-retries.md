# Digest A2 — retries-3

Les statistiques de groupe utilisent les essais complets. Les comptes marqués « plafonné » décrivent les résultats conservés. — indique une mesure indisponible.

## Charges

## Pannes

### P1 rr

| Indicateur | e1 | e2 | e3 | Médiane | Min–max |
|---|---|---|---|---|---|
| Disponibilité par requêtes (%) | 98.495 | 98.494 | 98.982 | 98.495 | 98.494–98.982 |
| Échecs de sonde | 13 | 13 | 9 | 13 | 9–13 |
| Interruption max (s) | 0.757 | 0.762 | 0.750 | 0.757 | 0.750–0.762 |
| État | complet | complet | complet | — | — |


| Indicateur | e1 | e2 | e3 | Médiane | Min–max |
|---|---|---|---|---|---|
| Durée réelle (s) | 120.02 | 120.02 | 120.02 | 120.02 | 120.02–120.02 |
| Débit 2xx (req/s) | 8,748.24 | 8,747.89 | 9,165.10 | 8,748.24 | 8,747.89–9,165.10 |
| Taux d’erreur (%) | 0.000 | 0.001 | 0.000 | 0.000 | 0.000–0.001 |
| Moyenne HTTP (ms) | 1.944 | 1.921 | 1.656 | 1.921 | 1.656–1.944 |
| p50 HTTP (ms) | 1.097 | 1.074 | 1.068 | 1.074 | 1.068–1.097 |
| p95 HTTP (ms) | 2.395 | 2.354 | 2.341 | 2.354 | 2.341–2.395 |
| p99 HTTP (ms) | 4.002 | 3.956 | 3.977 | 3.977 | 3.956–4.002 |
| Maximum HTTP (ms) | 5,003.303 | 5,003.470 | 5,003.295 | 5,003.303 | 5,003.295–5,003.470 |
| Réponses 200 | 1,049,941 | 1,049,900 | 1,099,964 | 1,049,941 | 1,049,900–1,099,964 |
| Réponses 2xx | 1,049,941 | 1,049,900 | 1,099,964 | 1,049,941 | 1,049,900–1,099,964 |
| Réponses 503 | 0 | 0 | 0 | 0 | 0–0 |
| HTTP non-2xx | 0 | 6 | 0 | 0 | 0–6 |
| Erreurs de transport | 0 | 0 | 0 | 0 | 0–0 |
| Échecs totaux | 0 | 6 | 0 | 0 | 0–6 |
| État | complet | complet | complet | — | — |


**A2_P1_rr_e1**

[A2_P1_rr_e1_sonde.csv](../final-failures/retries-3/A2_P1_rr_e1_sonde.csv) · [A2_P1_rr_e1_hey.txt](../final-failures/retries-3/A2_P1_rr_e1_hey.txt) · [A2_P1_rr_e1_fault.log](../final-failures/retries-3/A2_P1_rr_e1_fault.log) · [A2_P1_rr_e1_lb1.log](../final-failures/retries-3/A2_P1_rr_e1_lb1.log) · [A2_P1_rr_e1_restore.log](../final-failures/retries-3/A2_P1_rr_e1_restore.log)

```text
Requêtes sonde : 864 (200 : 851, échecs : 13)
Disponibilité par requêtes : 98.50 %
Phase avant : 227/227 réponses 200 (100.00 %)
Phase panne : 400/413 réponses 200 (96.85 %)
Phase après : 224/224 réponses 200 (100.00 %)
Coupure : 0.745 s (dernier 200 1795997320.980, premier 200 1795997321.725).
Coupure : 0.753 s (dernier 200 1795997321.847, premier 200 1795997322.600).
Coupure : 0.748 s (dernier 200 1795997322.728, premier 200 1795997323.476).
Coupure : 0.754 s (dernier 200 1795997323.603, premier 200 1795997324.357).
Coupure : 0.742 s (dernier 200 1795997324.483, premier 200 1795997325.225).
Coupure : 0.753 s (dernier 200 1795997325.347, premier 200 1795997326.100).
Coupure : 0.744 s (dernier 200 1795997326.100, premier 200 1795997326.844).
Coupure : 0.757 s (dernier 200 1795997326.844, premier 200 1795997327.601).
Coupure : 0.741 s (dernier 200 1795997327.731, premier 200 1795997328.472).
Coupure : 0.747 s (dernier 200 1795997328.472, premier 200 1795997329.219).
Coupure : 0.748 s (dernier 200 1795997329.219, premier 200 1795997329.967).
Coupure : 0.745 s (dernier 200 1795997329.967, premier 200 1795997330.712).
Coupure : 0.743 s (dernier 200 1795997331.083, premier 200 1795997331.827).
```
- lb1 : détection web2 en 11.495 s. [Journal](../final-failures/retries-3/A2_P1_rr_e1_lb1.log)
- lb1 : réintégration web2 en 3.508 s. [Journal](../final-failures/retries-3/A2_P1_rr_e1_lb1.log)

**A2_P1_rr_e2**

[A2_P1_rr_e2_sonde.csv](../final-failures/retries-3/A2_P1_rr_e2_sonde.csv) · [A2_P1_rr_e2_hey.txt](../final-failures/retries-3/A2_P1_rr_e2_hey.txt) · [A2_P1_rr_e2_fault.log](../final-failures/retries-3/A2_P1_rr_e2_fault.log) · [A2_P1_rr_e2_lb1.log](../final-failures/retries-3/A2_P1_rr_e2_lb1.log) · [A2_P1_rr_e2_restore.log](../final-failures/retries-3/A2_P1_rr_e2_restore.log)

```text
Requêtes sonde : 863 (200 : 850, échecs : 13)
Disponibilité par requêtes : 98.49 %
Phase avant : 228/228 réponses 200 (100.00 %)
Phase panne : 399/412 réponses 200 (96.84 %)
Phase après : 223/223 réponses 200 (100.00 %)
Coupure : 0.752 s (dernier 200 1795997491.205, premier 200 1795997491.957).
Coupure : 0.744 s (dernier 200 1795997492.081, premier 200 1795997492.825).
Coupure : 0.741 s (dernier 200 1795997492.950, premier 200 1795997493.691).
Coupure : 0.743 s (dernier 200 1795997493.815, premier 200 1795997494.558).
Coupure : 0.762 s (dernier 200 1795997494.680, premier 200 1795997495.442).
Coupure : 0.761 s (dernier 200 1795997495.571, premier 200 1795997496.332).
Coupure : 0.752 s (dernier 200 1795997496.332, premier 200 1795997497.084).
Coupure : 0.747 s (dernier 200 1795997497.084, premier 200 1795997497.831).
Coupure : 0.746 s (dernier 200 1795997498.085, premier 200 1795997498.831).
Coupure : 0.746 s (dernier 200 1795997498.831, premier 200 1795997499.577).
Coupure : 0.750 s (dernier 200 1795997499.698, premier 200 1795997500.449).
Coupure : 0.751 s (dernier 200 1795997500.449, premier 200 1795997501.199).
Coupure : 0.749 s (dernier 200 1795997501.323, premier 200 1795997502.072).
```
- lb1 : détection web2 en 11.417 s. [Journal](../final-failures/retries-3/A2_P1_rr_e2_lb1.log)
- lb1 : réintégration web2 en 3.427 s. [Journal](../final-failures/retries-3/A2_P1_rr_e2_lb1.log)

**A2_P1_rr_e3**

[A2_P1_rr_e3_sonde.csv](../final-failures/retries-3/A2_P1_rr_e3_sonde.csv) · [A2_P1_rr_e3_hey.txt](../final-failures/retries-3/A2_P1_rr_e3_hey.txt) · [A2_P1_rr_e3_fault.log](../final-failures/retries-3/A2_P1_rr_e3_fault.log) · [A2_P1_rr_e3_lb1.log](../final-failures/retries-3/A2_P1_rr_e3_lb1.log) · [A2_P1_rr_e3_restore.log](../final-failures/retries-3/A2_P1_rr_e3_restore.log)

```text
Requêtes sonde : 884 (200 : 875, échecs : 9)
Disponibilité par requêtes : 98.98 %
Phase avant : 228/228 réponses 200 (100.00 %)
Phase panne : 418/427 réponses 200 (97.89 %)
Phase après : 229/229 réponses 200 (100.00 %)
Coupure : 0.746 s (dernier 200 1795997652.455, premier 200 1795997653.202).
Coupure : 0.749 s (dernier 200 1795997653.323, premier 200 1795997654.073).
Coupure : 0.749 s (dernier 200 1795997654.197, premier 200 1795997654.946).
Coupure : 0.747 s (dernier 200 1795997655.072, premier 200 1795997655.819).
Coupure : 0.744 s (dernier 200 1795997655.943, premier 200 1795997656.688).
Coupure : 0.743 s (dernier 200 1795997656.810, premier 200 1795997657.553).
Coupure : 0.745 s (dernier 200 1795997657.553, premier 200 1795997658.298).
Coupure : 0.750 s (dernier 200 1795997658.551, premier 200 1795997659.301).
Coupure : 0.748 s (dernier 200 1795997659.301, premier 200 1795997660.049).
```
- lb1 : détection web2 en 8.242 s. [Journal](../final-failures/retries-3/A2_P1_rr_e3_lb1.log)
- lb1 : réintégration web2 en 4.473 s. [Journal](../final-failures/retries-3/A2_P1_rr_e3_lb1.log)
