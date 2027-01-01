import 'package:flutter/material.dart';
import 'package:game_kit/analytics/usage_telemetry.dart';
import 'package:game_kit/mosi_ui/mosi_text.dart';
import 'package:game_kit/rulebook/game_rule_summary.dart';
import 'package:game_yut/src/hanok/copy.dart';
import 'package:game_yut/src/hanok/parts.dart';
import 'package:game_yut/src/hanok/theme.dart';
import 'package:game_yut/src/rules.dart';
import 'package:game_yut/src/theme.dart';
import 'package:game_yut/src/view.dart';

/// 윷놀이·전략 윷놀이 규칙 요약판의 색입니다.
final GameRulePalette hanokRulePalette = GameRulePalette(
  ground: HanokColors.paper,
  panel: HanokColors.pale,
  line: HanokColors.ink,
  fg: HanokColors.ink,
  dim: HanokColors.ink.withValues(alpha: .9),
  accent: HanokColors.button,
  button: HanokColors.button,
  buttonFg: HanokColors.paper,
  tutorialBg: HanokColors.ink,
  tutorialFg: HanokColors.paper,
  badgeBg: HanokColors.button,
  badgeFg: HanokColors.paper,
  hairline: HanokColors.ink.withValues(alpha: .2),
  shadow: HanokColors.ink,
);

class HanokTabletRules extends StatelessWidget {
  const HanokTabletRules({super.key, required this.gameId});
  final String gameId;

  @override
  Widget build(BuildContext context) => UsageTelemetryView(
    event: MosigameAnalyticsEvent.rulebookOpen,
    gameId: gameId,
    device: 'tablet',
    child: TabletGameRuleSummary(
      palette: hanokRulePalette,
      content: (size) => hanokRuleContent(gameId, size),
    ),
  );
}

class HanokPhoneRules extends StatelessWidget {
  const HanokPhoneRules({super.key, required this.gameId});
  final String gameId;

  @override
  Widget build(BuildContext context) => UsageTelemetryView(
    event: MosigameAnalyticsEvent.rulebookOpen,
    gameId: gameId,
    device: 'phone',
    child: PhoneGameRuleSummary(
      palette: hanokRulePalette,
      content: (size) => hanokRuleContent(gameId, size),
    ),
  );
}

GameRuleSummaryContent hanokRuleContent(String gameId, GameRuleSize size) =>
    gameId == 'yut' ? _classic(size) : _strategy(size);

double _pick(GameRuleSize size, double tablet, double portrait, double land) =>
    switch (size) {
      GameRuleSize.tablet => tablet,
      GameRuleSize.phonePortrait => portrait,
      _ => land,
    };

Widget _sticks(List<bool> flats, double width, {bool backDo = false}) => Row(
  mainAxisSize: MainAxisSize.min,
  children: [
    for (final (i, flat) in flats.indexed)
      Padding(
        padding: EdgeInsets.symmetric(horizontal: width * .14),
        child: HanokStickIcon(
          flat: flat,
          width: width,
          backDo: backDo && i == 0,
        ),
      ),
  ],
);

Widget _hats(List<YutTeam> teams, double size, {double gap = .15}) => Row(
  mainAxisSize: MainAxisSize.min,
  children: [
    for (final team in teams)
      Padding(
        padding: EdgeInsets.symmetric(horizontal: size * gap / 2),
        child: HanokHatIcon(team: team, size: size),
      ),
  ],
);

/// 잡는 말이 상대 말을 밀어내는 그림입니다.
Widget _capture(double size) => SizedBox(
  width: size * 2.3,
  height: size * 1.3,
  child: Stack(
    children: [
      Positioned(
        left: 0,
        bottom: 0,
        child: HanokHatIcon(team: YutTeam.east, size: size),
      ),
      Positioned(
        right: 0,
        top: 0,
        child: Opacity(
          opacity: .75,
          child: HanokHatIcon(team: YutTeam.south, size: size * .8),
        ),
      ),
      Positioned(
        left: size * .92,
        top: size * .22,
        child: Icon(
          Icons.arrow_outward_rounded,
          size: size * .6,
          color: HanokColors.button,
        ),
      ),
    ],
  ),
);

