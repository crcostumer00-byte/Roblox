#!/bin/sh
# Tous les tests, en même temps : sh tests/lancer.sh (depuis la racine, après rojo build)
r=0; for t in regles ventes partie village sans_maillages chargement; do (lune run tests/$t > /tmp/test-$t.txt 2>&1; echo $? > /tmp/test-$t.code) & done; wait
for t in regles ventes partie village sans_maillages chargement; do cat /tmp/test-$t.txt; [ "$(cat /tmp/test-$t.code)" = 0 ] || r=1; done; exit $r
