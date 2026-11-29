#!/usr/bin/env bash
# Disponibilité + temps de bascule depuis le CSV sonde (heure,code,temps_s)
# Méthode du rapport A1 : dernière 200 avant panne -> première 200 après.
awk -F, 'NR>1 && NF>=3 {
  t=$1+0; c=$2+0; n++
  if (first==0) first=t
  last=t
  if (c==200) {
    ok++
    if (prev>0 && t-prev>gap) { gap=t-prev; g1=prev; g2=t }
    prev=t
  }
}
END {
  if (n==0) { print "CSV vide"; exit 1 }
  dur=last-first
  printf "Requetes sonde      : %d (200: %d, echecs: %d)\n", n, ok, n-ok
  printf "Dispo par requetes  : %.2f %%\n", 100*ok/n
  printf "Plus longue coupure : %.2f s (de %.3f a %.3f)\n", gap, g1, g2
  printf "Dispo temporelle    : %.2f %% (sur %.1f s)\n", 100*(dur-gap)/dur, dur
}' "$1"
