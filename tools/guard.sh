#!/bin/bash
# Kid-lock guard: re-applies the lock whenever someone undoes it on the TV.
# Every app in locked-by-us.txt must stay suspended, every app in guard-disable.txt must stay disabled.
# Run by launchd every few minutes (tools/guard-install.sh). Only sends pm/am commands, never key presses.
# Pause it by creating <backup-folder>/guard-off. Log: <backup-folder>/guard.log
# Usage: tools/guard.sh <tv-ip> <backup-folder>
IP="$1"; OUT="$2"; D="$IP:5555"
ADB=/opt/homebrew/bin/adb
# macOS blocks local-network access for an adb server that launchd starts ("No route to host"). So the guard
# must reuse a server started from a normal session and never kill it. If it can't reach the TV, it logs
# "TV reachable but adb not ready": restart the server once from Terminal (adb kill-server, then adb connect <ip>:5555)
# or allow adb under System Settings > Privacy & Security > Local Network.
[ -n "$IP" ] && [ -d "$OUT" ] || { echo "usage: $0 <tv-ip> <backup-folder>"; exit 1; }
[ -f "$OUT/guard-off" ] && exit 0
LOG="$OUT/guard.log"
log() { echo "$(date '+%F %T') $*" >> "$LOG"; }

# TV off or away: nothing to do.
nc -z -G 3 "$IP" 5555 >/dev/null 2>&1 || exit 0
$ADB connect "$D" >/dev/null 2>&1
[ "$($ADB -s "$D" get-state 2>/dev/null)" = device ] || { $ADB disconnect "$D" >/dev/null 2>&1; $ADB connect "$D" >/dev/null 2>&1; }
[ "$($ADB -s "$D" get-state 2>/dev/null)" = device ] || { log "TV reachable but adb not ready"; exit 0; }

# The home screen app is a normal app, so anyone can uninstall it from Settings. With the stock launcher
# disabled, the TV is then left on a black screen. Put it back if it is gone (<backup-folder>/launcher.apk).
if [ -f "$OUT/launcher.apk" ] && ! $ADB -s "$D" shell -n pm list packages </dev/null 2>/dev/null | grep -qx "package:com.gathin.tvhome"; then
  $ADB -s "$D" install -r "$OUT/launcher.apk" >/dev/null 2>&1 && \
  $ADB -s "$D" shell -n cmd package set-home-activity com.gathin.tvhome/.MainActivity </dev/null >/dev/null 2>&1
  log "home screen app was missing (black screen) - reinstalled it"
fi

state() { $ADB -s "$D" shell -n dumpsys package "$1" </dev/null 2>/dev/null | grep -m1 "User 0:"; }

if [ -f "$OUT/locked-by-us.txt" ]; then
  while read -r p; do
    [ -n "$p" ] || continue
    s=$(state "$p"); [ -n "$s" ] || continue
    if echo "$s" | grep -q "suspended=false"; then
      $ADB -s "$D" shell -n am force-stop "$p" </dev/null >/dev/null 2>&1
      $ADB -s "$D" shell -n pm suspend --user 0 "$p" </dev/null >/dev/null 2>&1
      $ADB -s "$D" shell -n pm disable-user --user 0 "$p" </dev/null >/dev/null 2>&1
      log "relocked $p (someone undid it)"
    elif ! echo "$s" | grep -qE "enabled=[23]"; then
      $ADB -s "$D" shell -n pm disable-user --user 0 "$p" </dev/null >/dev/null 2>&1
      log "re-disabled $p (still suspended)"
    fi
  done < "$OUT/locked-by-us.txt"
fi

if [ -f "$OUT/guard-disable.txt" ]; then
  while read -r p; do
    [ -n "$p" ] || continue
    s=$(state "$p"); [ -n "$s" ] || continue
    if ! echo "$s" | grep -qE "enabled=[23]"; then
      $ADB -s "$D" shell -n am force-stop "$p" </dev/null >/dev/null 2>&1
      $ADB -s "$D" shell -n pm disable-user --user 0 "$p" </dev/null >/dev/null 2>&1
      log "re-disabled $p (someone turned it back on)"
    fi
  done < "$OUT/guard-disable.txt"
fi
exit 0
