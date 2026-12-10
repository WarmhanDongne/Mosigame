#!/usr/bin/env bash
# 시스템 맵 게임 화면을 캡처 → WebP 변환 → manifest 기록 → 자동 점검까지 한 번에 실행합니다.
# 실행: tool/system_map_shots/run.sh final
# 결과: docs/engineering/screenshots/system-map/<game>_*.webp, manifest.json, 점검 결과
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
GAME="${1:?usage: run.sh <final|liars|russian|eleven>}"

# 실제 게임 보드는 앱(루트) 테스트 환경에서 띄웁니다(Firebase 테스트 부트스트랩 재사용).
# ELEVEN은 패키지 검수 fixture를 재사용하므로 패키지 안에서 실행합니다.
PKG="."
case "$GAME" in
  final)   TEST="test/system_map/final_call_shots_test.dart" ;;
  liars)   TEST="test/system_map/liars_shots_test.dart" ;;
  russian) TEST="test/system_map/russian_roulette_shots_test.dart" ;;
  eleven)  TEST="test/system_map/eleven_shots_test.dart"; PKG="packages/game_eleven" ;;
  *) echo "unknown game: $GAME" >&2; exit 2 ;;
esac

OUT_PNG="$ROOT/build/system_map_shots"
DEST="$ROOT/docs/engineering/screenshots/system-map"
LOG="$ROOT/build/system_map_shots.log"

rm -rf "$OUT_PNG"
mkdir -p "$(dirname "$LOG")"

echo "== 1/3 캡처: $PKG/$TEST"
set +e
(cd "$ROOT/$PKG" && flutter test "$TEST" --reporter expanded) >"$LOG" 2>&1
TEST_EXIT=$?
set -e
grep -E "saved |All tests passed|Some tests failed" "$LOG" | tail -40 || true
if [ "$TEST_EXIT" -ne 0 ] || grep -q "EXCEPTION CAUGHT" "$LOG"; then
  echo "FAIL C2 캡처 테스트 실패 또는 Flutter 예외 (exit=$TEST_EXIT, log: $LOG)"
  grep -n -A12 "EXCEPTION CAUGHT" "$LOG" | head -60 || true
  exit 1
fi
echo "PASS C2 캡처 테스트 exit=0, Flutter 예외 0건"

echo "== 2/3 WebP 변환·manifest 기록"
COMMIT="$(git -C "$ROOT" rev-parse --short HEAD)"
TODAY="$(date +%Y-%m-%d)"
for png in "$OUT_PNG"/*.png; do
  name="$(basename "$png" .png)"
  cwebp -quiet -q 82 -m 6 "$png" -o "$DEST/$name.webp"
  printf '  %s.webp %sKB\n' "$name" "$(( $(stat -f%z "$DEST/$name.webp") / 1024 ))"
done
python3 -I - "$DEST" "$OUT_PNG" "${PKG#./}/$TEST" "$TODAY" "$COMMIT" <<'PY'
import json, sys
from pathlib import Path
dest, out_png, source, today, commit = sys.argv[1:]
manifest_path = Path(dest) / "manifest.json"
manifest = json.loads(manifest_path.read_text(encoding="utf-8")) if manifest_path.exists() else {}
for png in sorted(Path(out_png).glob("*.png")):
    manifest[f"{png.stem}.webp"] = {"source": source, "capturedAt": today, "baseCommit": commit}
manifest_path.write_text(json.dumps(dict(sorted(manifest.items())), ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
print(f"  manifest.json: {len(manifest)} entries")
PY

echo "== 3/3 자동 점검"
python3 -I "$ROOT/tool/system_map_shots/check.py" "$GAME"
