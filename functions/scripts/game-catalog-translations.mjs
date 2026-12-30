/* eslint-disable max-len */

export const gameCatalogLocales = Object.freeze([
  "ko",
  "en",
  "zh-Hans",
  "zh-Hant",
]);

export const localizedGameDescriptions = Object.freeze({
  liars_poker: Object.freeze({
    ko: "카드를 내고, 거짓말이다 싶으면 LIAR를 외치세요.",
    en: "Play a card face down and call LIAR when you think someone is bluffing.",
    "zh-Hans": "盖着出牌；如果你认为对方在说谎，就喊出 LIAR。",
    "zh-Hant": "蓋牌出牌；如果你認為對方在說謊，就喊出 LIAR。",
  }),
  final_call: Object.freeze({
    ko: "같은 색이나 숫자의 조합으로 점수를 겨루고, 이길 것 같으면 CALL을 외치는 팀전 카드 게임이에요.",
    en: "Build a high-scoring set by color or number, then call when your team is ready to win.",
    "zh-Hans": "用同色或同数字组合争取高分，在团队准备好取胜时喊出 CALL。",
    "zh-Hant": "用同色或同數字組合爭取高分，在團隊準備好獲勝時喊出 CALL。",
  }),
});

export const localizedGameGenres = Object.freeze({
  liars_poker: Object.freeze({
    ko: Object.freeze(["카드", "블러핑"]),
    en: Object.freeze(["Cards", "Bluffing"]),
    "zh-Hans": Object.freeze(["卡牌", "诈唬"]),
    "zh-Hant": Object.freeze(["卡牌", "詐唬"]),
  }),
  final_call: Object.freeze({
    ko: Object.freeze(["카드", "팀전"]),
    en: Object.freeze(["Cards", "Team"]),
    "zh-Hans": Object.freeze(["卡牌", "团队"]),
    "zh-Hant": Object.freeze(["卡牌", "團隊"]),
  }),
});

