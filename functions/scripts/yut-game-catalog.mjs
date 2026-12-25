/* eslint-disable max-len, require-jsdoc */

const localeMap = (ko, en, zhHans, zhHant) => Object.freeze({
  ko,
  "zh-Hans": zhHans,
  "zh-Hant": zhHant,
  en,
});

const strategyRules = localeMap(
  "4명이 마주 앉은 둘씩 청팀·홍팀으로 나뉩니다. 매 차례 네 명 모두 무표식 윷 하나의 앞·뒤를 비공개로 골라 동시에 공개하고, 평평한 뒷면 수로 빽도·개·걸·윷·모를 정합니다. 뒷면이 1개면 한 칸 뒤로 가는 빽도입니다. 윷·모가 나오거나 상대 말을 잡으면 한 번 더 합니다. 팀 말 4개 중 2개를 먼저 내보내는 팀이 이깁니다.",
  "Four players sit face to face in two teams, Blue and Red. Each turn, all four privately choose front or back on one unmarked stick and reveal together. The number of flat backs decides Back-do (1), Gae (2), Geol (3), Yut (4), or Mo (0). Yut, Mo, or a capture gives another turn. The first team to bring two of its four pieces home wins.",
  "4名玩家对坐，两人一队，分为青队和红队。每回合四人各自秘密选择一根无标记柶的正面或反面，再同时公开。平坦反面的数量决定结果：1个为退道，2个为开，3个为杰，4个为柶，0个为模。掷出柶、模或吃子可再来一次。率先让本队4枚棋子中的2枚到家的一队获胜。",
  "4名玩家對坐，兩人一隊，分為青隊和紅隊。每回合四人各自秘密選擇一根無標記柶的正面或反面，再同時公開。平坦反面的數量決定結果：1個為退道，2個為開，3個為傑，4個為柶，0個為模。擲出柶、模或吃子可再來一次。率先讓本隊4枚棋子中的2枚到家的一隊獲勝。",
);

const classicRules = localeMap(
  "2~4명이 태블릿 네 변에 앉아 각자 말 2개로 겨룹니다. 첫 순서는 무작위입니다. 휴대폰을 흔들다 멈추거나 버튼을 꾹 누르다 떼면 윷 4개가 던져지고, 6초를 넘기면 낙으로 차례를 잃습니다. 윷·모가 나오거나 상대 말을 잡으면 한 번 더 던집니다. 모아 둔 결과와 움직일 말은 휴대폰에서 고릅니다. 모서리나 가운데에 멈춘 말은 다음에 지름길로 갑니다. 말 2개를 먼저 내보낸 순서대로 등수가 정해집니다.",
  "Two to four players sit around the tablet with two pieces each. The first turn is random. Shake the phone and stop, or press and hold and let go, to throw four sticks. Past six seconds the throw is out and the turn is lost. Yut, Mo, or a capture gives another throw. Pick the result and the piece on your phone. A piece that stops on a corner or the center takes the shortcut next. Players are ranked in the order they bring both pieces home.",
  "2至4名玩家坐在平板四边，每人2枚棋子。首位随机决定。摇动手机后停下，或长按按钮后松手，即可掷出四根柶；超过6秒算落，失去本回合。掷出柶、模或吃子可再掷一次。在手机上选择要用的结果和棋子。停在角上或中央的棋子下次走捷径。按2枚棋子都到家的先后顺序决定名次。",
  "2至4名玩家坐在平板四邊，每人2枚棋子。首位隨機決定。搖動手機後停下，或長按按鈕後鬆手，即可擲出四根柶；超過6秒算落，失去本回合。擲出柶、模或吃子可再擲一次。在手機上選擇要用的結果和棋子。停在角上或中央的棋子下次走捷徑。按2枚棋子都到家的先後順序決定名次。",
);

const genres = (ko, en, zhHans, zhHant) => localeMap(ko, en, zhHans, zhHant);

const catalogEntry = ({
  name, localizedNames, description, localizedDescriptions, tabletDescription,
  rules, genres: legacyGenres, localizedGenres, order, minPlayers = 4, maxPlayers = 4, playTime = 15, accessType = "paid",
}) => Object.freeze({
  name,
  localizedNames,
  description,
  localizedDescriptions,
  tabletDescription,
  rules: rules.ko,
  localizedRules: rules,
  enabled: false,
  genres: legacyGenres,
  localizedGenres,
  minPlayers,
  maxPlayers,
  playTime,
  order,
  accessType,
  storeVisible: true,
  imageUrl: "",
  componentImageUrl: "",
  ruleVideoUrl: "",
});

