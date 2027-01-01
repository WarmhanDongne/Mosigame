/* eslint-disable max-len, no-console, require-jsdoc */

import {getApps, initializeApp} from "firebase-admin/app";
import {getFirestore} from "firebase-admin/firestore";
import {pathToFileURL} from "node:url";

const PROJECT = "ban-pick-simulator";

const localeMap = (ko, en, zhHans, zhHant) => Object.freeze({
  ko,
  "zh-Hans": zhHans,
  "zh-Hant": zhHant,
  en,
});

/** 누구나 할 수 있게 여는 값입니다. 이미 있는 문서에는 이 값만 바꿉니다. */
const RELEASE = Object.freeze({accessType: "free", enabled: true, storeVisible: true});

const entry = ({names, descriptions, rules, genres, ...rest}) => Object.freeze({
  name: names.ko,
  localizedNames: names,
  description: descriptions.ko,
  localizedDescriptions: descriptions,
  rules: rules.ko,
  localizedRules: rules,
  genres: genres.ko,
  localizedGenres: genres,
  ...rest,
  // 모두가 바로 할 수 있는 무료 게임입니다(2026-12-30 사용자 결정).
  ...RELEASE,
});

/** 무거운 13과 마피아의 `games/{gameId}` 문서입니다. */
export const newGamesCatalog = Object.freeze({
  heavy_thirteen: entry({
    names: localeMap("무거운 13", "Heavy 13", "沉重的13", "沉重的13"),
    descriptions: localeMap(
      "돌과 칩을 몰래 골라 한꺼번에 공개하고, 합이 13이 되지 않게 바다 짐꾼 등에 싣는 눈치 게임",
      "Secretly pick a stone and a chip, reveal together, and load the sea porters without reaching 13.",
      "秘密选择石头和筹码后同时公开，别让海上搬运工的总和达到13的心理游戏。",
      "秘密選擇石頭和籌碼後同時公開，別讓海上搬運工的總和達到13的心理遊戲。",
    ),
    rules: localeMap(
      "4~7명이 함께합니다. 매 라운드 0~6이 적힌 돌 하나와 칩 하나를 휴대폰에서 몰래 고릅니다. 빨강은 게, 초록은 거북, 파랑은 고래에 싣고, 무지개는 싣는 순간에 고릅니다. 모두 고르면 한꺼번에 공개합니다. 무지개를 낸 사람이 먼저, 그다음 큰 숫자부터 차례로 싣습니다. 차례를 미룰 수 있고, 미룬 사람들은 나중에 거꾸로 된 순서로 싣습니다. 짐꾼에 실린 합이 13 이상이 되면 가라앉아, 이미 실려 있던 돌 수만큼 벌점을 받습니다. 방금 실은 돌은 새 짐꾼에 남습니다. 7라운드가 끝나면 돌과 칩을 다시 채우고, 14라운드 뒤 벌점이 가장 적은 사람이 이깁니다.",
      "For 4 to 7 players. Each round, secretly pick one stone (0 to 6) and one chip on your phone. Red loads the crab, green the turtle, blue the whale, and rainbow lets you decide as you load. Everyone reveals together. Rainbow chips go first, then higher stones. You may pass, and those who passed load later in reverse order. When a porter reaches 13 or more it sinks, and you take one penalty for each stone already on board. Your stone stays on the fresh porter. Stones and chips refill after round 7. The fewest penalties after 14 rounds wins.",
      "适合4至7人。每轮在手机上秘密选择一块石头（0至6）和一枚筹码。红色装给螃蟹，绿色装给海龟，蓝色装给鲸鱼，彩虹可在装载时再决定。全部选好后同时公开。先由彩虹筹码的人装载，再按数字从大到小。可以跳过，跳过的人之后按相反顺序装载。搬运工总和达到13或以上就会沉没，船上已有几块石头就罚几分，刚装的石头留在新的搬运工上。第7轮后石头和筹码重新补满，14轮后罚分最少者获胜。",
      "適合4至7人。每輪在手機上秘密選擇一塊石頭（0至6）和一枚籌碼。紅色裝給螃蟹，綠色裝給海龜，藍色裝給鯨魚，彩虹可在裝載時再決定。全部選好後同時公開。先由彩虹籌碼的人裝載，再按數字從大到小。可以跳過，跳過的人之後按相反順序裝載。搬運工總和達到13或以上就會沉沒，船上已有幾塊石頭就罰幾分，剛裝的石頭留在新的搬運工上。第7輪後石頭和籌碼重新補滿，14輪後罰分最少者獲勝。",
    ),
    genres: localeMap(["눈치", "숫자", "파티"], ["Bluffing", "Numbers", "Party"], ["心理", "数字", "聚会"], ["心理", "數字", "派對"]),
    minPlayers: 4,
    maxPlayers: 7,
    playTime: 20,
    order: 14,
    minAppVersion: "1.0.4",
  }),
  mafia: entry({
    names: localeMap("마피아", "Mafia", "黑手党", "黑手黨"),
    descriptions: localeMap(
      "밤에는 휴대폰으로 몰래 움직이고, 낮에는 이야기하고 투표해 숨은 마피아를 찾는 추리 게임",
      "Act in secret at night, then talk and vote by day to find the hidden Mafia.",
      "夜里用手机悄悄行动，白天讨论投票，找出隐藏的黑手党的推理游戏。",
      "夜裡用手機悄悄行動，白天討論投票，找出隱藏的黑手黨的推理遊戲。",
    ),
    rules: localeMap(
      "5~8명이 함께합니다. 마피아는 5명이면 1명, 6명부터 2명이고, 경찰과 의사가 1명씩, 나머지는 시민입니다. 역할은 휴대폰에서 나만 확인합니다. 밤에는 마피아가 한 사람을 노리고, 경찰은 한 사람이 마피아인지 조사하고, 의사는 한 사람을 지킵니다. 마피아가 둘이면 같은 사람을 골라야 합니다. 할 일을 마친 사람과 시민은 아침까지 잡학 퀴즈를 풉니다. 아침에 밤사이 소식을 듣고 60초 동안 이야기한 뒤 투표합니다. 가장 많은 표를 받은 사람이 나가며 역할을 밝히고, 동점이면 아무도 나가지 않습니다. 마피아를 모두 찾으면 시민이, 마피아 수가 나머지와 같아지면 마피아가 이깁니다. 탈락해도 우리 편이 이기면 함께 이깁니다.",
      "For 5 to 8 players. There is one Mafia with 5 players and two from 6, plus one Police, one Doctor, and Citizens. Only you see your role, on your phone. At night the Mafia targets someone, the Police checks whether one person is Mafia, and the Doctor protects someone. Two Mafia must pick the same person. Citizens and anyone who is done play trivia until morning. In the morning you hear the news, talk for 60 seconds, and vote. The most voted person leaves and reveals their role, and nobody leaves on a tie. Citizens win by finding every Mafia. The Mafia wins once they equal everyone else. You win with your side even if you are out.",
      "适合5至8人。5人局有1名黑手党，6人起2名，另有警察和医生各1名，其余为市民。身份只能在自己的手机上查看。夜里黑手党选择目标，警察查验一人是否为黑手党，医生保护一人。两名黑手党必须选同一个人。市民和已行动的人在天亮前玩冷知识问答。早上听取消息，讨论60秒后投票。得票最多者出局并公开身份，平票则无人出局。找出所有黑手党则市民获胜，黑手党人数与其他人相同则黑手党获胜。即使出局，己方获胜也算赢。",
      "適合5至8人。5人局有1名黑手黨，6人起2名，另有警察和醫生各1名，其餘為市民。身分只能在自己的手機上查看。夜裡黑手黨選擇目標，警察查驗一人是否為黑手黨，醫生保護一人。兩名黑手黨必須選同一個人。市民和已行動的人在天亮前玩冷知識問答。早上聽取消息，討論60秒後投票。得票最多者出局並公開身分，平票則無人出局。找出所有黑手黨則市民獲勝，黑手黨人數與其他人相同則黑手黨獲勝。即使出局，己方獲勝也算贏。",
    ),
    genres: localeMap(["추리", "심리전", "파티"], ["Deduction", "Psychological", "Party"], ["推理", "心理博弈", "聚会"], ["推理", "心理博弈", "派對"]),
    minPlayers: 5,
    maxPlayers: 8,
    playTime: 20,
    order: 15,
    minAppVersion: "1.0.4",
  }),
});

