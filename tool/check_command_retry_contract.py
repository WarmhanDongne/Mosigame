#!/usr/bin/env python3
"""자동 재시도 명령이 안정적인 멱등 키를 보내는지 검사합니다."""

from pathlib import Path
import re
import sys


RETRY = re.compile(r"retryTransientFailure\s*:\s*true")
# `_causeData(...)`는 끊김 처리 명령이 쓰는 사건 식별자(incidentId)를 담습니다.
KEY = re.compile(r"['\"](?:commandId|interruptionId)['\"]\s*:|_causeData\(")
# 명령 ID를 직접 붙이는 공용 부모라 호출부 검사에서 뺍니다.
COMMON_SENDER = "packages/game_kit/lib/services/game_command_service.dart"


def main() -> int:
    root = Path(__file__).resolve().parent.parent
    failures: list[str] = []
    checked = 0
    paths = [*root.glob("lib/**/*.dart"), *root.glob("packages/*/lib/**/*.dart")]
    for path in sorted(paths):
        if path.relative_to(root).as_posix() == COMMON_SENDER:
            continue
        source = path.read_text(encoding="utf-8")
        for match in RETRY.finditer(source):
            line_start = source.rfind("\n", 0, match.start()) + 1
            if source[line_start:match.start()].lstrip().startswith("//"):
                continue
            checked += 1
            invoke_start = source.rfind("invoke(", 0, match.start())
            block = source[invoke_start:match.start()] if invoke_start >= 0 else ""
            if not KEY.search(block):
                line = source.count("\n", 0, match.start()) + 1
                failures.append(f"{path.relative_to(root)}:{line}")

    if checked == 0:
        # 폴더가 바뀌어 아무것도 보지 못한 채 통과하는 일을 막습니다.
        print("자동 재시도 명령을 하나도 찾지 못했습니다. 검사 경로를 확인하세요.", file=sys.stderr)
        return 1
    if failures:
        print("멱등 키 없는 자동 재시도:", file=sys.stderr)
        for failure in failures:
            print(f"  {failure}", file=sys.stderr)
        return 1
    print(f"자동 재시도 계약 통과: {checked}개 호출에 모두 멱등 키가 있습니다.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
