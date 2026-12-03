#!/usr/bin/env bash
# Runs one harness scenario (tools/harness/README.md).
#   tools/harness/run.sh <scenario>                 headless: logic checks only
#   tools/harness/run.sh <scenario> --rendered      opens a window and saves screenshots
#   tools/harness/run.sh <scenario> --out <dir>     output directory (default tools/harness/out/<scenario>)
#   tools/harness/run.sh <scenario> --timeout <s>   fail a run still going after <s> seconds
#                                                   (default: the driver's, 300)
#   tools/harness/run.sh <scenario> --audible       let a rendered run play its sounds; without it
#                                                   every run uses the engine's Dummy audio driver,
#                                                   so nothing reaches the speakers (the harness
#                                                   observes plays through main.audio, not the device)
#   tools/harness/run.sh <scenario> --rendered --show
#                                                   keep the window open and on top, not minimised
#   tools/harness/run.sh <scenario> --rendered --keep-focus
#                                                   let Godot keep the keyboard focus it takes (below)
# The save file is <out>/base.json, never user://base.json, and --no-cheats keeps a debug
# build's dev cheats off (main.gd), so every scenario runs on the real numbers. The output
# directory is emptied first, so every run starts from a new base. Exits non-zero when a
# check fails or Godot logs a script error.
#
# A rendered run's window is minimised as it opens (the driver's --hide-window) and the driver
# draws every frame itself while the window cannot be drawn, so screenshots do not need it seen;
# --show keeps it open and on top instead. Rendered runs take turns on a machine: each holds a
# lock directory under ${TMPDIR:-/tmp} (mkdir is atomic), waiting up to LOCK_WAIT seconds for it
# and taking over one older than LOCK_STALE seconds, left by a run that died. Headless runs take
# no lock. A rendered run fails when any screenshot is byte-identical to an earlier one: frames
# stopped being drawn. A shot the scenario took with screenshot(name, true) is logged
# "(may repeat)" and exempt, for one meant to show that nothing changed.
#
# Godot makes itself the frontmost app at launch and again during a run, taking the keyboard
# from whatever the person at the machine is using. On macOS a rendered run hands it back: a
# watcher samples the frontmost app (lsappinfo) every 0.1 s and, whenever it is this run's
# Godot, activates the app that was frontmost before (the one at the run's start, or one the
# person brought to the front since), by pid, never a Godot, and never relaunching one that has
# quit. --keep-focus turns it off, for a person who wants to watch the window and use it;
# elsewhere it does nothing.
set -uo pipefail

LOCK_DIR="${TMPDIR:-/tmp}/space-game-harness-rendered.lock"
LOCK_WAIT=1200
LOCK_POLL=2
LOCK_STALE=900

cd "$(dirname "$0")/../.."
if [ -z "${GODOT:-}" ]; then
  if command -v godot >/dev/null 2>&1; then GODOT=godot
  else GODOT=/Applications/Godot.app/Contents/MacOS/Godot; fi
fi
if ! command -v "$GODOT" >/dev/null 2>&1 && [ ! -x "$GODOT" ]; then
  echo "Godot not found. Install Godot 4.7 and set GODOT=/path/to/godot" >&2
  exit 2
fi

scenario=""
mode="--headless"
audio="--audio-driver"
audio_driver="Dummy"
out=""
timeout=()
keep_focus=0
show=0
while [ $# -gt 0 ]; do
  case "$1" in
    --rendered) mode="" ;;
    --headless) mode="--headless" ;;
    --out) out="$2"; shift ;;
    --timeout) timeout=("--timeout=$2"); shift ;;
    --audible) audio_driver="" ;;
    --keep-focus) keep_focus=1 ;;
    --show) show=1 ;;
    -*) echo "unknown option $1" >&2; exit 2 ;;
    *) scenario="$1" ;;
  esac
  shift
