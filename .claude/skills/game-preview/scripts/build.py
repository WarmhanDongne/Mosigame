#!/usr/bin/env python3
"""캡처 이미지를 HTML의 /*IMG*/ 자리에 넣는다. 파일 이름(확장자 제외)이 이미지 키가 된다.
사용: build.py <템플릿.html> <이미지 폴더> <결과.html>   (PNG는 cwebp나 Pillow가 있으면 WebP로 줄인다)"""
import base64, pathlib, re, shutil, subprocess, sys, tempfile
from concurrent.futures import ThreadPoolExecutor
if len(sys.argv) != 4: sys.exit(__doc__)
if hasattr(sys.stdout, 'reconfigure'): sys.stdout.reconfigure(encoding='utf-8')
tpl, imgs, out = map(pathlib.Path, sys.argv[1:4])
s = tpl.read_text(encoding='utf-8')
if s.count('/*IMG*/') != 1: sys.exit('템플릿에 /*IMG*/ 자리가 정확히 하나 있어야 합니다')
files = sorted([*imgs.glob('*.png'), *imgs.glob('*.webp')])
if not files: sys.exit(f'이미지가 없습니다: {imgs}')
bad = [f.name for f in files if not re.fullmatch(r'[A-Za-z_]\w*', f.stem)]
if bad: sys.exit(f'영문자로 시작하는 이름만 쓸 수 있습니다: {bad}')
if len({f.stem for f in files}) != len(files): sys.exit('같은 이름의 png와 webp가 함께 있습니다')
cwebp = shutil.which('cwebp')
try: from PIL import Image
except ImportError: Image = None
if not cwebp and not Image: print('안내: cwebp와 Pillow가 없어 PNG를 그대로 넣습니다. 파일이 커집니다')
with tempfile.TemporaryDirectory() as d:
    def enc(f):
        w = f
        if f.suffix == '.png':
            if not cwebp and not Image: return f"{f.stem}:'{base64.b64encode(f.read_bytes()).decode()}'"
            w = pathlib.Path(d) / (f.stem + '.webp')
            if not cwebp: Image.open(f).save(w, quality=82)
            else: subprocess.run([cwebp, '-quiet', '-q', '82', str(f), '-o', str(w)], check=True)
        return f"{f.stem}:'{base64.b64encode(w.read_bytes()).decode()}'"
    with ThreadPoolExecutor(6) as ex: data = ','.join(ex.map(enc, files))
s = s.replace('/*IMG*/', data)
out.write_text(s, encoding='utf-8')
used = set(re.findall(r"'([tp]_\w+)'", tpl.read_text(encoding='utf-8')))
missing = used - {f.stem for f in files}
print(f'{out} {len(s)//1024}KB, 이미지 {len(files)}장')
if missing: print('경고: 코드가 부르지만 이미지가 없는 키:', ', '.join(sorted(missing)))
if len(s) > 15_000_000: print('경고: 아티팩트 한도 16MB에 가깝습니다')
