#!/bin/bash
# Makes the live view permanent on this Mac (launchd):
#   com.noortv.live       ws-scrcpy on port 8000, restarted if it stops, started at login
#   com.noortv.keepphone  every minute, reconnects the phone if it dropped (keep-phone.py)
# Undo: bash install-live.sh remove
# Safety: ws-scrcpy listens on every network (even a public IPv6) by default, which would let anyone who reaches
# the Mac watch and control the phone. dist/index.js is patched to listen on LIVE_HOST (127.0.0.1) only
# (s.listen(l,process.env.LIVE_HOST||undefined,...); original kept as index.js.orig). Remote viewing goes
# through Tailscale: tailscale serve --bg --tcp=8000 tcp://127.0.0.1:8000
# Usage: bash install-live.sh <phone-serial e.g. R5CW3174DHH>
set -e
D="$HOME/noor-tv-live"; LA="$HOME/Library/LaunchAgents"; U="gui/$(id -u)"
NODE="$(command -v node || echo /opt/homebrew/bin/node)"
unload() { launchctl bootout "$U/$1" 2>/dev/null || true; rm -f "$LA/$1.plist"; }
if [ "$1" = remove ]; then unload com.noortv.live; unload com.noortv.keepphone; echo "removed"; exit 0; fi
SERIAL="${1:?phone serial}"
mkdir -p "$LA"
cat > "$LA/com.noortv.live.plist" <<P
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>Label</key><string>com.noortv.live</string>
  <key>ProgramArguments</key><array><string>$NODE</string><string>index.js</string></array>
  <key>WorkingDirectory</key><string>$D/ws-scrcpy/dist</string>
  <key>EnvironmentVariables</key><dict><key>PATH</key><string>/opt/homebrew/bin:/usr/bin:/bin</string><key>LIVE_HOST</key><string>127.0.0.1</string></dict>
  <key>RunAtLoad</key><true/><key>KeepAlive</key><true/>
  <key>StandardOutPath</key><string>$D/live.log</string><key>StandardErrorPath</key><string>$D/live.log</string>
</dict></plist>
P
cat > "$LA/com.noortv.keepphone.plist" <<P
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>Label</key><string>com.noortv.keepphone</string>
  <key>ProgramArguments</key><array><string>/usr/bin/python3</string><string>-I</string><string>$D/keep-phone.py</string><string>$SERIAL</string></array>
  <key>StartInterval</key><integer>60</integer><key>RunAtLoad</key><true/>
  <key>StandardErrorPath</key><string>$D/keep-phone.err</string>
</dict></plist>
P
for l in com.noortv.live com.noortv.keepphone; do launchctl bootout "$U/$l" 2>/dev/null || true; launchctl bootstrap "$U" "$LA/$l.plist"; done
echo "installed: http://localhost:8000"
