# 서울·싱가포르 함수 비교

게임 함수는 서울(`asia-northeast3`), Realtime Database는 싱가포르(`asia-southeast1`)에 있습니다.
게임 함수를 DB 옆으로 옮기면 빨라지는지, 옮기기 전에 TEST에서 재는 도구입니다.

- 실제 게임 함수·방·사람 정보는 쓰지 않습니다. `regionProbe/` 아래 가짜 데이터만 쓰고 끝나면 지웁니다.
- TEST(`ban-pick-simulator`)에서만 돕니다. 함수는 비공개라 권한 있는 gcloud 계정만 부릅니다.
- 앱 함수와 다른 codebase(`region-probe`)라 앱 함수 배포에 섞이지 않습니다.
- 한 번에 두 지역을 번갈아 부르고, 앞 5번은 함수가 켜지는 시간이라 버립니다.

재는 값은 `전체`(이 컴퓨터에서 보내고 답을 받을 때까지)와 `DB`(함수 안에서 방을 받아 고칠 때까지)입니다.
이 컴퓨터의 인터넷에서 잰 값이라 휴대폰 실기기 값과는 다를 수 있습니다.

## 순서

배포는 사용자 승인을 받은 뒤에만 합니다.

```bash
npm --prefix tool/region_probe/functions install --no-package-lock
```

```bash
functions/node_modules/.bin/firebase deploy --config tool/region_probe/firebase.json --only functions:region-probe --project ban-pick-simulator
```

```bash
node tool/region_probe/run.mjs 60 40
```

다 재고 나면 함수를 지웁니다.

```bash
functions/node_modules/.bin/firebase functions:delete regionProbeSeoul regionProbeSingapore --config tool/region_probe/firebase.json --project ban-pick-simulator
```

## 결과 (2026-12-25, TEST)

40KB 방을 60번씩 읽고 고친 값입니다. 다 재고 나서 함수 2개와 가짜 데이터를 지웠습니다.

| 지역 | 전체 중앙값 | 전체 느린 10% | DB 중앙값 | DB 느린 10% |
| --- | --- | --- | --- | --- |
| 서울 | 342ms | 482ms | 244ms | 252ms |
| 싱가포르 | 180ms | 267ms | 48ms | 58ms |

이 결과로 게임 묶음 함수(`functions/src/game-commands.ts`)를 싱가포르에 두기로 했습니다.
