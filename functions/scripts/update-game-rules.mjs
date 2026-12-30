/* eslint-disable max-len, no-console, require-jsdoc */

import {getApps, initializeApp} from "firebase-admin/app";
import {getFirestore} from "firebase-admin/firestore";
import {pathToFileURL} from "node:url";
import {resolveCatalogDocument} from "./catalog-document.mjs";
import {translatedGameRules} from "./game-catalog-translations.mjs";

export const gameRules = Object.freeze({
  liars_poker: `- 구성: 진실 카드와 거짓 카드만 사용합니다. 전체 덱은 생존 인원에 따라 2·3인 15장, 4인 20장, 5인 25장, 6인 30장입니다. 짝수 덱은 진실·거짓이 반반이고, 홀수 덱은 진실 카드가 한 장 더 많습니다. 매 라운드 생존한 모든 사람은 5장씩 받고, 나눠 주고 남은 카드는 끝까지 공개하지 않습니다. 라운드 시작 전에 진실·거짓 카드의 전체 장수만 공개합니다.
- 진행: 내 차례에는 1~3장을 뒷면으로 내고, 모두 진실 카드라고 주장합니다.
- 블러핑: 거짓 카드를 진실이라고 주장해 낼 수 있습니다.
- 의심: 상대가 거짓말했다고 생각하면 LIAR를 선언해 직전 카드를 공개합니다.
- 거짓 카드가 하나라도 있으면 카드를 낸 사람이, 전부 진실 카드면 의심한 사람이 룰렛을 돌립니다.
- 룰렛이 검정 영역에 멈추면 생존하고 빨간 영역에 멈추면 사망합니다. 최대 세 번의 기회가 주어지며 시도할 때마다 빨간 영역이 넓어지고, 세 번째에는 한 칸을 제외한 모든 칸이 빨간색이 됩니다.`,
  final_call: `🃏 게임 기본 규칙

[게임 목표]
- Final Call은 4명이 2대2 또는 6명이 2대2대2로 진행하는 팀전입니다.
- 서로 마주 보는 플레이어가 같은 팀이 되며 레드·블루팀으로 나뉘며, 6인에서는 그린팀이 추가됩니다.
- 모든 플레이어는 하트 3개로 시작하며, 팀원 중 한 명이라도 하트를 모두 잃으면 해당 팀 두 명 모두 탈락하고 관전합니다.

[카드와 점수]
- 카드는 네 가지 색과 1~10의 숫자로 구성된 총 40장이며 각 플레이어는 4장을 받습니다.
- 점수는 같은 색 카드의 숫자 합과 같은 숫자 카드의 합 중 더 높은 값입니다.
- 최종 제출 시 손패 중 점수로 사용할 카드 1~4장을 직접 선택합니다.

[턴 진행]
- 자신의 턴에는 카드 더미 또는 공개된 버림 카드에서 한 장을 가져옵니다.
- 가져온 카드를 손패 한 장과 교체하거나 그대로 버릴 수 있습니다.
- 각 행동과 최종 제출에는 30초의 제한 시간이 적용됩니다.

[CALL 선언]
- 자신의 턴에 카드를 가져오기 전 CALL을 선언할 수 있습니다.
- 선언자가 최종 조합을 제출하면 나머지 플레이어는 마지막 교체를 한 번 진행한 뒤 최종 조합을 제출합니다.
- 모든 제출이 끝나면 선택한 카드와 점수를 공개합니다.

[라운드 판정]
- 최저 점수 플레이어는 하트 1개를 잃고, CALL 선언자가 최하위라면 하트 2개를 잃습니다.
- 최하위가 여러 명이면 해당 플레이어 모두가 하트를 잃습니다.
- CALL 선언자가 같은 숫자 카드 4장을 제출하면 점수 비교 없이 생존한 상대 팀 전원이 각각 하트 1개를 잃습니다.
- 카드 더미가 소진되면 서버가 각 플레이어의 최고 점수 조합을 선택해 자동 판정합니다.

[다음 라운드와 승리]
- 직전 라운드에서 하트를 잃은 생존자가 다음 라운드를 시작합니다.
- 후보가 여러 명이면 남은 하트가 가장 적은 플레이어, 그다음 좌석 순서로 정합니다.
- 팀이 탈락해도 남은 팀끼리 계속 진행하고 마지막까지 살아남은 팀이 승리합니다. 남은 팀이 동시에 모두 탈락하면 무승부입니다.`,
});

export const localizedGameRules = Object.freeze(Object.fromEntries(
  Object.entries(gameRules).map(([gameId, koreanRules]) => [
    gameId,
    Object.freeze({ko: koreanRules, ...translatedGameRules[gameId]}),
  ]),
));

export async function updateGameRules({dryRun = false} = {}) {
  if (dryRun) {
    for (const [gameId, rules] of Object.entries(gameRules)) {
      console.log(`${gameId}: ${rules.length} characters`);
      if (gameId === "final_call") console.log("  minPlayers: 4, maxPlayers: 6");
    }
    return;
  }

  if (getApps().length === 0) {
    initializeApp({projectId: process.env.GCLOUD_PROJECT ?? "ban-pick-simulator"});
  }
  const firestore = getFirestore();
  const batch = firestore.batch();
  for (const [gameId, rules] of Object.entries(gameRules)) {
    batch.set(
      await resolveCatalogDocument(firestore, gameId),
      {
        rules,
        localizedRules: localizedGameRules[gameId],
        // 기본 무료 게임만 무료로 둡니다. 규칙 갱신으로 다른 게임의 접근 정책을
        // 암묵적으로 바꾸지 않습니다.
        ...(["liars_poker", "final_call"].includes(gameId) ?
          {accessType: "free"} : {}),
        // 목록의 인원 범위도 새 6인 게임에 맞춥니다. 실제 시작은 4·6인만 허용합니다.
        ...(gameId === "final_call" ? {minPlayers: 4, maxPlayers: 6} : {}),
      },
      {merge: true},
    );
  }
  await batch.commit();
  console.log(`Updated rules for ${Object.keys(gameRules).length} games.`);
}

const isMain = process.argv[1] &&
  import.meta.url === pathToFileURL(process.argv[1]).href;
if (isMain) {
  try {
    await updateGameRules({dryRun: process.argv.includes("--dry-run")});
  } catch (error) {
    const message = error instanceof Error ? error.message : String(error);
    console.error(`Game rules update failed: ${message}`);
    console.error(
      "Authenticate with Application Default Credentials, then run " +
      "npm run catalog:rules:update again.",
    );
    process.exitCode = 1;
  }
}
