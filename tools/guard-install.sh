#!/bin/bash
# Installs the kid-lock guard as a launchd agent on this Mac (runs tools/guard.sh every 3 minutes while
# the Mac is on). restore.sh in the backup folder is taught to remove it.
# Usage: tools/guard-install.sh <device-ip> <backup-folder> [name]
# name: give each extra device its own (phone, tablet...) so the guards do not replace each other. The TV uses none.
set -e
IP="$1"; OUT="$(cd "$2" && pwd)"; NAME="$3"
[ -n "$IP" ] && [ -f "$OUT/restore.sh" ] || { echo "usage: $0 <device-ip> <backup-folder> [name]"; exit 1; }
GUARD="$(cd "$(dirname "$0")" && pwd)/guard.sh"
chmod +x "$GUARD"
LABEL=com.noortv.guard${NAME:+.$NAME}
PLIST="$HOME/Library/LaunchAgents/$LABEL.plist"
mkdir -p "$HOME/Library/LaunchAgents"
cat > "$PLIST" <<P
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>Label</key><string>$LABEL</string>
  <key>ProgramArguments</key><array><string>/bin/bash</string><string>$GUARD</string><string>$IP</string><string>$OUT</string></array>
  <key>StartInterval</key><integer>180</integer>
  <key>RunAtLoad</key><true/>
  <key>StandardErrorPath</key><string>$OUT/guard.err</string>
</dict></plist>
P
launchctl bootout "gui/$(id -u)/$LABEL" 2>/dev/null || true
launchctl bootstrap "gui/$(id -u)" "$PLIST"
# Put the removal right after the shebang so the guard is gone before anything is unlocked.
if ! grep -q "$LABEL" "$OUT/restore.sh"; then
  { head -n 1 "$OUT/restore.sh"
    echo "# Removes the kid-lock guard first, or it would lock everything again (tools/guard-install.sh)."
    echo "launchctl bootout \"gui/\$(id -u)/$LABEL\" 2>/dev/null; rm -f \"$PLIST\""
    tail -n +2 "$OUT/restore.sh"; } > "$OUT/restore.sh.new" && mv "$OUT/restore.sh.new" "$OUT/restore.sh"
  chmod +x "$OUT/restore.sh"
fi
echo "guard installed: every 3 min -> $OUT/guard.log"
