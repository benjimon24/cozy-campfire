#!/bin/bash
# Isolated Godot tests for macOS and Linux. Run only with trusted project scripts.
# check.sh PROJECT GODOT [--render] [--frames N] [--jobs N] TEST...
set -u
root=$(cd "$1" && pwd) || exit 2
engine=$2
shift 2
render=0; frames=4200; jobs=4; tests=()
while [ $# -gt 0 ]; do
  case $1 in
    --render) render=1; jobs=1 ;;
    --frames) frames=$2; shift ;;
    --jobs) jobs=$2; shift ;;
    *) tests+=("$1") ;;
  esac
  shift
done
[ -f "$root/game/project.godot" ] || { echo "Pass the project root containing game/project.godot"; exit 2; }
[ ${#tests[@]} -gt 0 ] || { echo "Name at least one test"; exit 2; }
for name in "${tests[@]}"; do
  [[ $name =~ ^[a-z0-9_]+$ && -f "$root/game/tests/$name.gd" ]] || { echo "Invalid test $name"; exit 2; }
done
run=$(mktemp -d "${TMPDIR:-/tmp}/campfire-XXXXXX")
echo "Results in $run"
mkdir -p "$run/logs"
rsync -a --exclude .godot "$root/game" "$run/"
for d in "$root"/references/gameplay/*/; do mkdir -p "$run/references/gameplay/$(basename "$d")"; done
export run engine render frames
# macOS ignores the XDG variables and finds Library through HOME.
isolate() {
  mkdir -p "$1/Library/Application Support" "$1/Library/Caches"
  export HOME="$1" XDG_DATA_HOME="$1" XDG_CONFIG_HOME="$1" XDG_CACHE_HOME="$1"
}
export -f isolate
one() {
  # Every test gets its own save directory.
  isolate "$run/user/$1"
  local log="$run/logs/$1.txt" mode=(--headless) code
  [ "$render" = 1 ] && mode=(--resolution 1152x648)
  "$engine" --path "$run/game" "${mode[@]}" --fixed-fps 60 --quit-after "$frames" --script "res://tests/$1.gd" > "$log" 2>&1
  code=$?
  if [ $code -ne 0 ] || grep -qE 'ERROR:|Assertion failed' "$log"; then echo "FAILED $1. See $log"; return 1; fi
  if grep -qE 'PASS|Bunny OK' "$log"; then echo "Passed $1"; else echo "No pass marker for $1. Check $log"; fi
}
export -f one
(isolate "$run/user/import"; exec "$engine" --headless --path "$run/game" --import > "$run/logs/import.txt" 2>&1)
if [ $? -ne 0 ] || grep -q 'ERROR:' "$run/logs/import.txt"; then echo "Import failed. See $run/logs/import.txt"; exit 1; fi
printf '%s\n' "${tests[@]}" | xargs -P "$jobs" -I{} bash -c 'one {}' || exit 1
