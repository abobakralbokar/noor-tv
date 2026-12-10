#!/bin/bash
# Copies the kids library to «سفينة النجاة» on the TV, in the order of list.txt, and removes from the TV anything
# no longer in the list. The library folder is the one kids-fetch.sh filled (<section>/<id>.mp4 .jpg .txt).
# Usage: tools/kids-push.sh <tv-ip> <library-folder>
IP="$1"; LIB="$2"; D="$IP:5555"; PKG=app.noortv.kids
DEST=/sdcard/Android/data/$PKG/files
[ -n "$IP" ] && [ -f "$LIB/list.txt" ] || { echo "usage: $0 <tv-ip> <library-folder-with-list.txt>"; exit 1; }
# The app makes its own folder on first start; open and close it once so the folder belongs to the app.
adb -s "$D" shell -n "[ -d $DEST ]" </dev/null || { adb -s "$D" shell -n am start -n $PKG/.MainActivity </dev/null >/dev/null; sleep 3; adb -s "$D" shell -n input keyevent KEYCODE_BACK </dev/null; }
n=0; keep=""
while IFS='|' read -r sec id; do
  case "$sec" in ''|'#'*) continue;; esac
  n=$((n+1)); keep="$keep $sec/$id"
  [ -f "$LIB/$sec/$id.mp4" ] || { echo "⚠️ not downloaded: $sec $id"; continue; }
  adb -s "$D" shell -n "mkdir -p '$DEST/$sec'" </dev/null
  # Moved to another section in list.txt: move it on the TV instead of copying it again.
  adb -s "$D" shell -n "[ -f '$DEST/$sec/$id.mp4' ] || for f in $DEST/*/$id.*; do [ -f \"\$f\" ] && mv \"\$f\" '$DEST/$sec/'; done" </dev/null
  if [ "$(adb -s "$D" shell -n "stat -c %s '$DEST/$sec/$id.mp4' 2>/dev/null" </dev/null | tr -d '\r')" != "$(stat -f %z "$LIB/$sec/$id.mp4")" ]; then
    for ext in mp4 jpg txt; do [ -f "$LIB/$sec/$id.$ext" ] && adb -s "$D" push "$LIB/$sec/$id.$ext" "$DEST/$sec/" </dev/null >/dev/null; done
    echo "↑ $sec $(cat "$LIB/$sec/$id.txt" 2>/dev/null)"
  fi
  adb -s "$D" shell -n "echo $n > '$DEST/$sec/$id.n'" </dev/null
done < "$LIB/list.txt"
# Remove what is on the TV but no longer in the list.
adb -s "$D" shell -n "cd $DEST && find . -name '*.mp4'" </dev/null | tr -d '\r' | sed 's|^\./||; s|\.mp4$||' | while read -r f; do
  case " $keep " in *" $f "*) ;; *) adb -s "$D" shell -n "rm -f '$DEST/$f'.*" </dev/null; echo "✗ removed $f";; esac
done
adb -s "$D" shell -n "find $DEST -mindepth 1 -type d -empty -delete" </dev/null
adb -s "$D" shell -n "du -sh $DEST; df -h /data | tail -1" </dev/null
