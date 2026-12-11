#!/bin/bash
# Installs a background screen-recorder service (launchd) for one device, so its screen is captured
# into dated mp4 files whenever it is awake — no action needed from the user.
# Undo: bash install-recorder.sh remove <label>
# Usage: bash install-recorder.sh <device-serial-or-ip:port> <label> [out-dir]
set -e
LA="$HOME/Library/LaunchAgents"; U="gui/$(id -u)"
REC="$(cd "$(dirname "$0")" && pwd)/record.sh"
if [ "$1" = remove ]; then
  launchctl bootout "$U/com.noortv.record.${2:?label}" 2>/dev/null || true
  rm -f "$LA/com.noortv.record.$2.plist"; echo "removed recorder: $2"; exit 0
fi
DEV="${1:?device}"; LABEL="${2:?label}"; OUT="${3:-$HOME/noor-tv-recordings}"
chmod +x "$REC"; mkdir -p "$LA"
P="$LA/com.noortv.record.$LABEL.plist"
cat > "$P" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>Label</key><string>com.noortv.record.$LABEL</string>
  <key>ProgramArguments</key><array>
    <string>/bin/bash</string><string>$REC</string><string>$DEV</string><string>$LABEL</string><string>$OUT</string>
  </array>
  <key>EnvironmentVariables</key><dict><key>PATH</key><string>/opt/homebrew/bin:/usr/bin:/bin</string></dict>
  <key>RunAtLoad</key><true/><key>KeepAlive</key><true/>
  <key>StandardErrorPath</key><string>$OUT/$LABEL/service.err</string>
</dict></plist>
PLIST
launchctl bootout "$U/com.noortv.record.$LABEL" 2>/dev/null || true
launchctl bootstrap "$U" "$P"
echo "recorder installed: $LABEL -> $OUT/$LABEL  (records only while the screen is on)"