export const yutGameCatalog = Object.freeze({
  yut: catalogEntry({
    name: "윷놀이",
    localizedNames: localeMap("윷놀이", "Yut Nori", "掷柶游戏", "擲柶遊戲"),
    description: "휴대폰을 흔들거나 꾹 눌러 윷을 던지고, 내 말 2개가 먼저 완주하면 승리하는 전통 놀이",
    localizedDescriptions: localeMap(
      "휴대폰을 흔들거나 꾹 눌러 윷을 던지고, 내 말 2개가 먼저 완주하면 승리하는 전통 놀이",
      "Shake or press your phone to throw the sticks, and bring both of your pieces home first.",
      "摇动或长按手机掷柶，率先让2枚棋子到家即获胜的传统游戏。",
      "搖動或長按手機擲柶，率先讓2枚棋子到家即獲勝的傳統遊戲。",
    ),
    tabletDescription: "휴대폰을 흔들거나 꾹 눌러 윷을 던지고, 말 2개를 먼저 내보내세요.",
    rules: classicRules,
    genres: ["전통놀이", "보드게임", "운+전략"],
    localizedGenres: genres(["전통놀이", "보드게임", "운+전략"], ["Traditional", "Board game", "Luck + strategy"], ["传统游戏", "桌游", "运气+策略"], ["傳統遊戲", "桌遊", "運氣+策略"]),
    order: 10,
    minPlayers: 2,
    maxPlayers: 4,
    playTime: 20,
    accessType: "free",
  }),
  strategy_yut: catalogEntry({
    name: "전략 윷놀이",
    localizedNames: localeMap("전략 윷놀이", "Strategy Yut", "策略掷柶", "策略擲柶"),
    description: "네 명이 윷 하나씩 선택해 동시에 공개하는 2팀 전략 윷놀이입니다.",
    localizedDescriptions: localeMap(
      "네 명이 윷 하나씩 선택해 동시에 공개하는 2팀 전략 윷놀이입니다.",
      "A two-team strategy game where four players choose one stick each and reveal together.",
      "四名玩家各选一根柶并同时公开，进行两队策略对决。",
      "四名玩家各選一根柶並同時公開，進行兩隊策略對決。",
    ),
    tabletDescription: "마주 앉은 둘이 한 팀. 네 명이 윷 하나씩 앞·뒤를 몰래 골라 동시에 공개합니다.",
    rules: strategyRules,
    genres: ["전통", "전략", "팀 대결"],
    localizedGenres: genres(["전통", "전략", "팀 대결"], ["Traditional", "Strategy", "Team play"], ["传统", "策略", "团队对战"], ["傳統", "策略", "團隊對戰"]),
    order: 11,
    accessType: "free",
  }),
  strategy_yut_edition: catalogEntry({
    name: "전략 윷놀이 에디션",
    localizedNames: localeMap("전략 윷놀이 에디션", "Strategy Yut Edition", "策略掷柶特别版", "策略擲柶特別版"),
    description: "전략 윷놀이와 같은 규칙을 새로운 전통 미술 테마로 즐기는 에디션입니다.",
    localizedDescriptions: localeMap(
      "전략 윷놀이와 같은 규칙을 새로운 전통 미술 테마로 즐기는 에디션입니다.",
      "A new visual edition of Strategy Yut with the same rules and play.",
      "采用全新传统美术主题、规则与策略掷柶相同的特别版。",
      "採用全新傳統美術主題、規則與策略擲柶相同的特別版。",
    ),
    tabletDescription: "전략 윷놀이 규칙은 그대로, 민화와 나전 문양을 새롭게 담았습니다.",
    rules: strategyRules,
    genres: ["전통", "전략", "에디션"],
    localizedGenres: genres(["전통", "전략", "에디션"], ["Traditional", "Strategy", "Edition"], ["传统", "策略", "特别版"], ["傳統", "策略", "特別版"]),
    order: 12,
  }),
});

export const yutGameBundles = Object.freeze({
  yut_trio: Object.freeze({
    name: "윷놀이 3종 세트",
    localizedNames: localeMap("윷놀이 3종 세트", "Yut Collection", "掷柶游戏三合一", "擲柶遊戲三合一"),
    description: "윷놀이, 전략 윷놀이, 전략 윷놀이 에디션을 한 묶음으로 만나보세요.",
    localizedDescriptions: localeMap(
      "윷놀이, 전략 윷놀이, 전략 윷놀이 에디션을 한 묶음으로 만나보세요.",
      "Get Yut Nori, Strategy Yut, and Strategy Yut Edition together.",
      "一次收藏掷柶游戏、策略掷柶和策略掷柶特别版。",
      "一次收藏擲柶遊戲、策略擲柶和策略擲柶特別版。",
    ),
    gameIds: ["yut", "strategy_yut", "strategy_yut_edition"],
    order: 20,
    storeVisible: true,
  }),
});
