# Digest A3 — p7-nopreempt-0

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
| Durée réelle (s) | 120.02 | 120.03 | 120.03 | 120.03 | 120.02–120.03 |
| Débit 2xx (req/s) | 9,988.67 | 9,977.75 | 9,961.23 | 9,977.75 | 9,961.23–9,988.67 |
| Taux d’erreur (%) | 0.000 | 0.000 | 0.000 | 0.000 | 0.000–0.000 |
| Moyenne HTTP (ms) | — | — | — | — | — |
| p50 HTTP (ms) | 1.057 | 1.317 | 1.397 | 1.317 | 1.057–1.397 |
| p95 HTTP (ms) | 2.486 | 3.069 | 3.265 | 3.069 | 2.486–3.265 |
| p99 HTTP (ms) | 4.097 | 5.062 | 5.591 | 5.062 | 4.097–5.591 |
| Maximum HTTP (ms) | 23.447 | 25.097 | 28.901 | 25.097 | 23.447–28.901 |
| Réponses 200 | 1,198,845 | 1,197,671 | 1,195,638 | 1,197,671 | 1,195,638–1,198,845 |
| Réponses 2xx | 1,198,845 | 1,197,671 | 1,195,638 | 1,197,671 | 1,195,638–1,198,845 |
| Réponses 503 | 0 | 0 | 0 | 0 | 0–0 |
| HTTP non-2xx | 0 | 0 | 0 | 0 | 0–0 |
| Erreurs de transport | 0 | 0 | 0 | 0 | 0–0 |
| Échecs totaux | 0 | 0 | 0 | 0 | 0–0 |
| État | complet | complet | complet | — | — |


**A3_P7_lc_e1**

[A3_P7_lc_e1_sonde.csv](../final-failures/p7-nopreempt-0/A3_P7_lc_e1_sonde.csv) · [A3_P7_lc_e1_hey.txt](../final-failures/p7-nopreempt-0/A3_P7_lc_e1_hey.txt) · [A3_P7_lc_e1_fault.log](../final-failures/p7-nopreempt-0/A3_P7_lc_e1_fault.log) · [A3_P7_lc_e1_lb1.log](../final-failures/p7-nopreempt-0/A3_P7_lc_e1_lb1.log) · [A3_P7_lc_e1_lb2.log](../final-failures/p7-nopreempt-0/A3_P7_lc_e1_lb2.log)

```text
Requêtes sonde : 931 (200 : 931, échecs : 0)
Disponibilité par requêtes : 100.00 %
Phase avant : 232/232 réponses 200 (100.00 %)
Phase panne : 699/699 réponses 200 (100.00 %)
Aucune coupure observée autour de l'événement.
```

**A3_P7_lc_e2**

[A3_P7_lc_e2_sonde.csv](../final-failures/p7-nopreempt-0/A3_P7_lc_e2_sonde.csv) · [A3_P7_lc_e2_hey.txt](../final-failures/p7-nopreempt-0/A3_P7_lc_e2_hey.txt) · [A3_P7_lc_e2_fault.log](../final-failures/p7-nopreempt-0/A3_P7_lc_e2_fault.log) · [A3_P7_lc_e2_lb1.log](../final-failures/p7-nopreempt-0/A3_P7_lc_e2_lb1.log) · [A3_P7_lc_e2_lb2.log](../final-failures/p7-nopreempt-0/A3_P7_lc_e2_lb2.log)

```text
Requêtes sonde : 891 (200 : 891, échecs : 0)
Disponibilité par requêtes : 100.00 %
Phase avant : 224/224 réponses 200 (100.00 %)
Phase panne : 667/667 réponses 200 (100.00 %)
Aucune coupure observée autour de l'événement.
```

**A3_P7_lc_e3**

[A3_P7_lc_e3_sonde.csv](../final-failures/p7-nopreempt-0/A3_P7_lc_e3_sonde.csv) · [A3_P7_lc_e3_hey.txt](../final-failures/p7-nopreempt-0/A3_P7_lc_e3_hey.txt) · [A3_P7_lc_e3_fault.log](../final-failures/p7-nopreempt-0/A3_P7_lc_e3_fault.log) · [A3_P7_lc_e3_lb1.log](../final-failures/p7-nopreempt-0/A3_P7_lc_e3_lb1.log) · [A3_P7_lc_e3_lb2.log](../final-failures/p7-nopreempt-0/A3_P7_lc_e3_lb2.log)

```text
Requêtes sonde : 872 (200 : 872, échecs : 0)
Disponibilité par requêtes : 100.00 %
Phase avant : 218/218 réponses 200 (100.00 %)
Phase panne : 654/654 réponses 200 (100.00 %)
Aucune coupure observée autour de l'événement.
```