// Korean remains in update-game-rules.mjs as the legacy Firestore value.
export const translatedGameRules = Object.freeze({
  liars_poker: Object.freeze({
    en: `- Components: The deck uses only Truth and Lie cards. It contains 15 cards for two or three living players, 20 for four, 25 for five, and 30 for six. Even decks split Truth and Lie equally; odd decks contain one extra Truth card. Every living player receives five cards each round, and undealt cards remain hidden. Before each round, only the total counts of Truth and Lie cards are shown.
- Play: On your turn, place 1–3 cards face down and claim they are all Truth cards.
- Bluffing: You may play Lie cards while claiming they are Truth cards.
- Challenge: Call LIAR when you believe the previous player lied, then reveal the cards.
- If even one card is a Lie, the player who played the cards spins the roulette. If every card is Truth, the challenger spins.
- Landing on black means survival; landing on red means death. Each player gets up to three chances. The red area grows after every attempt, and on the third attempt every space except one is red.`,
    "zh-Hans": `- 牌组：只使用真话牌和谎言牌。2或3名存活玩家使用15张，4名使用20张，5名使用25张，6名使用30张。偶数张时真话与谎言各半；奇数张时真话牌多1张。每轮每位存活玩家获得5张牌，未发出的牌全程保持隐藏。每轮发牌前只公开真话牌与谎言牌的总数。
- 出牌：轮到你时盖着打出1~3张牌，并宣称它们都是真话牌。
- 诈唬：你可以把谎言牌当作真话牌打出。
- 质疑：认为上一位玩家在说谎时喊出 LIAR，并翻开这些牌。
- 只要有一张谎言牌，出牌者转动轮盘；全部是真话牌时，质疑者转动轮盘。
- 停在黑色区域即可生存，停在红色区域则死亡。每人最多有三次机会；每次尝试后红色区域都会扩大，第三次只剩一个黑色格。`,
    "zh-Hant": `- 牌組：只使用真話牌和謊言牌。2或3名存活玩家使用15張，4名使用20張，5名使用25張，6名使用30張。偶數張時真話與謊言各半；奇數張時真話牌多1張。每輪每位存活玩家獲得5張牌，未發出的牌全程保持隱藏。每輪發牌前只公開真話牌與謊言牌的總數。
- 出牌：輪到你時蓋著打出1~3張牌，並宣稱它們都是真話牌。
- 詐唬：你可以把謊言牌當作真話牌打出。
- 質疑：認為上一位玩家在說謊時喊出 LIAR，並翻開這些牌。
- 只要有一張謊言牌，出牌者轉動輪盤；全部是真話牌時，質疑者轉動輪盤。
- 停在黑色區域即可生存，停在紅色區域則死亡。每人最多有三次機會；每次嘗試後紅色區域都會擴大，第三次只剩一個黑色格。`,
  }),
  final_call: Object.freeze({
    en: `🃏 Basic Rules

[Goal]
- Final Call is a team game for four players in two teams, or six players in three teams.
- Players sitting opposite each other are teammates. Teams are Red and Blue, with Green added in a six-player game.
- Everyone starts with three hearts. When either teammate loses every heart, both teammates are eliminated and become spectators.

[Cards and Score]
- The deck has 40 cards numbered 1–10 in four colors. Each player receives four cards.
- Your score is the higher of the sum of cards in one color or the sum of cards with one number.
- For the final submission, select one to four cards from your hand to score.

[Turns]
- On your turn, take one card from the deck or the face-up discard pile.
- Exchange it for one card in your hand or discard the drawn card unchanged.
- Each action and final submission has a 30-second limit.

[Calling]
- You may call before drawing a card on your turn.
- After the caller submits a final set, every other player gets one last exchange and then submits a final set.
- When all submissions are complete, the selected cards and scores are revealed.

[Round Result]
- The lowest-scoring player loses one heart. If the caller finishes last, the caller loses two hearts.
- If several players tie for last, all of them lose hearts.
- If the caller submits four cards of the same number, every surviving opponent loses one heart without comparing scores.
- If the deck runs out, the server automatically selects each player's best scoring set and resolves the round.

[Next Round and Victory]
- A surviving player who lost a heart in the previous round starts the next round.
- If several players qualify, the player with the fewest hearts starts; remaining ties use seat order.
- Play continues after a team is eliminated. The last surviving team wins. If all remaining teams are eliminated together, the game is a draw.`,
    "zh-Hans": `🃏 基本规则

[游戏目标]
- Final Call 是团队卡牌游戏：4人分为2队，或6人分为3队。
- 相对而坐的玩家为队友，队伍分为红队、蓝队；6人游戏还会加入绿队。
- 所有人以3颗心开始。任一队员失去全部心时，两名队员都被淘汰并进入观战。

[卡牌与分数]
- 牌组由4种颜色、数字1至10的40张牌组成，每位玩家获得4张牌。
- 分数取同色牌数字总和与同数字牌总和中的较高值。
- 最终提交时，从手牌中选择1至4张用于计分。

[回合流程]
- 自己的回合从牌堆或正面朝上的弃牌堆拿取一张牌。
- 用拿到的牌替换一张手牌，或直接弃掉拿到的牌。
- 每个动作和最终提交的限时均为30秒。

[CALL宣言]
- 自己的回合在拿牌前可以宣布 CALL。
- 宣言者提交最终组合后，其他玩家各进行最后一次换牌，再提交最终组合。
- 所有人提交后，公开所选卡牌和分数。

[回合判定]
- 最低分玩家失去1颗心；如果CALL宣言者排名最后，则失去2颗心。
- 多人并列最后时，这些玩家都会失去心。
- CALL宣言者提交4张相同数字的牌时，无需比较分数，所有仍存活的对手各失去1颗心。
- 牌堆耗尽时，服务器自动为每位玩家选择最高分组合并判定回合。

[下一回合与胜利]
- 上一回合失去心且仍存活的玩家开始下一回合。
- 候选人有多人时，剩余心最少者优先，再按座位顺序决定。
- 队伍被淘汰后其余队伍继续游戏，最后存活的队伍获胜。如果剩余队伍同时全部淘汰，则为平局。`,
    "zh-Hant": `🃏 基本規則

[遊戲目標]
- Final Call 是團隊卡牌遊戲：4人分為2隊，或6人分為3隊。
- 相對而坐的玩家為隊友，隊伍分為紅隊、藍隊；6人遊戲還會加入綠隊。
- 所有人以3顆心開始。任一隊員失去全部心時，兩名隊員都被淘汰並進入觀戰。

[卡牌與分數]
- 牌組由4種顏色、數字1至10的40張牌組成，每位玩家獲得4張牌。
- 分數取同色牌數字總和與同數字牌總和中的較高值。
- 最終提交時，從手牌中選擇1至4張用於計分。

[回合流程]
- 自己的回合從牌堆或正面朝上的棄牌堆拿取一張牌。
- 用拿到的牌替換一張手牌，或直接棄掉拿到的牌。
- 每個動作和最終提交的限時均為30秒。

[CALL宣言]
- 自己的回合在拿牌前可以宣布 CALL。
- 宣言者提交最終組合後，其他玩家各進行最後一次換牌，再提交最終組合。
- 所有人提交後，公開所選卡牌和分數。

[回合判定]
- 最低分玩家失去1顆心；如果CALL宣言者排名最後，則失去2顆心。
- 多人並列最後時，這些玩家都會失去心。
- CALL宣言者提交4張相同數字的牌時，無需比較分數，所有仍存活的對手各失去1顆心。
- 牌堆耗盡時，伺服器自動為每位玩家選擇最高分組合並判定回合。

[下一回合與勝利]
- 上一回合失去心且仍存活的玩家開始下一回合。
- 候選人有多人時，剩餘心最少者優先，再按座位順序決定。
- 隊伍被淘汰後其餘隊伍繼續遊戲，最後存活的隊伍獲勝。如果剩餘隊伍同時全部淘汰，則為平局。`,
  }),
});
