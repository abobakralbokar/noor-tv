#!/bin/bash
# Records a device's screen ONLY while it is awake (screen on), into dated mp4 files on the Mac.
# No window, no sound — pure background capture. Each awake period becomes one clip:
#   <out>/<label>/YYYY-MM-DD/HH-MM-SS.mp4
# Never hangs: it checks reachability (nc) before any adb call, and every adb call has a timeout.
# Prefers reaching the device over its current address; reconnects on its own.
# Usage: tools/live/record.sh <ip:port> [label] [out-dir]
set -u
DEV="${1:?usage: record.sh <ip:port> [label] [out-dir]}"
LABEL="${2:-device}"
OUT="${3:-$HOME/noor-tv-recordings}/$LABEL"
ADB=/opt/homebrew/bin/adb
SCRCPY=/opt/homebrew/bin/scrcpy
IP="${DEV%%:*}"; PORT="${DEV##*:}"; [ "$PORT" = "$DEV" ] && PORT=5555
mkdir -p "$OUT"; LOG="$OUT/record.log"
log(){ echo "$(date '+%F %T') $*" >> "$LOG"; }
# run a command with a timeout (macOS has no `timeout`)
to(){ local t=$1; shift; perl -e 'alarm shift; exec @ARGV' "$t" "$@"; }

reachable(){ nc -z -G 2 "$IP" "$PORT" >/dev/null 2>&1; }
ready(){ [ "$(to 6 $ADB -s "$DEV" get-state 2>/dev/null)" = device ]; }
screen_on(){ to 6 $ADB -s "$DEV" shell "dumpsys power 2>/dev/null | grep -m1 mWakefulness=" </dev/null 2>/dev/null | grep -q Awake; }

log "recorder started for $DEV ($LABEL)"
while true; do
  if ! reachable; then sleep 8; continue; fi          # device asleep/away -> wait, never hang
  ready || { to 10 $ADB connect "$DEV" >/dev/null 2>&1; sleep 2; }
  ready || { sleep 5; continue; }
  if screen_on; then
    day="$OUT/$(date +%F)"; mkdir -p "$day"; file="$day/$(date +%H-%M-%S).mp4"
    log "screen ON -> recording $file"
    "$SCRCPY" -s "$DEV" --no-window --no-audio --max-fps=10 --video-bit-rate=2M \
      --record "$file" >/dev/null 2>>"$LOG" &
    pid=$!
    while kill -0 "$pid" 2>/dev/null; do
      if ! reachable || ! screen_on; then kill -INT "$pid" 2>/dev/null; wait "$pid" 2>/dev/null; break; fi
      sleep 4
    done
    log "saved $file ($(du -h "$file" 2>/dev/null | cut -f1))"
  else
    sleep 8
  fi
done
