# Waits for a phone that scanned the QR (it advertises _adb-tls-pairing with our name), then pairs and connects.
import subprocess,re,time,os,pty,select
ADB="/opt/homebrew/bin/adb"
name,pw=open(os.path.expanduser("~/noor-tv-live/.qrpair")).read().split()
def spawn(a):
    m,s=pty.openpty(); p=subprocess.Popen(a,stdout=s,stderr=s,stdin=subprocess.DEVNULL); os.close(s); return p,m
def read(m,t):
    buf="";e=time.time()+t
    while time.time()<e:
        r,_,_=select.select([m],[],[],0.3)
        if r:
            try: buf+=os.read(m,4096).decode(errors="ignore")
            except OSError: break
    return buf
def resolve(n,svc):
    q,qm=spawn(["dns-sd","-L",n,svc,"local."]); o=read(qm,3); q.kill()
    k=re.search(r"can be reached at (\S+?)\.?:(\d+)",o)
    if not k: return None
    g,gm=spawn(["dns-sd","-G","v4",k.group(1)]); o2=read(gm,3); g.kill()
    k2=re.search(r"Add.*?(\d+\.\d+\.\d+\.\d+)",o2)
    return (k2.group(1) if k2 else "192.168.1.5"), k.group(2)
end=time.time()+300
while time.time()<end:
    p,m=spawn(["dns-sd","-B","_adb-tls-pairing._tcp","local."]); out=read(m,3); p.kill()
    if name in out:
        r=resolve(name,"_adb-tls-pairing._tcp"); print("found",r,flush=True)
        if r:
            print(subprocess.run([ADB,"pair",f"{r[0]}:{r[1]}",pw],capture_output=True,text=True,timeout=30).stdout.strip(),flush=True)
            time.sleep(3)
            p,m=spawn(["dns-sd","-B","_adb-tls-connect._tcp","local."]); out=read(m,4); p.kill()
            for n in set(re.findall(r"_adb-tls-connect\._tcp\.\s+(\S+)",out)):
                c=resolve(n,"_adb-tls-connect._tcp")
                if c: print(subprocess.run([ADB,"connect",f"{c[0]}:{c[1]}"],capture_output=True,text=True,timeout=20).stdout.strip(),flush=True)
            print(subprocess.run([ADB,"devices","-l"],capture_output=True,text=True).stdout,flush=True)
            break
print("end",flush=True)
