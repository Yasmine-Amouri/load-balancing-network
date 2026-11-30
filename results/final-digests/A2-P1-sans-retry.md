# Digest A2 — retries-0

Les statistiques de groupe utilisent les essais complets. Les comptes marqués « plafonné » décrivent les résultats conservés. — indique une mesure indisponible.

## Charges

## Pannes

### P1 rr

| Indicateur | e1 | e2 | e3 | Médiane | Min–max |
|---|---|---|---|---|---|
| Disponibilité par requêtes (%) | 98.383 | 98.494 | 98.355 | 98.383 | 98.355–98.494 |
| Échecs de sonde | 14 | 13 | 14 | 14 | 13–14 |
| Interruption max (s) | 0.758 | 0.760 | 0.756 | 0.758 | 0.756–0.760 |
| État | complet | complet | complet | — | — |


| Indicateur | e1 | e2 | e3 | Médiane | Min–max |
|---|---|---|---|---|---|
| Durée réelle (s) | 120.02 | 120.02 | 120.03 | 120.02 | 120.02–120.03 |
| Débit 2xx (req/s) | 8,742.43 | 8,735.16 | 8,721.42 | 8,735.16 | 8,721.42–8,742.43 |
| Taux d’erreur (%) | 0.063 | 0.058 | 0.073 | 0.063 | 0.058–0.073 |
| Moyenne HTTP (ms) | 1.932 | 1.957 | 2.053 | 1.957 | 1.932–2.053 |
| p50 HTTP (ms) | 1.084 | 1.095 | 1.153 | 1.095 | 1.084–1.153 |
| p95 HTTP (ms) | 2.377 | 2.441 | 2.791 | 2.441 | 2.377–2.791 |
| p99 HTTP (ms) | 3.976 | 4.214 | 4.608 | 4.214 | 3.976–4.608 |
| Maximum HTTP (ms) | 15,005.928 | 15,006.083 | 15,007.447 | 15,006.083 | 15,005.928–15,007.447 |
| Réponses 200 | 1,049,249 | 1,048,393 | 1,046,829 | 1,048,393 | 1,046,829–1,049,249 |
| Réponses 2xx | 1,049,249 | 1,048,393 | 1,046,829 | 1,048,393 | 1,046,829–1,049,249 |
| Réponses 503 | 646 | 560 | 746 | 646 | 560–746 |
| HTTP non-2xx | 661 | 610 | 761 | 661 | 610–761 |
| Erreurs de transport | 0 | 0 | 0 | 0 | 0–0 |
| Échecs totaux | 661 | 610 | 761 | 661 | 610–761 |
| État | complet | complet | complet | — | — |


**A2_P1_rr_e1**

[A2_P1_rr_e1_sonde.csv](../final-failures/retries-0/A2_P1_rr_e1_sonde.csv) · [A2_P1_rr_e1_hey.txt](../final-failures/retries-0/A2_P1_rr_e1_hey.txt) · [A2_P1_rr_e1_fault.log](../final-failures/retries-0/A2_P1_rr_e1_fault.log) · [A2_P1_rr_e1_lb1.log](../final-failures/retries-0/A2_P1_rr_e1_lb1.log) · [A2_P1_rr_e1_restore.log](../final-failures/retries-0/A2_P1_rr_e1_restore.log)

```text
Requêtes sonde : 866 (200 : 852, échecs : 14)
Disponibilité par requêtes : 98.38 %
Phase avant : 229/229 réponses 200 (100.00 %)
Phase panne : 398/412 réponses 200 (96.60 %)
Phase après : 225/225 réponses 200 (100.00 %)
Coupure : 0.271 s (dernier 200 1795997827.270, premier 200 1795997827.541).
Coupure : 0.748 s (dernier 200 1795997827.667, premier 200 1795997828.416).
Coupure : 0.749 s (dernier 200 1795997828.540, premier 200 1795997829.289).
Coupure : 0.745 s (dernier 200 1795997829.413, premier 200 1795997830.158).
Coupure : 0.747 s (dernier 200 1795997830.281, premier 200 1795997831.028).
Coupure : 0.750 s (dernier 200 1795997831.149, premier 200 1795997831.899).
Coupure : 0.746 s (dernier 200 1795997832.021, premier 200 1795997832.767).
Coupure : 0.749 s (dernier 200 1795997832.898, premier 200 1795997833.647).
Coupure : 0.753 s (dernier 200 1795997833.772, premier 200 1795997834.525).
Coupure : 0.747 s (dernier 200 1795997834.647, premier 200 1795997835.395).
Coupure : 0.750 s (dernier 200 1795997835.517, premier 200 1795997836.267).
Coupure : 0.758 s (dernier 200 1795997836.396, premier 200 1795997837.154).
Coupure : 0.748 s (dernier 200 1795997837.278, premier 200 1795997838.027).
Coupure : 0.749 s (dernier 200 1795997838.151, premier 200 1795997838.900).
```
- lb1 : détection web2 en 11.710 s. [Journal](../final-failures/retries-0/A2_P1_rr_e1_lb1.log)
- lb1 : réintégration web2 en 4.482 s. [Journal](../final-failures/retries-0/A2_P1_rr_e1_lb1.log)

