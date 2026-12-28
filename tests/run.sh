#!/bin/sh
# Runs the test parts side by side. Usage: GODOT=/path/to/godot tests/run.sh [parts]
GODOT="${GODOT:-$HOME/Downloads/Godot_v4.8-stable_mono_win64/Godot_v4.8-stable_mono_win64/Godot_v4.8-stable_mono_win64_console.exe}"
cd "$(dirname "$0")/.." || exit 1
out=$(mktemp -d)
# a typing mistake would make every part wait until its time is up
wrong=$(timeout 20 "$GODOT" --headless --path . res://tests/tests.tscn --quit-after 2 -- none 2>&1 | grep -A1 -E "Parse Error|Compile Error|Failed to load script")
[ -n "$wrong" ] && echo "$wrong" && exit 1
[ $# -eq 0 ] && set -- formulas species inventory statuses capture maps walking redrawn spawning save story rescue input ride storm murr bones versions song lute chapters crystal title companions surprise sound hearths hearthfights morning bedtime order orchard toll minutes areas lesson early secrets habits cursor field field_words candles roy_rule town skyway lastcity cock_rule balance:cock \
	areafights:elder_ent areafights:old_orchard areafights:warbear_evo1 areafights:cantor areafights:drowned \
	balance:overworld balance:Forest balance:Forest2 balance:cave_001 balance:Deadland balance:orcs balance:Roy \
	murr/murr2 murr/rumours murr/crack murr/oldsaves murr/murrrules murr/murrfights halls/halls halls/bells halls/warden finale/world finale/skyfall finale/undertown finale/after finale/sleeper finale/laststand play/run:1 play/run:0.5
printf '%s\n' "$@" | xargs -P 6 -I{} sh -c \
	'timeout '"${LIMIT:-45}"' "$1" --headless --path . "res://tests/$(case "$2" in */*) echo "${2%%/*}_";; esac)tests.tscn" -- "${2##*/}" > "$3/$(echo "$2" | tr :/ __).txt" 2>&1; echo "$2: exit $?"' _ "$GODOT" {} "$out"
cat "$out"/*.txt | grep -vE '^(Godot Engine|$)' | awk '!seen[$0]++' | head -"${LINES_MAX:-120}"
