#!/bin/bash
# Builds a one-page client handover report (HTML, agency identity) from a device's backup folder.
# Reads props.txt (model, Android), disabled-by-us.txt / locked-by-us.txt (what we turned off/locked),
# and the kids library folders if the device has them. Writes <backup-folder>/تقرير-التسليم.html.
# Usage: tools/client-report.sh <backup-folder> ["اسم العميل"] ["اسم الجهاز"]
set -e
OUT="${1:?usage: client-report.sh <backup-folder> [client-name] [device-name]}"
CLIENT="${2:-العميل}"; DEVICE="${3:-الجهاز}"
[ -d "$OUT" ] || { echo "no such folder: $OUT"; exit 1; }
export OUT CLIENT DEVICE
python3 - <<'PY'
import os, re, datetime
OUT=os.environ["OUT"]; CLIENT=os.environ["CLIENT"]; DEVICE=os.environ["DEVICE"]
def read(f):
    p=os.path.join(OUT,f)
    return open(p,encoding="utf-8",errors="ignore").read() if os.path.exists(p) else ""
props=read("props.txt")
def prop(k):
    m=re.search(r"\["+re.escape(k)+r"\]: \[(.*?)\]",props); return m.group(1) if m else ""
model=prop("ro.product.model") or prop("ro.product.vendor.model") or "—"
android=prop("ro.build.version.release") or "—"
locked=[l.strip() for l in read("locked-by-us.txt").splitlines() if l.strip()]
disabled=[l.strip() for l in read("disabled-by-us.txt").splitlines() if l.strip()]
apps=sorted(set(locked)|set(disabled))
NAMES=[("youtube","يوتيوب"),("vending","متجر Google Play"),("samsungapps","متجر Galaxy"),
 ("homwee.store","متجر التلفزيون"),("fortnite","لعبة Fortnite"),("roblox","لعبة Roblox"),
 ("stealth","لعبة"),("game","ألعاب"),("tiktok","تيك توك"),("snap","سناب شات"),
 ("instagram","انستقرام"),("facebook","فيسبوك"),("chrome","متصفح كروم"),("sbrowser","متصفح سامسونج"),
 ("netflix","نتفلكس"),("shahid","شاهد"),("disney","ديزني")]
def friendly(p):
    for k,n in NAMES:
        if k in p: return n
    return p.split(".")[-1]
locked_names=[]
for p in apps:
    n=friendly(p)
    if n not in locked_names: locked_names.append(n)
# kids library sections (folders that start with two digits) if a kids list was pushed
sections=[]
total=0
# count from any kids list copied beside the backup, else leave empty
kl=os.path.expanduser("~/noor-tv-media/kids/list.txt")
if os.path.exists(kl):
    secs={}
    for line in open(kl,encoding="utf-8"):
        line=line.strip()
        if not line or line.startswith("#") or "|" not in line: continue
        sec=line.split("|")[0]; total+=1
        name=re.sub(r"^\d+\s*","",sec); secs[name]=secs.get(name,0)+1
    sections=[(k,v) for k,v in secs.items()]
date=datetime.date.today().strftime("%Y/%m/%d")
def rows(items):
    return "".join(f"<li>{x}</li>" for x in items)
sec_html="".join(f'<div class="chip">{k} <b>{v}</b></div>' for k,v in sections)
html=f"""<!DOCTYPE html><html lang="ar" dir="rtl"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>تقرير التسليم — {CLIENT}</title>
<style>
@import url('https://fonts.googleapis.com/css2?family=Cairo:wght@400;700;800&display=swap');
:root{{--gold:#d4af37;--bg:#0b2820;--bg2:#06140f;--ink:#eaf2ee;--mut:#9fb3aa}}
*{{box-sizing:border-box}}
body{{margin:0;font-family:Cairo,system-ui,sans-serif;color:var(--ink);
background:linear-gradient(160deg,var(--bg),var(--bg2));padding:40px 16px;line-height:1.7}}
.card{{max-width:760px;margin:auto;background:rgba(255,255,255,.03);border:1px solid rgba(212,175,55,.25);
border-radius:22px;padding:40px;box-shadow:0 20px 60px rgba(0,0,0,.4)}}
h1{{font-size:30px;margin:0;font-weight:800}}
.gold{{color:var(--gold)}}
.sub{{color:var(--mut);margin:4px 0 26px}}
h2{{font-size:19px;color:var(--gold);border-bottom:1px solid rgba(212,175,55,.2);padding-bottom:8px;margin:26px 0 12px}}
.meta{{display:flex;gap:10px;flex-wrap:wrap;margin-bottom:8px}}
.chip{{background:rgba(212,175,55,.12);border:1px solid rgba(212,175,55,.3);border-radius:999px;
padding:6px 14px;font-size:14px}}
.chip b{{color:var(--gold)}}
ul{{margin:8px 0;padding-inline-start:22px}} li{{margin:3px 0}}
.note{{background:rgba(212,175,55,.08);border-right:3px solid var(--gold);border-radius:10px;
padding:12px 16px;margin-top:10px;font-size:15px;color:var(--mut)}}
.foot{{text-align:center;color:var(--mut);margin-top:30px;font-size:14px}}
code{{background:rgba(0,0,0,.35);padding:2px 8px;border-radius:6px;color:var(--gold)}}
</style></head><body><div class="card">
<h1>سفينة النجاة <span class="gold">· تقرير التسليم</span></h1>
<div class="sub">{CLIENT} — {DEVICE} · {date}</div>
<div class="meta"><div class="chip">الجهاز <b>{model}</b></div><div class="chip">أندرويد <b>{android}</b></div>
<div class="chip">تطبيقات مقفولة <b>{len(apps)}</b></div></div>

<h2>اللي سوّيناه لك</h2>
<ul>
<li>نظّفنا الجهاز وقفلنا التطبيقات اللي تودّي الطفل لمحتوى غير مناسب.</li>
<li>ركّبنا <b>حارس</b> يرجّع القفل تلقائياً لو انفك.</li>
<li>حطّينا مكتبة <b>«سفينة النجاة»</b>: محتوى نقي بدون موسيقى.</li>
<li>أضفنا بطاقات القرآن والأذكار، والأذان في وقته.</li>
</ul>

<h2>التطبيقات المقفولة</h2>
<ul>{rows(locked_names) or "<li>—</li>"}</ul>

<h2>مكتبة سفينة النجاة{f' · {total} مقطع' if total else ''}</h2>
<div class="meta">{sec_html or '<div class="chip">تُضاف عند التسليم</div>'}</div>

<h2>الضمان والإرجاع</h2>
<div class="note">تقدر ترجّع الجهاز زي ما كان في أي وقت. كلّمنا ونرجّع كل شي،
أو شغّل أمر الإرجاع المحفوظ في جهازك. ما حذفنا أي تطبيق، بس عطّلناه ويرجع.</div>

<div class="foot">سفينة النجاة · خدمة تحصين أجهزة العائلة</div>
</div></body></html>"""
dest=os.path.join(OUT,"تقرير-التسليم.html")
open(dest,"w",encoding="utf-8").write(html)
print(dest)
PY
