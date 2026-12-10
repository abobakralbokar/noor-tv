#!/bin/bash
# Kid lock: suspends the given apps (Android then shows "app not available" and refuses to open them, even after
# someone turns the app back on from Settings or the Play Store) and also disables them. Each one is logged so
# restore.sh in the backup folder undoes it. Never uninstalls.
# Why both: on a real TV a disabled YouTube was switched back on from the TV itself within two days; disabling
# alone is not a lock.
# Usage: tools/lock-apps.sh <tv-ip> <backup-folder> <package>...
set -e
IP="$1"; OUT="$2"; D="$IP:5555"
[ -n "$IP" ] && [ -f "$OUT/restore.sh" ] && [ $# -ge 3 ] || { echo "usage: $0 <tv-ip> <backup-folder-from-backup.sh> <package>..."; exit 1; }
shift 2
touch "$OUT/locked-by-us.txt" "$OUT/disabled-by-us.txt"
# Teach restore.sh to lift the lock too (once).
grep -q 'pm unsuspend' "$OUT/restore.sh" || cat >> "$OUT/restore.sh" <<R
# Lifts the kid lock (tools/lock-apps.sh).
while read -r p; do [ -n "\$p" ] && adb -s "$D" shell pm unsuspend --user 0 "\$p"; done < "$OUT/locked-by-us.txt"
R
for p in "$@"; do
  adb -s "$D" shell am force-stop "$p" >/dev/null 2>&1 || true
  if adb -s "$D" shell pm suspend --user 0 "$p" 2>&1 | grep -q "suspended state: true"; then
    grep -qx "$p" "$OUT/locked-by-us.txt" || echo "$p" >> "$OUT/locked-by-us.txt"
    if adb -s "$D" shell pm disable-user --user 0 "$p" 2>&1 | grep -q "disabled-user"; then
      grep -qx "$p" "$OUT/disabled-by-us.txt" || echo "$p" >> "$OUT/disabled-by-us.txt"
    fi
    echo "🔒 $p"
  else
    echo "⚠️ $p (not locked)"
  fi
done
ping -c 2 -t 3 "$IP" >/dev/null && echo "TV is answering" || echo "⛔ TV stopped answering - run $OUT/restore.sh"
