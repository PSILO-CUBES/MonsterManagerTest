#!/bin/bash
# Plays the game through scripted mouse and key events and prints what fails.
#   tests/run.sh [--shots] [name ...]     no name runs all, e.g. tests/run.sh shop belt
# Headless. --shots opens a window off the screen instead and saves screenshots.
# Runs a copy of the project under another name, so your files and settings stay as they are.
G="${GODOT:-/c/Users/lSpir/Downloads/Godot_v4.7.2-stable_mono_win64/Godot_v4.7.2-stable_mono_win64/Godot_v4.7.2-stable_mono_win64_console.exe}"
T="$(cd "$(dirname "$0")" && pwd)"
COPY="$(cygpath -u "$LOCALAPPDATA")/Temp/MonsterManagerTest_tests"
mode="--headless"
if [ "$1" = "--shots" ]; then
	mode="--position 7000,4000 --resolution 1280x720"
	shift
fi
names=("$@")
[ $# = 0 ] && names=($(cd "$T" && ls *_checks.gd | sed 's/_checks\.gd//'))
rm -rf "$COPY" && mkdir -p "$COPY" && tar -C "$T/.." --exclude=./.git -cf - . | tar -C "$COPY" -xf -
[ -f "$COPY/project.godot" ] || { echo "could not copy the project"; exit 1; }
sed -i 's/^config\/name=.*/config\/name="MonsterManagerTest_tests"/' "$COPY/project.godot"
failed=""
for name in "${names[@]}"; do
	rm -f "$APPDATA/Godot/app_userdata/MonsterManagerTest_tests/settings.cfg" "$APPDATA/Godot/app_userdata/MonsterManagerTest_tests/collection.cfg" "$APPDATA/Godot/app_userdata/MonsterManagerTest_tests/ranch.save"
	fps="--fixed-fps 60"
	# This one measures real loading time.
	[ "$name" = transition ] && fps=""
	out="$(timeout 240 "$G" $mode --path "$(cygpath -m "$COPY")" $fps --quit-after 400000 \
		--script "$(cygpath -m "$COPY/tests/${name}_checks.gd")" -- quick 2>&1)"
	bad="$(echo "$out" | grep -E "^FAIL|SCRIPT ERROR|SHADER ERROR|Parse Error" | head -20)"
	if [ -n "$bad" ] || ! echo "$out" | grep -q "^failures: 0"; then
		failed="$failed $name"
		echo "$name: FAILED"
		echo "${bad:-did not finish}"
	else
		echo "$name: ok ($(echo "$out" | grep -c "^PASS"))"
	fi
done
[ "$mode" = "--headless" ] || echo "Screenshots: $(cygpath -m "$COPY/tests")/<name>_shots"
echo "Failed:${failed:- none}"
[ -z "$failed" ]
