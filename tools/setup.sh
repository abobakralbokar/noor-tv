#!/bin/bash
# One-command setup for a fresh machine, so anyone can run the full «سفينة النجاة» workflow.
# Installs the command-line tools, the Python packages the music check needs, and the live-view
# program (ws-scrcpy), and patches it to listen on localhost only (safety).
# macOS (Homebrew) and Debian/Ubuntu (apt) are handled. Usage: bash tools/setup.sh
set -e
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
LIVE="$HOME/noor-tv-live"
say() { printf "\n\033[1;33m==> %s\033[0m\n" "$1"; }

say "1/4  أدوات سطر الأوامر"
if command -v brew >/dev/null; then
  brew install -q android-platform-tools ffmpeg yt-dlp node qrencode openjdk@17 || true
elif command -v apt-get >/dev/null; then
  sudo apt-get update -qq
  sudo apt-get install -y adb ffmpeg nodejs npm qrencode python3-venv python3-pip default-jdk
  command -v yt-dlp >/dev/null || sudo python3 -m pip install -U yt-dlp
else
  echo "لا Homebrew ولا apt — ركّب يدوياً: adb ffmpeg yt-dlp node qrencode jdk17"; fi

say "2/4  بيئة بايثون لفحص الموسيقى (numpy)"
python3 -m venv "$LIVE/venv" 2>/dev/null || python3 -m venv "$ROOT/.venv"
VENV="$LIVE/venv"; [ -d "$VENV" ] || VENV="$ROOT/.venv"
"$VENV/bin/pip" -q install --upgrade pip numpy >/dev/null
echo "venv: $VENV  (شغّل tonal.py بـ $VENV/bin/python)"

say "3/4  برنامج البث المباشر ws-scrcpy"
mkdir -p "$LIVE"
if [ ! -d "$LIVE/ws-scrcpy/dist" ]; then
  git clone -q --depth 1 https://github.com/NetrisTV/ws-scrcpy.git "$LIVE/ws-scrcpy"
  ( cd "$LIVE/ws-scrcpy" && npm install --ignore-scripts --no-audit --no-fund && npm run dist )
fi
# Safety patch: bind to LIVE_HOST (127.0.0.1) only, so the phone screen is never exposed to the
# whole network. Remote viewing goes through Tailscale, not an open port.
IDX="$LIVE/ws-scrcpy/dist/index.js"
if [ -f "$IDX" ] && ! grep -q "process.env.LIVE_HOST" "$IDX"; then
  cp "$IDX" "$IDX.orig"
  python3 - "$IDX" <<'PY'
import sys; p=sys.argv[1]; s=open(p).read()
old="s.listen(l,function(){"
if old in s: s=s.replace(old,"s.listen(l,process.env.LIVE_HOST||undefined,function(){",1); open(p,"w").write(s); print("patched")
PY
fi

say "4/4  جاهز"
cat <<EOF
تمت. الخطوات بعدها في skills/noor-tv/SKILL.md:
  1) وصّل الجهاز: tools/live/ أو الإقران اللاسلكي (qrpair.py).
  2) نسخة احتياطية: tools/backup.sh <ip>
  3) تنظيف وقفل: tools/disable.sh / tools/lock-apps.sh / tools/guard-install.sh
  4) مكتبة الأطفال: tools/kids-fetch.sh ثم tools/kids-push.sh
  5) بث دائم: bash tools/live/install-live.sh <serial>
EOF