GameRuleNote _mustKnow(GameRuleSize size, {required bool strategy}) =>
    GameRuleNote(
      art: MosiText(
        '${YutCopy.result(YutResult.yut)}·${YutCopy.result(YutResult.mo)}',
        style: HanokText.brush(_pick(size, 34, 26, 22)),
      ),
      title: yutText('윷·모는 한 번 더', 'Yut and Mo go again', '柶、模再来一次', '柶、模再來一次'),
      body: strategy
          ? yutText(
              '뒷면 1빽도 · 2개 · 3걸 · 4윷 · 0모',
              'Backs up: 1 Back-do, 2 Gae, 3 Geol, 4 Yut, 0 Mo',
              '反面 1退道 · 2开 · 3杰 · 4柶 · 0模',
              '反面 1退道 · 2開 · 3傑 · 4柶 · 0模',
            )
          : yutText(
              '도1·개2·걸3·윷4·모5칸, 빽도는 뒤로 1칸',
              'Do 1, Gae 2, Geol 3, Yut 4, Mo 5, Back-do 1 back',
              '道1·开2·杰3·柶4·模5格，退道后退1格',
              '道1·開2·傑3·柶4·模5格，退道後退1格',
            ),
    );

String _title(GameRuleSize size, String text) =>
    size == GameRuleSize.tablet ? text : '';

GameRuleSummaryContent _classic(GameRuleSize size) {
  final stick = _pick(size, 26, 15, 14), hat = _pick(size, 56, 34, 30);
  return GameRuleSummaryContent(
    start: GameRuleStep(
      label: size == GameRuleSize.tablet ? GameRuleCopy.start : null,
      art: _hats(const [YutTeam.east, YutTeam.east], hat),
      title: yutText('말 2개씩 받기', 'Two pieces each', '每人2枚棋子', '每人2枚棋子'),
      body: yutText(
        '모두 출발점 밖에서 시작해요',
        'Everyone starts off the board',
        '都从起点外开始',
        '都從起點外開始',
      ),
    ),
    turn: GameRuleChoice(
      label: _title(
        size,
        yutText(
          '내 차례에는 둘 중 하나로 던져요',
          'On your turn, throw one of two ways',
          '轮到你时，两种方式任选其一',
          '輪到你時，兩種方式任選其一',
        ),
      ),
      options: [
        GameRuleStep(
          art: Icon(
            Icons.vibration_rounded,
            size: _pick(size, 84, 52, 48),
            color: HanokColors.ink,
          ),
          title: yutText('흔들기', 'Shake', '摇动', '搖動'),
          body: yutText(
            '멈추면 던져져요\n3초가 넘으면 낙!',
            'Stop to throw\nPast 3s it is out!',
            '停下就掷出\n超过3秒算落！',
            '停下就擲出\n超過3秒算落！',
          ),
        ),
        GameRuleStep(
          art: Icon(
            Icons.touch_app_rounded,
            size: _pick(size, 84, 52, 48),
            color: HanokColors.ink,
          ),
          title: yutText('꾹 누르기', 'Press and hold', '长按', '長按'),
          body: yutText(
            '손을 떼면 던져져요\n3초가 넘으면 낙!',
            'Let go to throw\nPast 3s it is out!',
            '松手就掷出\n超过3秒算落！',
            '鬆手就擲出\n超過3秒算落！',
          ),
        ),
      ],
    ),
    result: GameRuleStep(
      label: size == GameRuleSize.tablet
          ? yutText('나온 만큼 움직여요', 'Then move', '按结果移动', '按結果移動')
          : null,
      art: _sticks(const [true, true, false, true], stick, backDo: true),
      title: yutText(
        '폰에서 말 고르기',
        'Pick a piece on your phone',
        '在手机上选棋子',
        '在手機上選棋子',
      ),
      body: yutText(
        '결과와 말을 고르면\n판에서 움직여요',
        'It moves on the board',
        '选好后棋盘上会移动',
        '選好後棋盤上會移動',
      ),
    ),
    notes: [
      _mustKnow(size, strategy: false),
      GameRuleNote(
        art: _capture(_pick(size, 34, 24, 20)),
        title: yutText(
          '잡으면 한 번 더',
          'Catch for one more throw',
          '吃子再来一次',
          '吃子再來一次',
        ),
        body: yutText(
          '잡힌 말은 처음으로 돌아가요. 모서리에 멈추면 지름길로 가요',
          'Caught pieces start over. Stop on a corner to take the shortcut',
          '被吃的棋子回到起点。停在角上可走捷径',
          '被吃的棋子回到起點。停在角上可走捷徑',
        ),
      ),
      GameRuleNote(
        art: _hats(const [YutTeam.east, YutTeam.east], _pick(size, 34, 24, 20)),
        title: yutText(
          '말 2개를 먼저 내보내세요',
          'Bring both pieces home first',
          '先让2枚棋子到家',
          '先讓2枚棋子到家',
        ),
        body: yutText(
          '들어온 순서대로 등수가 정해져요',
          'Ranks follow the order you finish',
          '按到家顺序决定名次',
          '按到家順序決定名次',
        ),
      ),
    ],
  );
}