done
if [ -z "$scenario" ]; then
  echo "usage: tools/harness/run.sh <scenario> [--rendered] [--show] [--keep-focus] [--audible] [--out <dir>] [--timeout <s>]" >&2
  echo "scenarios:" >&2
  ls tools/harness/scenarios/*.gd 2>/dev/null | sed 's#.*/##; s#\.gd$##; s#^#  #' >&2
  exit 2
fi
if [ ! -f "tools/harness/scenarios/$scenario.gd" ]; then
  echo "no scenario tools/harness/scenarios/$scenario.gd" >&2
  exit 2
fi
if [ -z "$out" ]; then out="tools/harness/out/$scenario"; fi
rm -rf "$out"
mkdir -p "$out"
out="$(cd "$out" && pwd)"

# The driver needs class_name scripts (HarnessScenario, the game's classes) registered.
"$GODOT" --headless --path . --import >/dev/null 2>&1

GODOT_BUNDLE="org.godotengine.godot"

release_lock() {
  rm -f "$LOCK_DIR/owner"
  rmdir "$LOCK_DIR" 2>/dev/null
}

# The frontmost app's pid, type and bundle id, "<pid> <type> <bundle id>" (lsappinfo needs no
# permission). A menu bar or system agent's type is UIElement; an app with windows, Foreground.
front_app() {
  local info
  info="$(lsappinfo info -only pid -only ApplicationType -only bundleid "$(lsappinfo front)" 2>/dev/null)"
  echo "$(sed -n 's/^"pid"=\([0-9]*\).*/\1/p' <<<"$info")" \
    "$(sed -n 's/^"ApplicationType"="\(.*\)"$/\1/p' <<<"$info")" \
    "$(sed -n 's/^"CFBundleIdentifier"="\(.*\)"$/\1/p' <<<"$info")"
}

# Activates the running app with pid $1 (NSRunningApplication, through osascript's Objective-C
# bridge: no Apple Events, so no permission). An app that has quit since is not relaunched.
activate_pid() {
  osascript -l JavaScript -e "ObjC.import('AppKit');
    var app = \$.NSRunningApplication.runningApplicationWithProcessIdentifier($1);
    app.isNil() || app.activateWithOptions(0)" >/dev/null 2>&1
}

# Hands focus back while Godot (pid $1) runs: whenever it is the frontmost app, the app to return
# to (pid $2, frontmost when the run started) is activated again; an app the person brings to the
# front during the run becomes the one to return to. Apps are told apart by pid; only an app with
# windows is one to return to (not the menu bar or a system agent), and never a Godot, this run's
# or another (the coordinator's, another lane's).
watch_focus() {
  local godot_pid=$1 back=$2 pid type bundle
  while kill -0 "$godot_pid" 2>/dev/null; do
    read -r pid type bundle <<<"$(front_app)"
    if [ "$pid" = "$godot_pid" ]; then
      if [ -n "$back" ]; then activate_pid "$back"; fi
    elif [ "$type" = Foreground ] && [ "$bundle" != "$GODOT_BUNDLE" ]; then
      back="$pid"
    fi
    sleep 0.1
  done
}

# On any exit (a failure, an interrupt): Godot and the focus watcher stopped, Godot's output file
# removed, the lock released.
godot_pid=""
watcher=""
locked=0
godot_output=""
clean_up() {
  if [ -n "$watcher" ]; then kill "$watcher" 2>/dev/null; fi
  if [ -n "$godot_pid" ]; then kill "$godot_pid" 2>/dev/null; fi
  if [ -n "$godot_output" ]; then rm -f "$godot_output"; fi
  if [ $locked -eq 1 ]; then release_lock; fi
}
trap clean_up EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

