#!/usr/bin/env python3
"""프로젝트를 임시 폴더로 복사한다(원본은 읽기만). 사용: copy_project.py <프로젝트 루트> <임시 폴더>"""
import os, pathlib, shutil, sys
if len(sys.argv) != 3: sys.exit(__doc__)
src, dst = (pathlib.Path(p).resolve() for p in sys.argv[1:3])
if not (src / 'pubspec.yaml').exists(): sys.exit(f'pubspec.yaml이 없습니다: {src}')
if dst == src or src in dst.parents: sys.exit('임시 폴더는 프로젝트 바깥이어야 합니다')
SKIP = {'.git', '.claude', 'node_modules', 'build', 'Pods', 'review_out'}
TOP = {'functions', 'ios', 'android'}
def ignore(d, names):
    top = pathlib.Path(d) == src
    return {n for n in names if n in SKIP or n.startswith('.env') or (top and n in TOP)}
shutil.copytree(src, dst, ignore=ignore, symlinks=os.name != 'nt', dirs_exist_ok=True)
print(f'복사 완료: {dst}')
