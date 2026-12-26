#!/bin/bash
# Lance tous les essais en même temps. Utilisation : tests/tout.sh <chemin de lune>
L=${1:-lune}; cd "$(dirname "$0")/.."; D=$(mktemp -d); n=0
lancer() { while [ "$(jobs -rp | wc -l)" -ge 4 ]; do sleep 0.3; done; ( timeout 280 "$L" run "tests/$1" $2 > "$D/$1_${2// /_}.txt" 2>&1; echo "code $?" >> "$D/$1_${2// /_}.txt" ) & }
for p in mission defense assaillant feminin cuirasse colossal serums recompenses boutique coffres; do lancer serveur $p; done
for p in rempart foret quartiers villehaute chateau; do lancer ennemis $p; done
for p in rempart foret quartiers villehaute chateau essai; do lancer vivant $p; done
lancer vol
for p in Rempart Foret Quartiers VilleHaute Chateau Essai; do lancer sol_alentours $p; done
lancer client bord
for p in normal copie fige petit sansfige "normal mission" "petit mission" "copie mission" "sansfige mission"; do lancer memoire "$p"; done
lancer fluidite
for p in "hud - clavier mission" "hud - clavier raid" "hud - tactile mission" "hud - tactile raid"; do lancer client "$p"; done
for p in complet ancien sansos; do lancer installeur $p; done
for p in viseur "capacites - assaillant" "capacites - marteau" "capacites - bestial" vol equip mission raid menus titan transfo explosion neuf coups decor refus morceaux ennemis sons scenes essais; do lancer client "$p"; done
wait
for f in "$D"/*.txt; do if grep -q "RATÉ\|ERREUR\|Stack\|code [^0]" "$f"; then echo "== $(basename "$f")"; grep -v "  ok " "$f" | cut -c1-400 | head -${2:-40}; n=1; else echo "== $(basename "$f") : $(grep -ciE '^ +ok ' "$f") réussis"; fi; done
exit $n
