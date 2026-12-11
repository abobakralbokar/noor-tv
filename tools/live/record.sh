#!/bin/bash
# Records a device's screen ONLY while it is awake (screen on), into dated mp4 files on the Mac.
# No window, no sound of its own — pure background capture. Each awake period becomes one clip:
#   <out>/<label>/YYYY-MM-DD/HH-MM-SS.mp4
# When the screen turns off or the device drops, the current clip is closed and saved.
# Reconnects on its own (prefers the Tailscale IP so it works on any network).
# Usage: tools/live/record.sh <device-serial-or-ip:port> [label] [out-dir]
#   examples:
#     tools/live/record.sh 100.110.50.106:5555 phone
#     tools/live/record.sh 3XSYD24906200435 tablet ~/noor-tv-recordings
set -u
DEV="${1:?usage: record.sh <serial|ip:port> [label] [out-dir]}"
LABEL="${2:-device}"
OUT="${3:-$HOME/noor-tv-recordings}/$LABEL"
ADB=/opt/homebrew/bin/adb
SCRCPY=/opt/homebrew/bin/scrcpy
mkdir -p "$OUT"
LOG="$OUT/record.log"
log(){ echo "$(date '+%F %T') $*" >> "$LOG"; }

connected(){ [ "$($ADB -s "$DEV" get-state 2>/dev/null)" = device ]; }
screen_on(){ $ADB -s "$DEV" shell "dumpsys power 2>/dev/null | grep -m1 'mWakefulness='" </dev/null 2>/dev/null | grep -q "Awake"; }

log "recorder started for $DEV ($LABEL) -> $OUT"
while true; do
  if ! connected; then $ADB connect "$DEV" >/dev/null 2>&1; sleep 5; continue; fi
  if screen_on; then
    day="$OUT/$(date +%F)"; mkdir -p "$day"
    file="$day/$(date +%H-%M-%S).mp4"
    log "screen ON -> recording $file"
    # Record with no window/playback; stops when screen turns off (we kill it) or device drops.
    "$SCRCPY" -s "$DEV" --no-window --no-audio --max-fps=10 --video-bit-rate=2M \
      --record "$file" >/dev/null 2>>"$LOG" &
    pid=$!
    # Keep recording while awake and connected; otherwise stop and save.
    while kill -0 "$pid" 2>/dev/null; do
      if ! connected || ! screen_on; then
        $ADB -s "$DEV" shell "" </dev/null >/dev/null 2>&1   # nudge
        kill -INT "$pid" 2>/dev/null; wait "$pid" 2>/dev/null; break
      fi
      sleep 5
    done
    log "saved $file ($(du -h "$file" 2>/dev/null | cut -f1))"
  else
    sleep 10
  fi
done
