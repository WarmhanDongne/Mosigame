/* eslint-disable max-len, no-console, require-jsdoc */

import {getApps, initializeApp} from "firebase-admin/app";
import {getFirestore} from "firebase-admin/firestore";
import {pathToFileURL} from "node:url";
import {resolveCatalogDocument} from "./catalog-document.mjs";

export const gamePreviewDescriptions = Object.freeze({
  liars_poker: "진실·거짓 카드만으로 서로를 의심하는 블러핑 게임입니다. 모두에게 5장씩 나누고 3장은 끝까지 숨긴 채, 진실이라고 주장하며 카드를 내세요. 거짓을 간파해 LIAR를 선언하고 마지막까지 살아남으세요.",
  final_call: "4인은 2대2, 6인은 2대2대2로 겨루며 마주 보는 사람이 같은 팀입니다. 카드를 교체해 같은 색이나 숫자의 조합을 완성하고 CALL을 선언하세요. 팀원 한 명이 하트를 모두 잃으면 그 팀은 탈락하며, 마지막까지 살아남은 팀이 승리합니다.",
});

export async function updateGamePreviewDescriptions({dryRun = false} = {}) {
  if (dryRun) {
    for (const [gameId, tabletDescription] of
      Object.entries(gamePreviewDescriptions)) {
      console.log(`${gameId}: ${tabletDescription.length} characters`);
    }
    return;
  }

  if (getApps().length === 0) {
    initializeApp({projectId: process.env.GCLOUD_PROJECT ?? "ban-pick-simulator"});
  }
  const firestore = getFirestore();
  const batch = firestore.batch();
  for (const [gameId, tabletDescription] of
    Object.entries(gamePreviewDescriptions)) {
    batch.set(
      await resolveCatalogDocument(firestore, gameId),
      {tabletDescription},
      {merge: true},
    );
  }
  await batch.commit();
  console.log(
    `Updated preview descriptions for ${Object.keys(gamePreviewDescriptions).length} games.`,
  );
}

const isMain = process.argv[1] &&
  import.meta.url === pathToFileURL(process.argv[1]).href;
if (isMain) {
  try {
    await updateGamePreviewDescriptions({
      dryRun: process.argv.includes("--dry-run"),
    });
  } catch (error) {
    const message = error instanceof Error ? error.message : String(error);
    console.error(`Game preview update failed: ${message}`);
    console.error(
      "Authenticate with Application Default Credentials, then run " +
      "npm run catalog:preview:update again.",
    );
    process.exitCode = 1;
  }
}