**A2_P1_rr_e2**

[A2_P1_rr_e2_sonde.csv](../final-failures/retries-0/A2_P1_rr_e2_sonde.csv) · [A2_P1_rr_e2_hey.txt](../final-failures/retries-0/A2_P1_rr_e2_hey.txt) · [A2_P1_rr_e2_fault.log](../final-failures/retries-0/A2_P1_rr_e2_fault.log) · [A2_P1_rr_e2_lb1.log](../final-failures/retries-0/A2_P1_rr_e2_lb1.log) · [A2_P1_rr_e2_restore.log](../final-failures/retries-0/A2_P1_rr_e2_restore.log)

```text
Requêtes sonde : 863 (200 : 850, échecs : 13)
Disponibilité par requêtes : 98.49 %
Phase avant : 225/225 réponses 200 (100.00 %)
Phase panne : 402/415 réponses 200 (96.87 %)
Phase après : 223/223 réponses 200 (100.00 %)
Coupure : 0.260 s (dernier 200 1795997988.782, premier 200 1795997989.042).
Coupure : 0.744 s (dernier 200 1795997989.168, premier 200 1795997989.912).
Coupure : 0.750 s (dernier 200 1795997990.035, premier 200 1795997990.785).
Coupure : 0.748 s (dernier 200 1795997990.910, premier 200 1795997991.658).
Coupure : 0.759 s (dernier 200 1795997991.783, premier 200 1795997992.542).
Coupure : 0.746 s (dernier 200 1795997992.663, premier 200 1795997993.408).
Coupure : 0.747 s (dernier 200 1795997993.530, premier 200 1795997994.277).
Coupure : 0.753 s (dernier 200 1795997994.399, premier 200 1795997995.152).
Coupure : 0.754 s (dernier 200 1795997995.276, premier 200 1795997996.030).
Coupure : 0.752 s (dernier 200 1795997996.151, premier 200 1795997996.903).
Coupure : 0.760 s (dernier 200 1795997997.029, premier 200 1795997997.789).
Coupure : 0.758 s (dernier 200 1795997997.919, premier 200 1795997998.678).
Coupure : 0.751 s (dernier 200 1795997998.802, premier 200 1795997999.553).
```
- lb1 : détection web2 en 11.169 s. [Journal](../final-failures/retries-0/A2_P1_rr_e2_lb1.log)
- lb1 : réintégration web2 en 3.182 s. [Journal](../final-failures/retries-0/A2_P1_rr_e2_lb1.log)

**A2_P1_rr_e3**

[A2_P1_rr_e3_sonde.csv](../final-failures/retries-0/A2_P1_rr_e3_sonde.csv) · [A2_P1_rr_e3_hey.txt](../final-failures/retries-0/A2_P1_rr_e3_hey.txt) · [A2_P1_rr_e3_fault.log](../final-failures/retries-0/A2_P1_rr_e3_fault.log) · [A2_P1_rr_e3_lb1.log](../final-failures/retries-0/A2_P1_rr_e3_lb1.log) · [A2_P1_rr_e3_restore.log](../final-failures/retries-0/A2_P1_rr_e3_restore.log)

```text
Requêtes sonde : 851 (200 : 837, échecs : 14)
Disponibilité par requêtes : 98.35 %
Phase avant : 228/228 réponses 200 (100.00 %)
Phase panne : 392/406 réponses 200 (96.55 %)
Phase après : 217/217 réponses 200 (100.00 %)
Coupure : 0.756 s (dernier 200 1795998150.413, premier 200 1795998151.168).
Coupure : 0.749 s (dernier 200 1795998151.293, premier 200 1795998152.043).
Coupure : 0.746 s (dernier 200 1795998152.165, premier 200 1795998152.911).
Coupure : 0.743 s (dernier 200 1795998153.034, premier 200 1795998153.777).
Coupure : 0.746 s (dernier 200 1795998153.902, premier 200 1795998154.648).
Coupure : 0.751 s (dernier 200 1795998154.769, premier 200 1795998155.520).
Coupure : 0.744 s (dernier 200 1795998155.642, premier 200 1795998156.386).
Coupure : 0.749 s (dernier 200 1795998156.510, premier 200 1795998157.260).
Coupure : 0.751 s (dernier 200 1795998157.381, premier 200 1795998158.132).
Coupure : 0.753 s (dernier 200 1795998158.262, premier 200 1795998159.015).
Coupure : 0.754 s (dernier 200 1795998159.145, premier 200 1795998159.899).
Coupure : 0.744 s (dernier 200 1795998160.025, premier 200 1795998160.769).
Coupure : 0.745 s (dernier 200 1795998160.893, premier 200 1795998161.638).
Coupure : 0.745 s (dernier 200 1795998161.760, premier 200 1795998162.505).
```
- lb1 : détection web2 en 11.983 s. [Journal](../final-failures/retries-0/A2_P1_rr_e3_lb1.log)
- lb1 : réintégration web2 en 3.999 s. [Journal](../final-failures/retries-0/A2_P1_rr_e3_lb1.log)
