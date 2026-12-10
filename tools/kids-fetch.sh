#!/bin/bash
# Downloads every video in list.txt at 360p, re-encoded small, into <section>/<id>.mp4 + <id>.jpg + <id>.txt (title).
# Usage: tools/kids-fetch.sh <library-folder-with-list.txt>
cd "${1:?library folder}"
grep -v '^#' list.txt | while IFS='|' read -r sec id; do
  [ -n "$id" ] || continue; mkdir -p "$sec"; [ -f "$sec/$id.mp4" ] && continue
  yt-dlp -q --no-warnings --no-playlist -f "bv*[height<=360][vcodec^=avc1]+ba[ext=m4a]/b[height<=360]" --merge-output-format mp4 \
    --write-thumbnail --convert-thumbnails jpg -o "$sec/$id.%(ext)s" --print-to-file "%(title)s" "$sec/$id.txt" "https://youtu.be/$id" </dev/null \
    && echo "ok $sec $id" || { echo "FAIL $sec $id"; continue; }
  # The TV has little room: shrink to ~250 kbps (360p cartoons still look the same on the TV).
  ffmpeg -nostdin -v error -y -i "$sec/$id.mp4" -c:v libx264 -preset medium -crf 30 -vf "scale=-2:'min(360,ih)'" \
    -c:a aac -ac 1 -b:a 48k -movflags +faststart "$sec/$id.small.mp4" && mv "$sec/$id.small.mp4" "$sec/$id.mp4"
done
du -sh .