/** 없는 문서는 만들고, 이미 있으면 이름·규칙은 두고 공개 값과 최소 앱 버전만 맞춥니다. */
export async function seedNewGames(firestore, {apply = false} = {}) {
  const result = [];
  for (const [id, data] of Object.entries(newGamesCatalog)) {
    const ref = firestore?.collection("games").doc(id);
    const exists = ref ? (await ref.get()).exists : false;
    if (apply && exists) await ref.update({...RELEASE, minAppVersion: data.minAppVersion});
    if (apply && !exists) await ref.create(data);
    result.push({id, action: !apply ? "planned" : exists ? "opened" : "created", ...RELEASE});
  }
  return result;
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  const args = process.argv.slice(2);
  const confirmation = `--confirm-project=${PROJECT}`;
  const apply = args.includes("--apply");
  try {
    if (args.some((arg) => arg !== "--apply" && arg !== confirmation)) throw new Error("Unknown argument.");
    if (apply && !args.includes(confirmation)) throw new Error(`Apply requires ${confirmation}.`);
    let firestore = null;
    if (apply) {
      const app = getApps()[0] ?? initializeApp({projectId: PROJECT});
      if (app.options.projectId !== PROJECT) throw new Error("Wrong Firebase project.");
      firestore = getFirestore(app);
    }
    console.log(JSON.stringify(await seedNewGames(firestore, {apply})));
  } catch (error) {
    console.error(`New games seed failed: ${error instanceof Error ? error.message : String(error)}`);
    process.exitCode = 1;
  }
}