window=()
hide=()
if [ -z "$mode" ]; then
  if [ $show -eq 1 ]; then window=(--always-on-top); else hide=(--hide-window); fi
  waited=0
  until mkdir "$LOCK_DIR" 2>/dev/null; do
    # A lock that vanished between mkdir and stat is not stale: the next try takes it.
    if taken="$(stat -c %Y "$LOCK_DIR" 2>/dev/null || stat -f %m "$LOCK_DIR" 2>/dev/null)" \
        && [ $(( $(date +%s) - taken )) -gt $LOCK_STALE ]; then
      echo "harness: taking over a stale rendered-run lock ($LOCK_DIR)" >&2
      release_lock
      continue
    fi
    if [ $waited -ge $LOCK_WAIT ]; then
      echo "FAILED: another rendered run held $LOCK_DIR for ${LOCK_WAIT}s" >&2
      exit 2
    fi
    if [ $((waited % 30)) -eq 0 ]; then
      echo "harness: waiting for another rendered run to finish ($LOCK_DIR: $(cat "$LOCK_DIR/owner" 2>/dev/null))" >&2
    fi
    sleep $LOCK_POLL
    waited=$((waited + LOCK_POLL))
  done
  locked=1
  echo "$$ $(pwd) $scenario" > "$LOCK_DIR/owner"
fi

if [ -n "$audio_driver" ]; then audio_args=("$audio" "$audio_driver"); else audio_args=(); fi
# Hand-back, rendered runs on macOS only: Godot activates itself at launch and again later, and
# takes the keyboard from whatever the person is using.
hand_back=0
back=""
if [ -z "$mode" ] && [ $keep_focus -eq 0 ] && [ "$(uname)" = Darwin ] && command -v lsappinfo >/dev/null 2>&1; then
  hand_back=1
  read -r back type bundle <<<"$(front_app)"
  if [ "$type" != Foreground ] || [ "$bundle" = "$GODOT_BUNDLE" ]; then back=""; fi
fi
godot_output="$(mktemp "${TMPDIR:-/tmp}/space-game-harness.XXXXXX")"
"$GODOT" $mode ${window[@]+"${window[@]}"} ${audio_args[@]+"${audio_args[@]}"} --path . -s res://tools/harness/driver.gd -- \
  "--scenario=$scenario" "--out=$out" "--save-path=$out/base.json" --no-cheats ${timeout[@]+"${timeout[@]}"} \
  ${hide[@]+"${hide[@]}"} \
  >"$godot_output" 2>&1 &
godot_pid=$!
if [ $hand_back -eq 1 ]; then
  watch_focus "$godot_pid" "$back" &
  watcher=$!
fi
wait "$godot_pid"
status=$?
godot_pid=""
if [ -n "$watcher" ]; then wait "$watcher" 2>/dev/null; watcher=""; fi
output="$(cat "$godot_output")"
rm -f "$godot_output"
godot_output=""
echo "$output"
if grep -qE "SCRIPT ERROR|Parse Error|Failed to load script" <<<"$output"; then
  echo "FAILED: Godot reported script errors (see above)." >&2
  exit 1
fi
if [ -z "$mode" ]; then
  # Every shot against every earlier one: cksum first, cmp to confirm a match.
  shots=("$out"/*.png)
  sums=()
  repeated=0
  if [ -e "${shots[0]}" ]; then
    for i in "${!shots[@]}"; do
      sums[$i]="$(cksum < "${shots[$i]}")"
      name="$(basename "${shots[$i]}")"
      if grep -F "screenshot $name " "$out/log.txt" | grep -qF "(may repeat)"; then
        continue
      fi
      for ((j = 0; j < i; j++)); do
        if [ "${sums[$j]}" = "${sums[$i]}" ] && cmp -s "${shots[$j]}" "${shots[$i]}"; then
          echo "FAILED: $name is identical to $(basename "${shots[$j]}"); frames stopped being drawn." >&2
          repeated=1
          break
        fi
      done
    done
  fi
  if [ $repeated -eq 1 ]; then
    exit 1
  fi
fi
echo "output in $out"
exit $status
