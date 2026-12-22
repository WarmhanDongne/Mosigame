# 시스템 맵 게임 화면 캡처

`docs/engineering/MOSIGAME_SYSTEM_MAP.html`의 게임 화면 단계 이미지를 실제 Flutter 보드에서
자동으로 다시 만듭니다. 관련 이슈: #343.

## 실행

```bash
tool/system_map_shots/run.sh final   # final | liars | russian | eleven
```

1. `test/system_map/<게임>_shots_test.dart`(ELEVEN은
   `packages/game_eleven/test/system_map/eleven_shots_test.dart`)가 실제 태블릿·휴대폰 보드를 fixture 상태로 띄워
   `build/system_map_shots/*.png`를 만듭니다. Firebase·서버에는 연결하지 않습니다.
2. PNG를 WebP로 바꿔 `docs/engineering/screenshots/system-map/`에 같은 이름으로 덮어쓰고,
   `manifest.json`에 출처 테스트·캡처일·기준 커밋을 적습니다.
3. `check.py`로 자동 점검합니다.

## 완료 기준과 점검 루프

| 번호 | 기준 | 점검 |
| --- | --- | --- |
| C1 | 참조 이미지가 모두 캡처 테스트 출처(manifest)로 기록됨 | check.py |
| C2 | 캡처 테스트 exit 0, Flutter 예외 0건, 빈 화면 아님 | run.sh, `captureSystemMapShot` |
| C3 | 참조 이미지가 모두 있고 미사용 파일 없음 | check.py |
| C4 | `null` 칸은 `tabletNone`/`phoneNone` 사유가 있을 때만 | check.py |
| C5 | 태블릿 1194×834, 휴대폰은 게임 방향 그대로, 150KB 이하 | check.py |
| C6 | 로컬 서버로 연 페이지에서 그 게임 모든 단계 이미지 로드, 콘솔 오류 없음 | 브라우저 |
| C7 | 이미지를 직접 보고 단계 설명(note)과 화면 내용이 맞음 | 눈 확인 |
| C8 | 변경 파일이 허용 경로(테스트·이 도구·docs/engineering)에만 있음 | check.py |

루프: `run.sh` → FAIL이면 원인 수정 → 다시 `run.sh` → C6·C7 확인 → 이상하면 fixture·캡처 시점 수정 후 반복.

## 캡처 시점 기준

시스템 맵 이미지는 "그 단계가 무엇을 하는지"가 한눈에 보여야 합니다.

| 단계 성격 | 찍는 시점 | 예 |
| --- | --- | --- |
| 움직임이 곧 내용인 단계 | 연출 **도중** 프레임 | 카드 분배, 룰렛·총구 회전 |
| 그 밖의 단계 | 화면 전환이 **끝난 뒤** 또렷한 프레임 | 내 차례, 결과, 우승 |
| 결과 문구가 연출 중에만 뜨는 단계 | 문구가 크게 떠 있는 프레임 | ELEVEN 라운드 결과·조기 종료 |

- 시점은 각 테스트의 `_tabletAt`·`_phoneAt`(ELEVEN은 `_resultAt`)에 단계별로 적고, 고른 이유를
  주석으로 남깁니다.
- 전환이 끝난 뒤 찍는 컷은 `captureSystemMapShot(stillWithin: 400ms)`로 찍은 뒤 0.4초 동안
  화면이 3% 넘게 바뀌면 "전환 도중 프레임"으로 실패시킵니다. 계속 빛나는 장식처럼 전환이 아닌
  움직임은 `maxMotion`을 넓히고 이유를 적습니다.
- 시점을 새로 고를 때는 시점 탐색 모드로 0.2초 간격 프레임을 뽑아 봅니다.

```bash
SYSTEM_MAP_SCAN=1 flutter test test/system_map/final_call_shots_test.dart
# 결과: build/system_map_scan/<컷 이름>/<경과ms>.png
```

## 규칙

- 화면 문구는 한국어(`Locale('ko')`), 닉네임은 실명이 아닌 캐릭터 이름(양동이·팝콘 등)을 씁니다.
- 실제 앱도 배경만 그리는 단계는 그 사유를 note에 적고, 대신 보여 줄 수 있는 가장 가까운 순간
  (예: 파이널콜 휴대폰은 분배가 끝나 손패가 들어오는 순간)을 찍습니다.
- 페이지 로컬 확인: `python3 -m http.server 8765 -d docs/engineering` 후
  `http://localhost:8765/MOSIGAME_SYSTEM_MAP.html`.
