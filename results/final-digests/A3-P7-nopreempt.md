# Digest A3 — p7-nopreempt-1

Les statistiques de groupe utilisent les essais complets. Les comptes marqués « plafonné » décrivent les résultats conservés. — indique une mesure indisponible.

## Charges

## Pannes

### P7 lc

| Indicateur | e1 | e2 | e3 | Médiane | Min–max |
|---|---|---|---|---|---|
| Disponibilité par requêtes (%) | 100.000 | 100.000 | 100.000 | 100.000 | 100.000–100.000 |
| Échecs de sonde | 0 | 0 | 0 | 0 | 0–0 |
| Interruption max (s) | 0.000 | 0.000 | 0.000 | 0.000 | 0.000–0.000 |
| État | complet | complet | complet | — | — |


| Indicateur | e1 | e2 | e3 | Médiane | Min–max |
|---|---|---|---|---|---|
| Durée réelle (s) | 120.02 | 120.02 | 120.02 | 120.02 | 120.02–120.02 |
| Débit 2xx (req/s) | 9,987.82 | 9,983.69 | 9,996.65 | 9,987.82 | 9,983.69–9,996.65 |
| Taux d’erreur (%) | 0.000 | 0.000 | 0.000 | 0.000 | 0.000–0.000 |
| Moyenne HTTP (ms) | — | — | — | — | — |
| p50 HTTP (ms) | 1.294 | 1.102 | 0.969 | 1.102 | 0.969–1.294 |
| p95 HTTP (ms) | 2.906 | 2.683 | 2.127 | 2.683 | 2.127–2.906 |
| p99 HTTP (ms) | 4.796 | 4.529 | 3.641 | 4.529 | 3.641–4.796 |
| Maximum HTTP (ms) | 19.195 | 28.400 | 21.923 | 21.923 | 19.195–28.400 |
| Réponses 200 | 1,198,758 | 1,198,267 | 1,199,749 | 1,198,758 | 1,198,267–1,199,749 |
| Réponses 2xx | 1,198,758 | 1,198,267 | 1,199,749 | 1,198,758 | 1,198,267–1,199,749 |
| Réponses 503 | 0 | 0 | 0 | 0 | 0–0 |
| HTTP non-2xx | 0 | 0 | 0 | 0 | 0–0 |
| Erreurs de transport | 0 | 0 | 0 | 0 | 0–0 |
| Échecs totaux | 0 | 0 | 0 | 0 | 0–0 |
| État | complet | complet | complet | — | — |


**A3_P7_lc_e1**

[A3_P7_lc_e1_sonde.csv](../final-failures/p7-nopreempt-1/A3_P7_lc_e1_sonde.csv) · [A3_P7_lc_e1_hey.txt](../final-failures/p7-nopreempt-1/A3_P7_lc_e1_hey.txt) · [A3_P7_lc_e1_fault.log](../final-failures/p7-nopreempt-1/A3_P7_lc_e1_fault.log) · [A3_P7_lc_e1_lb1.log](../final-failures/p7-nopreempt-1/A3_P7_lc_e1_lb1.log) · [A3_P7_lc_e1_lb2.log](../final-failures/p7-nopreempt-1/A3_P7_lc_e1_lb2.log)

```text
Requêtes sonde : 887 (200 : 887, échecs : 0)
Disponibilité par requêtes : 100.00 %
Phase avant : 221/221 réponses 200 (100.00 %)
Phase panne : 666/666 réponses 200 (100.00 %)
Aucune coupure observée autour de l'événement.
```

**A3_P7_lc_e2**

[A3_P7_lc_e2_sonde.csv](../final-failures/p7-nopreempt-1/A3_P7_lc_e2_sonde.csv) · [A3_P7_lc_e2_hey.txt](../final-failures/p7-nopreempt-1/A3_P7_lc_e2_hey.txt) · [A3_P7_lc_e2_fault.log](../final-failures/p7-nopreempt-1/A3_P7_lc_e2_fault.log) · [A3_P7_lc_e2_lb1.log](../final-failures/p7-nopreempt-1/A3_P7_lc_e2_lb1.log) · [A3_P7_lc_e2_lb2.log](../final-failures/p7-nopreempt-1/A3_P7_lc_e2_lb2.log)

```text
Requêtes sonde : 919 (200 : 919, échecs : 0)
Disponibilité par requêtes : 100.00 %
Phase avant : 219/219 réponses 200 (100.00 %)
Phase panne : 700/700 réponses 200 (100.00 %)
Aucune coupure observée autour de l'événement.
```

**A3_P7_lc_e3**

[A3_P7_lc_e3_sonde.csv](../final-failures/p7-nopreempt-1/A3_P7_lc_e3_sonde.csv) · [A3_P7_lc_e3_hey.txt](../final-failures/p7-nopreempt-1/A3_P7_lc_e3_hey.txt) · [A3_P7_lc_e3_fault.log](../final-failures/p7-nopreempt-1/A3_P7_lc_e3_fault.log) · [A3_P7_lc_e3_lb1.log](../final-failures/p7-nopreempt-1/A3_P7_lc_e3_lb1.log) · [A3_P7_lc_e3_lb2.log](../final-failures/p7-nopreempt-1/A3_P7_lc_e3_lb2.log)

```text
Requêtes sonde : 944 (200 : 944, échecs : 0)
Disponibilité par requêtes : 100.00 %
Phase avant : 237/237 réponses 200 (100.00 %)
Phase panne : 707/707 réponses 200 (100.00 %)
Aucune coupure observée autour de l'événement.
```
