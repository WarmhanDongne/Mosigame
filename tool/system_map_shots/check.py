#!/usr/bin/env python3
"""시스템 맵 게임 화면 캡처의 완료 기준을 자동 점검합니다.

실행: python3 tool/system_map_shots/check.py final [liars russian eleven]
결과: 항목별 PASS/FAIL을 출력하고, 하나라도 FAIL이면 exit code 1.

자동 점검 항목(이슈 #343 완료 조건 번호):
  C1 그 게임이 참조하는 이미지가 모두 manifest.json에 캡처 테스트 출처로 기록됨
  C3 참조 이미지가 모두 존재하고, 그 게임 접두사의 미사용 파일이 없음
  C4 null 칸에는 tabletNone/phoneNone 사유가 적혀 있음
  C5 이미지 규격(크기·용량)
  C8 레인이 갈라진 지점 대비 변경 파일이 허용 경로에만 있음
나머지(C2 Flutter 예외, C6 페이지 로드, C7 눈 확인)는 run.sh와 README의 절차로 점검합니다.
"""

from __future__ import annotations

import json
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
HTML = ROOT / "docs/engineering/MOSIGAME_SYSTEM_MAP.html"
SHOTS = ROOT / "docs/engineering/screenshots/system-map"
MANIFEST = SHOTS / "manifest.json"

TABLET = (1194, 834)
# 게임별 휴대폰 방향(앱 실제 방향)
PHONE = {
    "final": (844, 390),
    "eleven": (844, 390),
    "liars": (390, 844),
    "russian": (390, 844),
}
PREFIX = {"final": "final_", "liars": "liars_", "russian": "russian_", "eleven": "eleven_"}
MAX_KB = 150
ALLOWED = (
    "docs/engineering/",
    "tool/system_map_shots/",
    "test/",
)
ALLOWED_RE = re.compile(r"^packages/[^/]+/test/")


def parse_guide_shots(text: str) -> dict[str, list[dict[str, str | None]]]:
    start = text.index("const gameGuideShots={")
    end = text.index("\n    };", start)
    block = text[start:end]
    games: dict[str, list[dict[str, str | None]]] = {}
    current = None
    for line in block.splitlines():
        m = re.match(r"^\s+(\w+):\[\s*$", line)
        if m:
            current = m.group(1)
            games[current] = []
            continue
        if current and line.strip().startswith("{"):
            row: dict[str, str | None] = {}
            for key, val in re.findall(r"(\w+):(null|'(?:[^'\\]|\\.)*')", line):
                row[key] = None if val == "null" else val[1:-1]
            games[current].append(row)
    return games


def file_name(shot: str) -> str:
    return shot if "." in shot else f"{shot}.webp"


def image_size(path: Path) -> tuple[int, int]:
    out = subprocess.run(
        ["sips", "-g", "pixelWidth", "-g", "pixelHeight", str(path)],
        capture_output=True, text=True, check=True,
    ).stdout
    w = int(re.search(r"pixelWidth: (\d+)", out).group(1))
    h = int(re.search(r"pixelHeight: (\d+)", out).group(1))
    return w, h


def changed_files() -> list[str]:
    # 레인이 갈라져 나온 지점과 비교합니다. hajun이 앞서 나가거나 TEST 기준으로 다시
    # 맞춰져도 그 커밋을 레인 변경으로 세지 않도록, hajun·origin/develop과의 공통 조상 중
    # 가장 가까운(나중) 것을 씁니다.
    bases = []
    for ref in ("hajun", "origin/develop"):
        out = subprocess.run(
            ["git", "merge-base", "HEAD", ref], cwd=ROOT, capture_output=True, text=True
        )
        if out.returncode == 0:
            bases.append(out.stdout.strip())
    base = bases[0]
    for other in bases[1:]:
        is_ancestor = subprocess.run(
            ["git", "merge-base", "--is-ancestor", base, other], cwd=ROOT
        ).returncode == 0
        if is_ancestor:
            base = other
    diff = subprocess.run(
        ["git", "diff", "--name-only", base], cwd=ROOT, capture_output=True, text=True, check=True
    ).stdout.split()
    untracked = subprocess.run(
        ["git", "ls-files", "--others", "--exclude-standard"], cwd=ROOT, capture_output=True, text=True, check=True
    ).stdout.split()
    return sorted(set(diff + untracked))


def main(games: list[str]) -> int:
    text = HTML.read_text(encoding="utf-8")
    guide = parse_guide_shots(text)
    manifest = json.loads(MANIFEST.read_text(encoding="utf-8")) if MANIFEST.exists() else {}
    failures: list[str] = []
    warnings: list[str] = []

    for game in games:
        rows = guide.get(game)
        if rows is None:
            failures.append(f"[{game}] gameGuideShots에 게임 키가 없음")
            continue
        referenced: set[str] = set()
        for i, row in enumerate(rows, 1):
            for device in ("tablet", "phone"):
                shot = row.get(device)
                if shot is None:
                    if not row.get(f"{device}None"):
                        failures.append(f"[{game}] C4 {i}단계 {device} 빈칸에 {device}None 사유 없음")
                    continue
                name = file_name(shot)
                referenced.add(name)
                path = SHOTS / name
                if not path.exists():
                    failures.append(f"[{game}] C3 {i}단계 {device} 파일 없음: {name}")
                    continue
                expect = TABLET if device == "tablet" else PHONE[game]
                size = image_size(path)
                if size != expect:
                    failures.append(f"[{game}] C5 {name} 크기 {size} != {expect}")
                kb = path.stat().st_size / 1024
                if kb > MAX_KB:
                    failures.append(f"[{game}] C5 {name} 용량 {kb:.0f}KB > {MAX_KB}KB")
                entry = manifest.get(name)
                if not entry or not entry.get("source"):
                    failures.append(f"[{game}] C1 {name} manifest 출처 기록 없음(수동 캡처로 간주)")
            if i > 1 and row.get("tablet") == rows[i - 2].get("tablet") and row.get("phone") == rows[i - 2].get("phone"):
                warnings.append(f"[{game}] {i}단계가 앞 단계와 같은 이미지")
        for path in sorted(SHOTS.glob(f"{PREFIX[game]}*")):
            if path.name not in referenced and path.name not in text:
                failures.append(f"[{game}] C3 사용하지 않는 파일: {path.name}")

    bad = [f for f in changed_files() if not (f.startswith(ALLOWED) or ALLOWED_RE.match(f))]
    for f in bad:
        failures.append(f"C8 허용 경로 밖 변경: {f}")

    for w in warnings:
        print(f"WARN {w}")
    for f in failures:
        print(f"FAIL {f}")
    status = "FAIL" if failures else "PASS"
    print(f"{status} system-map check ({', '.join(games)}): {len(failures)} fail, {len(warnings)} warn")
    return 1 if failures else 0


if __name__ == "__main__":
    args = sys.argv[1:]
    if not args or any(a not in PREFIX for a in args):
        print(f"usage: check.py {{{'|'.join(PREFIX)}}} ...", file=sys.stderr)
        sys.exit(2)
    sys.exit(main(args))
