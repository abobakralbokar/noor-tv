# Keeps an Android phone connected to adb so the live view (ws-scrcpy) always sees it.
# Run by launchd every minute (install-live.sh). If the phone is not connected, it finds it through
# wireless debugging (mDNS _adb-tls-connect, works after a reboot on a network marked "always allow"),
# connects, and switches it to the fixed port 5555 so the guard can use it too.
# Usage: python3 keep-phone.py <device-serial-prefix e.g. R5CW3174DHH>
import subprocess, re, time, os, pty, select, sys
ADB = "/opt/homebrew/bin/adb"
SERIAL = sys.argv[1]
LOG = os.path.expanduser("~/noor-tv-live/keep-phone.log")

def log(s):
    with open(LOG, "a") as f: f.write(time.strftime("%F %T ") + s + "\n")

def adb(*a, t=20):
    try: return subprocess.run([ADB, *a], capture_output=True, text=True, timeout=t).stdout
    except Exception as e: return str(e)

def spawn(a):
    m, s = pty.openpty()
    p = subprocess.Popen(a, stdout=s, stderr=s, stdin=subprocess.DEVNULL); os.close(s); return p, m

def read(m, t):
    buf, end = "", time.time() + t
    while time.time() < end:
        r, _, _ = select.select([m], [], [], 0.3)
        if r:
            try: buf += os.read(m, 4096).decode(errors="ignore")
            except OSError: break
    return buf

# Preferred stable address: the phone's Tailscale IP (works on ANY network). Then the last LAN address.
# Tailscale IP is stable across Wi-Fi / mobile data, so it is tried first.
TS = os.path.expanduser(f"~/noor-tv-live/.tailscale-ip-{SERIAL}")
LAST = os.path.expanduser(f"~/noor-tv-live/.last-ip-{SERIAL}")
cands = []
for f in (TS, LAST):
    if os.path.exists(f):
        v = open(f).read().strip()
        if v and v not in cands: cands.append(v)
for ip in cands:
    if adb("-s", f"{ip}:5555", "get-state").strip() == "device":
        sys.exit(0)
    if "connected" in adb("connect", f"{ip}:5555", t=8) and \
       adb("-s", f"{ip}:5555", "get-state").strip() == "device":
        sys.exit(0)

p, m = spawn(["dns-sd", "-B", "_adb-tls-connect._tcp", "local."]); out = read(m, 4); p.kill()
names = [n for n in set(re.findall(r"_adb-tls-connect\._tcp\.\s+(\S+)", out)) if SERIAL in n]
if not names:
    sys.exit(0)  # phone away, off, or wireless debugging off
q, qm = spawn(["dns-sd", "-L", names[0], "_adb-tls-connect._tcp", "local."]); o = read(qm, 3); q.kill()
k = re.search(r"can be reached at (\S+?)\.?:(\d+)", o)
if not k: sys.exit(0)
g, gm = spawn(["dns-sd", "-G", "v4", k.group(1)]); o2 = read(gm, 3); g.kill()
k2 = re.search(r"Add.*?(\d+\.\d+\.\d+\.\d+)", o2)
if not k2: sys.exit(0)
ip, port = k2.group(1), k.group(2)
r = adb("connect", f"{ip}:{port}")
if "connected" not in r:
    log(f"connect {ip}:{port} failed: {r.strip()}"); sys.exit(0)
adb("-s", f"{ip}:{port}", "tcpip", "5555"); time.sleep(4)
log(f"reconnected {ip}:{port} -> {adb('connect', f'{ip}:5555').strip()}")
open(LAST, "w").write(ip)
