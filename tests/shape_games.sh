#!/usr/bin/env bash
# shape_games.sh [GAME ...] - other shapes in real games, no window, both engines (4 games at a time)
cd "$(dirname "$0")/../.." || exit 1
[ $# -gt 0 ] || set -- Antack BatDuel BlockCityHustle Canyon DeadDays DotMazeLean Hunter MeadowMarsh SquadBuggy VectorToss
printf '%s\n' "$@" | xargs -P 4 -I{} sh -c 'o=$(SHAPE_GAME={} python3 -I OXT-BEYOND/tests/oxt_headless.py --engine both LIB_EDITOR/tests/shape_games_headless.txt 2>&1); r=$?; printf "#### %s\n%s\n" {} "$o"; exit $r'