GameRuleSummaryContent _strategy(GameRuleSize size) {
  final stick = _pick(size, 30, 17, 16), hat = _pick(size, 26, 26, 22);
  return GameRuleSummaryContent(
    start: GameRuleStep(
      label: size == GameRuleSize.tablet ? GameRuleCopy.start : null,
      art: _hats(const [
        YutTeam.blue,
        YutTeam.blue,
        YutTeam.white,
        YutTeam.white,
      ], hat),
      title: yutText(
        '마주 앉은 둘이 한 팀',
        'Teams sit face to face',
        '对坐两人为一队',
        '對坐兩人為一隊',
      ),
      body: yutText(
        '팀마다 말 4개를 함께 써요',
        'Each team shares four pieces',
        '每队共用4枚棋子',
        '每隊共用4枚棋子',
      ),
    ),
    turn: GameRuleChoice(
      label: _title(
        size,
        yutText(
          '매 차례 네 명 모두, 몰래 둘 중 하나',
          'Every turn, all four secretly pick one',
          '每回合四人都秘密二选一',
          '每回合四人都秘密二選一',
        ),
      ),
      options: [
        GameRuleStep(
          art: HanokStickIcon(flat: false, width: stick),
          title: HanokCopy.frontSide,
          body: yutText('× 무늬가 위로', '× side up', '× 花纹朝上', '× 花紋朝上'),
        ),
        GameRuleStep(
          art: HanokStickIcon(flat: true, width: stick),
          title: HanokCopy.backSide,
          body: yutText('평평한 면이 위로', 'Flat side up', '平面朝上', '平面朝上'),
        ),
      ],
    ),
    result: GameRuleStep(
      label: size == GameRuleSize.tablet
          ? yutText('한꺼번에 공개', 'All at once', '同时公开', '同時公開')
          : null,
      art: _sticks(const [true, false, true, true], stick * .8),
      title: yutText(
        '뒷면 수만큼 움직여요',
        'Backs decide the move',
        '按反面数量移动',
        '按反面數量移動',
      ),
      body: yutText(
        '상대 차례에도 골라서\n막을 수 있어요',
        'Block the other team\non their turn',
        '对方回合也能阻挡',
        '對方回合也能阻擋',
      ),
    ),
    notes: [
      _mustKnow(size, strategy: true),
      GameRuleNote(
        art: _capture(_pick(size, 34, 24, 20)),
        title: yutText(
          '잡으면 한 번 더',
          'Catch for one more turn',
          '吃子再来一次',
          '吃子再來一次',
        ),
        body: yutText(
          '잡힌 말은 처음으로 돌아가요. 모서리에 멈추면 지름길로 가요',
          'Caught pieces start over. Stop on a corner to take the shortcut',
          '被吃的棋子回到起点。停在角上可走捷径',
          '被吃的棋子回到起點。停在角上可走捷徑',
        ),
      ),
      GameRuleNote(
        art: _hats(const [YutTeam.blue, YutTeam.blue], _pick(size, 34, 24, 20)),
        title: yutText(
          '말 2개를 먼저 내보내세요',
          'Bring two pieces home first',
          '先让2枚棋子到家',
          '先讓2枚棋子到家',
        ),
        body: yutText(
          '천국 칸에 멈추면 바로 도착, 지옥 칸에 멈추면 처음부터 다시예요',
          'Heaven brings a piece straight home. Hell sends it back to the start',
          '停在天堂直接到家，停在地狱回到起点',
          '停在天堂直接到家，停在地獄回到起點',
        ),
      ),
    ],
  );
}
