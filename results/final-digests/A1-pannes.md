# Digest A1 — final-failures

Les statistiques de groupe utilisent les essais complets. Les comptes marqués « plafonné » décrivent les résultats conservés. — indique une mesure indisponible.

## Charges

## Pannes

### P0 na

| Indicateur | e1 | e2 | e3 | Médiane | Min–max |
|---|---|---|---|---|---|
| Disponibilité par requêtes (%) | 82.517 | 82.723 | 82.601 | 82.601 | 82.517–82.723 |
| Échecs de sonde | 100 | 99 | 99 | 99 | 99–100 |
| Interruption max (s) | 60.503 | 60.432 | 60.504 | 60.503 | 60.432–60.504 |
| État | complet | complet | complet | — | — |


| Indicateur | e1 | e2 | e3 | Médiane | Min–max |
|---|---|---|---|---|---|
| Durée réelle (s) | 120.02 | 120.02 | 120.01 | 120.02 | 120.01–120.02 |
| Débit 2xx (req/s) | 4,272.36 | 4,280.66 | 4,337.16 | 4,280.66 | 4,272.36–4,337.16 |
| Taux d’erreur (%) | 0.854 | 0.912 | 0.563 | 0.854 | 0.563–0.912 |
| Moyenne HTTP (ms) | 1.608 | 1.708 | 1.588 | 1.608 | 1.588–1.708 |
| p50 HTTP (ms) | 0.427 | 0.427 | 0.425 | 0.427 | 0.425–0.427 |
| p95 HTTP (ms) | 4.446 | 6.055 | 3.909 | 4.446 | 3.909–6.055 |
| p99 HTTP (ms) | 29.183 | 29.171 | 28.442 | 29.171 | 28.442–29.183 |
| Maximum HTTP (ms) | 80.877 | 66.309 | 115.325 | 80.877 | 66.309–115.325 |
| Réponses 200 | 512,752 | 513,759 | 520,524 | 513,759 | 512,752–520,524 |
| Réponses 2xx | 512,752 | 513,759 | 520,524 | 513,759 | 512,752–520,524 |
| Réponses 503 | 0 | 0 | 0 | 0 | 0–0 |
| HTTP non-2xx | 0 | 0 | 0 | 0 | 0–0 |
| Erreurs de transport | 4,417 | 4,730 | 2,946 | 4,417 | 2,946–4,730 |
| Échecs totaux | 4,417 | 4,730 | 2,946 | 4,417 | 2,946–4,730 |
| État | complet | complet | complet | — | — |


**A1_P0_na_e1**

[A1_P0_na_e1_sonde.csv](../final-failures/A1_P0_na_e1_sonde.csv) · [A1_P0_na_e1_hey.txt](../final-failures/A1_P0_na_e1_hey.txt) · [A1_P0_na_e1_fault.log](../final-failures/A1_P0_na_e1_fault.log) · [A1_P0_na_e1_restore.log](../final-failures/A1_P0_na_e1_restore.log)

```text
Requêtes sonde : 572 (200 : 472, échecs : 100)
Disponibilité par requêtes : 82.52 %
Phase avant : 239/239 réponses 200 (100.00 %)
Phase panne : 0/98 réponses 200 (0.00 %)
Phase après : 233/235 réponses 200 (99.15 %)
Coupure : 60.503 s (dernier 200 1796036939.444, premier 200 1796036999.947).
```

**A1_P0_na_e2**

[A1_P0_na_e2_sonde.csv](../final-failures/A1_P0_na_e2_sonde.csv) · [A1_P0_na_e2_hey.txt](../final-failures/A1_P0_na_e2_hey.txt) · [A1_P0_na_e2_fault.log](../final-failures/A1_P0_na_e2_fault.log) · [A1_P0_na_e2_restore.log](../final-failures/A1_P0_na_e2_restore.log)

```text
Requêtes sonde : 573 (200 : 474, échecs : 99)
Disponibilité par requêtes : 82.72 %
Phase avant : 238/238 réponses 200 (100.00 %)
Phase panne : 1/99 réponses 200 (1.01 %)
Phase après : 235/236 réponses 200 (99.58 %)
Coupure : 60.432 s (dernier 200 1796037100.185, premier 200 1796037160.617).
```

**A1_P0_na_e3**

[A1_P0_na_e3_sonde.csv](../final-failures/A1_P0_na_e3_sonde.csv) · [A1_P0_na_e3_hey.txt](../final-failures/A1_P0_na_e3_hey.txt) · [A1_P0_na_e3_fault.log](../final-failures/A1_P0_na_e3_fault.log) · [A1_P0_na_e3_restore.log](../final-failures/A1_P0_na_e3_restore.log)

```text
Requêtes sonde : 569 (200 : 470, échecs : 99)
Disponibilité par requêtes : 82.60 %
Phase avant : 240/240 réponses 200 (100.00 %)
Phase panne : 0/98 réponses 200 (0.00 %)
Phase après : 230/231 réponses 200 (99.57 %)
Coupure : 60.504 s (dernier 200 1796037260.797, premier 200 1796037321.302).
```
