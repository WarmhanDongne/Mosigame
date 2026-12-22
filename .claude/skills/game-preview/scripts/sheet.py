#!/usr/bin/env python3
"""여러 시각의 장면을 한 장의 PNG로 모은다.
사용: sheet.py <index.html> <후보 id> <결과.png> [시각,시각,...]
페이지에 cands, cand, playing, render(t), cv 와 /*TEST*/ 표시가 있어야 한다(템플릿에 들어 있음)."""
import json, math, os, pathlib, shutil, subprocess, sys, tempfile
if len(sys.argv) < 4: sys.exit(__doc__)
if hasattr(sys.stdout, 'reconfigure'): sys.stdout.reconfigure(encoding='utf-8')
src, cid, out = sys.argv[1:4]
ts = [float(x) for x in sys.argv[4].split(',')] if len(sys.argv) > 4 else [.9,3.3,5.5,8,9.4,10,11.5,12.5,13.5,14,14.8,15.5,15.8,16.2,16.7,17.9,18.5,19.6,21.2,21.7,22.2,22.45,22.65,22.9,23.3,24.2,25.2,25.9,27,28.8]
s = pathlib.Path(src).read_text(encoding='utf-8')
if '/*TEST*/' not in s: sys.exit('/*TEST*/ 표시가 없습니다')
js = """window.onerror=m=>{document.title='ERR';document.body.prepend('ERR '+m)};
setTimeout(()=>{playing=false;cand=cands.find(k=>k.id===%s);const im=[];cv.width=750;cv.height=500;
for(const x of %s){render(x);const d=document.createElement('div');const i=new Image();i.src=cv.toDataURL();i.style.cssText='width:100%%;display:block';d.append(x+'s',i);im.push(d)}
document.body.innerHTML='';document.body.style.cssText='display:grid;grid-template-columns:repeat(3,1fr);gap:4px;background:#888;color:#000;font:14px sans-serif';document.body.append(...im)},5500);""" % (json.dumps(cid), json.dumps(ts))
chrome = os.environ.get('CHROME') or next((c for c in ['/Applications/Google Chrome.app/Contents/MacOS/Google Chrome', *[os.path.join(os.environ.get(v, ''), *q) for v in ('PROGRAMFILES', 'PROGRAMFILES(X86)', 'LOCALAPPDATA') for q in (('Google', 'Chrome', 'Application', 'chrome.exe'), ('Microsoft', 'Edge', 'Application', 'msedge.exe'))], shutil.which('google-chrome') or '', shutil.which('chromium') or ''] if c and os.path.exists(c)), None)
if not chrome: sys.exit('Chrome이나 Edge를 찾지 못했습니다. CHROME 환경 변수로 경로를 알려 주세요')
out = os.path.abspath(out)
if os.path.exists(out): os.remove(out)
d = tempfile.mkdtemp()
try:
    p = pathlib.Path(d) / 'test.html'; p.write_text(s.replace('/*TEST*/', js), encoding='utf-8')
    subprocess.run([chrome, '--headless=new', '--enable-unsafe-swiftshader', f'--user-data-dir={d}/prof', '--hide-scrollbars', '--virtual-time-budget=11000', f'--window-size=1500,{math.ceil(len(ts)/3)*358}', f'--screenshot={out}', p.as_uri()], capture_output=True, timeout=110)
finally:
    shutil.rmtree(d, ignore_errors=True)
print(out if os.path.exists(out) else '실패: 화면을 만들지 못했습니다')
