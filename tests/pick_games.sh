#!/usr/bin/env bash
# pick_games.sh [GAME ...] - picking objects in real games, no window, both engines (4 games at a time)
cd "$(dirname "$0")/../.." || exit 1
[ $# -gt 0 ] || set -- BatDuel BlockCityHustle Canyon DeadDays DotMazeLean Hunter SquadBuggy
printf '%s\n' "$@" | xargs -P 4 -I{} sh -c 'o=$(PICK_GAME={} python3 -I OXT-BEYOND/tests/oxt_headless.py --engine both LIB_EDITOR/tests/pick_games_headless.txt 2>&1); r=$?; printf "#### %s\n%s\n" {} "$o"; exit $r'
