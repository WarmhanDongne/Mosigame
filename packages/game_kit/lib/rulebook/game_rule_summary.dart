// [game_rule_summary.dart] 게임 안에서 여는 규칙 요약판(룰북 B안)의 공용 뼈대입니다.
//
// 한 화면에 한 판의 흐름을 모두 보여 줍니다. 넘김·스크롤이 없습니다.
//
//   ① 시작  →  ② 내 차례에 고르는 것(또는)  →  ③ 결과
//   ─────────────────────────────────────────────
//   꼭 알아야 할 규칙  │  마지막까지 살아남으세요
//   [게임 설명 다시 보기]                  [알겠어요]
//
// - 단계마다 머리글이 있습니다(① 게임 시작 · ② 내 차례에는 … · ③ 결과).
// - 번호 동그라미와 '게임 설명 다시 보기'는 태블릿에만 둡니다. 휴대폰은
//   머리글만 남기고, 아래에는 '알겠어요' 하나를 고정 폭으로 오른쪽에 둡니다.
// - 설명 글씨는 본문에 가깝게 진하고(투명도 .94) 크게 씁니다.
// - 칸은 상자로 감싸지 않고 가는 선으로만 나눕니다.
// - 색은 로비의 게임 색(MosiGameArt.detailTheme)에서 가져옵니다.
// - 그림은 각 게임의 실제 위젯(카드·버튼·프로필)을 그대로 씁니다.
// - 게임 패키지는 [GameRuleSummaryContent]만 크기별로 만들어 넘깁니다.
//
// 디자인 규칙 전체는 docs/design/GAME_RULEBOOK_GUIDE.md에 있습니다.

// ========================[ import ]==========================
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:game_kit/mosi_ui/mosi_focusable.dart';
import 'package:game_kit/localization/game_locale.dart';
import 'package:game_kit/models/game_room_context.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:game_kit/mosi_ui/mosi_game_modal.dart';
import 'package:game_kit/mosi_ui/mosi_text.dart';
import 'package:game_kit/tutorial/game_tutorial.dart';

// ============================================================

/// 요약판이 그려지는 자리입니다. 게임은 자리마다 그림 크기를 고릅니다.
enum GameRuleSize { tablet, phonePortrait, phoneLandscape }

/// 요약판 색입니다. 로비 게임 색([MosiShelfTheme])에서 만듭니다.
class GameRulePalette {
  const GameRulePalette({
    required this.ground,
    required this.panel,
    required this.line,
    required this.fg,
    required this.dim,
    required this.accent,
    required this.button,
    required this.buttonFg,
    required this.tutorialBg,
    required this.tutorialFg,
    required this.badgeBg,
    required this.badgeFg,
    required this.hairline,
    required this.shadow,
  });

  /// 로비 색을 그대로 옮깁니다. 게임마다 다른 자리만 덮어씁니다.
  factory GameRulePalette.fromShelf(
    MosiShelfTheme theme, {
    Color? accent,
    Color? tutorialBg,
    Color? tutorialFg,
    Color? badgeBg,
    Color? badgeFg,
    Color? shadow,
    double hairlineAlpha = .22,
    double dimAlpha = .94,
  }) {
    final resolvedAccent = accent ?? theme.accB;
    return GameRulePalette(
      ground: theme.ground,
      panel: Color.lerp(theme.ground, theme.fg, .08)!,
      line: theme.deep,
      fg: theme.fg,
      // 로비의 fgDim은 작은 설명에 쓰기엔 너무 연해서 본문 색에 가깝게 씁니다.
      dim: theme.fg.withValues(alpha: dimAlpha),
      accent: resolvedAccent,
      button: theme.btnBg,
      buttonFg: theme.btnFg,
      tutorialBg: tutorialBg ?? resolvedAccent,
      tutorialFg: tutorialFg ?? theme.deep,
      badgeBg: badgeBg ?? theme.btnBg,
      badgeFg: badgeFg ?? theme.btnFg,
      hairline: theme.fg.withValues(alpha: hairlineAlpha),
      shadow: shadow ?? resolvedAccent,
    );
  }

  /// 판 바탕입니다.
  final Color ground;

  /// 닫기 버튼처럼 바탕보다 한 단 밝은 면입니다.
  final Color panel;

  /// 테두리·버튼 그림자입니다.
  final Color line;
  final Color fg;
  final Color dim;

  /// 단계 이름·화살표·'또는'·강조 숫자입니다.
  final Color accent;

  /// '알겠어요'입니다.
  final Color button;
  final Color buttonFg;

  /// '게임 설명 다시 보기'입니다. '알겠어요'와 다른 색이어야 합니다.
  final Color tutorialBg;
  final Color tutorialFg;

  /// ①②③ 번호입니다.
  final Color badgeBg;
  final Color badgeFg;

  /// 칸을 나누는 가는 선입니다.
  final Color hairline;

  /// 태블릿 판의 그림자입니다.
  final Color shadow;
}

/// 단계 하나입니다(그림 + 제목 + 한두 줄 설명).
class GameRuleStep {
  const GameRuleStep({
    required this.art,
    required this.title,
    required this.body,
    this.label,
  });

  final Widget art;
  final String title;

  /// ①·③ 위 머리글입니다(예: '게임 시작'). ②의 [GameRuleChoice.label]과 같은
  /// 자리에 그립니다. 휴대폰 세로는 줄마다 제목이 있어 쓰지 않습니다.
  final String? label;

  /// 줄바꿈은 공백 단위로 균형을 맞추며 화면 폭에 따라 자동 처리합니다.
  final String body;
}

/// ② 내 차례에 고르는 것입니다. 선택지 사이에 '또는'이 들어갑니다.
class GameRuleChoice {
  const GameRuleChoice({
    required this.label,
    required this.options,
    this.artHeight,
    this.link,
  });

  final String label;
  final List<GameRuleStep> options;

  /// 칸 사이 동그라미의 글자입니다. 비우면 '또는'입니다.
  final String? link;

  /// 그림 칸 높이를 자리 기본값 대신 씁니다(그림이 큰 게임).
  final double? artHeight;
}

/// 한 자리(태블릿·휴대폰 세로·가로)에 그릴 요약판 내용입니다.
class GameRuleSummaryContent {
  const GameRuleSummaryContent({
    required this.start,
    required this.turn,
    required this.result,
    required this.notes,
  });

  final GameRuleStep start;
  final GameRuleChoice turn;
  final GameRuleStep result;

  /// 아래 칸들입니다. 태블릿·휴대폰 가로는 옆으로(세로선), 세로는 아래로(가로선).
  final List<Widget> notes;
}

typedef GameRuleContentBuilder =
    GameRuleSummaryContent Function(GameRuleSize size);

/// 요약판 안의 그림·글이 색과 크기를 찾는 곳입니다.
class GameRuleScope extends InheritedWidget {
  const GameRuleScope({
    super.key,
    required this.palette,
    required this.size,
    required super.child,
  });

  final GameRulePalette palette;
  final GameRuleSize size;

  static GameRuleScope of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<GameRuleScope>();
    assert(scope != null, 'GameRuleScope가 없습니다.');
    return scope!;
  }

  bool get isTablet => size == GameRuleSize.tablet;

  /// 단계 제목 글자 크기입니다.
  double get titleSize => switch (size) {
    GameRuleSize.tablet => 18,
    GameRuleSize.phonePortrait => 16,
    GameRuleSize.phoneLandscape => 14,
  };

  /// 설명 글자 크기입니다.
  double get bodySize => switch (size) {
    GameRuleSize.tablet => 15.5,
    GameRuleSize.phonePortrait => 14,
    GameRuleSize.phoneLandscape => 12.5,
  };

  TextStyle title({double? size, Color? color}) => MosiFonts.sans(
    size: size ?? titleSize,
    weight: FontWeight.w700,
    color: color ?? palette.fg,
    letterSpacing: -.4,
    height: 1.2,
  );

  TextStyle body({double? size, Color? color}) => MosiFonts.sans(
    size: size ?? bodySize,
    weight: FontWeight.w500,
    color: color ?? palette.dim,
    height: 1.38,
  );

  @override
  bool updateShouldNotify(GameRuleScope oldWidget) =>
      oldWidget.palette != palette || oldWidget.size != size;
}

// ---------------------------------------------------------------------------
// 공용 문구
// ---------------------------------------------------------------------------
abstract final class GameRuleCopy {
  static String get title => GameLocale.select(
    ko: '게임 규칙',
    en: 'Rules',
    zhHans: '游戏规则',
    zhHant: '遊戲規則',
  );

  static String get or =>
      GameLocale.select(ko: '또는', en: 'or', zhHans: '或', zhHant: '或');

  static String get replay => GameLocale.select(
    ko: '게임 설명 다시 보기',
    en: 'Watch the tutorial',
    zhHans: '重看游戏说明',
    zhHant: '重看遊戲說明',
  );

  static String get ok =>
      GameLocale.select(ko: '알겠어요', en: 'Got it', zhHans: '知道了', zhHant: '知道了');

  static String get close =>
      GameLocale.select(ko: '닫기', en: 'Close', zhHans: '关闭', zhHant: '關閉');

  /// ① 머리글입니다.
  static String get start => GameLocale.select(
    ko: '게임 시작',
    en: 'Game start',
    zhHans: '游戏开始',
    zhHant: '遊戲開始',
  );

  static String get survive => GameLocale.select(
    ko: '마지막까지 살아남으세요',
    en: 'Survive to the end',
    zhHans: '坚持到最后',
    zhHant: '堅持到最後',
  );
}

/// 게임 안에서 튜토리얼을 다시 엽니다. 요약판 위에 쌓이고, 끝나면 돌아옵니다.
Future<void> replayGameTutorial(
  BuildContext context, {
  required GameTutorial tutorial,
  required GameTutorialStandaloneDevice device,
  String uid = '',
}) async {
  await showStandaloneGameTutorial(
    context: context,
    uid: uid,
    tutorial: tutorial,
    device: device,
  );
}

/// 태블릿 룰북에서 방 전체가 함께 보는 튜토리얼을 엽니다.
Future<bool> replayRoomGameTutorial(
  BuildContext context, {
  required GameRoomContext provider,
  required GameTutorial tutorial,
}) {
  final roomCode = provider.roomCode;
  if (roomCode == null) return Future<bool>.value(false);
  return showSharedRoomGameTutorial(
    context: context,
    roomCode: roomCode,
    tutorial: tutorial,
    playBackgroundMusic: false,
    players: [
      for (final player in provider.players)
        if (player.isActive && player.isPlayer)
          TutorialPlayer(
            uid: player.uid,
            nickname: player.nickname,
            characterId: player.characterId,
            seatIndex: player.seatIndex,
          ),
    ],
  );
}

// ===========================================================================
// 태블릿 요약판 (1040×680)
// ===========================================================================
class TabletGameRuleSummary extends StatelessWidget {
  const TabletGameRuleSummary({
    super.key,
    required this.palette,
    required this.content,
    this.onReplayTutorial,
  });

  final GameRulePalette palette;
  final GameRuleContentBuilder content;
  final VoidCallback? onReplayTutorial;

  @override
  Widget build(BuildContext context) {
    final data = content(GameRuleSize.tablet);
    return MosiGameModalFrame(
      key: const Key('tablet-rule-summary-fullscreen'),
      theme: MosiGameModalTheme.fallback,
      fullscreen: true,
      padding: const EdgeInsets.fromLTRB(28, 24, 28, 24),
      semanticLabel: GameRuleCopy.title,
      background: palette.ground,
      borderColor: palette.line,
      shadowColor: palette.shadow,
      textColor: palette.fg,
      child: GameRuleScope(
        palette: palette,
        size: GameRuleSize.tablet,
        child: Builder(
          builder: (context) {
            final scope = GameRuleScope.of(context);
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Header(fontSize: 32, closeSize: 44),
                const SizedBox(height: 16),
                // 머리글이 같은 높이에 오도록 위로 맞추고, 화살표만 그림 높이에 둡니다.
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 80,
                      child: _StepColumn(
                        number: 1,
                        step: data.start,
                        artHeight: 142,
                        badgeSize: 26,
                        labelSize: 17,
                      ),
                    ),
                    _Arrow(color: palette.accent, top: 104),
                    Expanded(
                      flex: 210,
                      child: _ChoiceBlock(
                        choice: data.turn,
                        artHeight: 120,
                        orbSize: 48,
                        labelSize: 17,
                        badgeSize: 26,
                      ),
                    ),
                    _Arrow(color: palette.accent, top: 104),
                    Expanded(
                      flex: 100,
                      child: _StepColumn(
                        number: 3,
                        step: data.result,
                        artHeight: 142,
                        badgeSize: 26,
                        labelSize: 17,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                GameRuleLine.horizontal(color: scope.palette.hairline),
                const SizedBox(height: 4),
                Expanded(
                  child: _NotesRow(notes: data.notes, flexes: const [135, 100]),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    if (onReplayTutorial != null)
                      SizedBox(
                        width: 252,
                        child: _TutorialButton(
                          height: 56,
                          fontSize: 17,
                          onPressed: onReplayTutorial!,
                        ),
                      ),
                    const Spacer(),
                    SizedBox(
                      width: 168,
                      child: _OkButton(height: 56, fontSize: 17),
                    ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

// ===========================================================================
// 휴대폰 요약판 (전체 화면 · 안쪽 내용은 세로 366×726/가로 720×351 비율 유지)
// ===========================================================================
class PhoneGameRuleSummary extends StatelessWidget {
  const PhoneGameRuleSummary({
    super.key,
    required this.palette,
    required this.content,
    this.onReplayTutorial,
  });

  static const Size portraitSize = Size(366, 726);
  static const Size landscapeSize = Size(720, 351);

  final GameRulePalette palette;
  final GameRuleContentBuilder content;
  final VoidCallback? onReplayTutorial;

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.sizeOf(context);
    final landscape = screen.width > screen.height;
    final design = landscape ? landscapeSize : portraitSize;
    final size = landscape
        ? GameRuleSize.phoneLandscape
        : GameRuleSize.phonePortrait;
    final data = content(size);
    final safe = MediaQuery.paddingOf(context);
    final buttonHeight = landscape ? 40.0 : 48.0;
    const buttonWidth = 136.0;
    const buttonGap = 14.0;
    final designContentSize = Size(
      design.width - 28,
      // 기존 판에서 본문이 쓰던 기준 높이는 그대로 둡니다. 실제 화면에서는
      // FittedBox가 아래 고정 버튼과의 간격까지 포함해 알맞게 줄입니다.
      design.height - 24 - buttonHeight,
    );

    return Semantics(
      scopesRoute: true,
      namesRoute: true,
      label: GameRuleCopy.title,
      explicitChildNodes: true,
      child: Container(
        key: const Key('phone-rule-summary-fullscreen'),
        width: screen.width,
        height: screen.height,
        padding: EdgeInsets.fromLTRB(
          14 + safe.left,
          12 + safe.top,
          14 + safe.right,
          12 + safe.bottom,
        ),
        decoration: BoxDecoration(
          color: palette.ground,
          border: Border.all(color: palette.line, width: 3),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: GameRuleScope(
            palette: palette,
            size: size,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final replayWidth = math.min(300.0, constraints.maxWidth);
                return Stack(
                  children: [
                    Positioned.fill(
                      bottom: buttonHeight + buttonGap,
                      child: FittedBox(
                        fit: BoxFit.contain,
                        alignment: Alignment.topCenter,
                        child: SizedBox.fromSize(
                          size: designContentSize,
                          child: landscape
                              ? _PhoneLandscapeBody(data: data)
                              : _PhonePortraitBody(data: data),
                        ),
                      ),
                    ),
                    Positioned(
                      right: 0,
                      bottom: 0,
                      width: onReplayTutorial == null
                          ? buttonWidth
                          : replayWidth,
                      child: _PhoneButtons(
                        height: buttonHeight,
                        onReplayTutorial: onReplayTutorial,
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _PhonePortraitBody extends StatelessWidget {
  const _PhonePortraitBody({required this.data});

  final GameRuleSummaryContent data;

  @override
  Widget build(BuildContext context) {
    final scope = GameRuleScope.of(context);
    final line = GameRuleLine.horizontal(color: scope.palette.hairline);
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.topCenter,
      child: SizedBox(
        width: PhoneGameRuleSummary.portraitSize.width - 28,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Header(fontSize: 24, closeSize: 36),
            const SizedBox(height: 6),
            _StepRow(step: data.start),
            line,
            _ChoiceBlock(
              choice: data.turn,
              artHeight: 70,
              orbSize: 42,
              labelSize: 15,
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
            ),
            line,
            _StepRow(step: data.result),
            for (final note in data.notes) ...[
              line,
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                child: note,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _PhoneLandscapeBody extends StatelessWidget {
  const _PhoneLandscapeBody({required this.data});

  final GameRuleSummaryContent data;

  @override
  Widget build(BuildContext context) {
    final scope = GameRuleScope.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Header(fontSize: 22, closeSize: 32),
        const SizedBox(height: 6),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 85,
              child: _StepColumn(
                number: 1,
                step: data.start,
                artHeight: 60,
                labelSize: 13.5,
                padding: const EdgeInsets.fromLTRB(8, 4, 8, 6),
              ),
            ),
            _Arrow(color: scope.palette.accent, size: 14, top: 50),
            Expanded(
              flex: 200,
              child: _ChoiceBlock(
                choice: data.turn,
                artHeight: 64,
                orbSize: 36,
                labelSize: 13.5,
                padding: const EdgeInsets.fromLTRB(10, 4, 10, 6),
              ),
            ),
            _Arrow(color: scope.palette.accent, size: 14, top: 50),
            Expanded(
              flex: 105,
              child: _StepColumn(
                number: 3,
                step: data.result,
                artHeight: 60,
                labelSize: 13.5,
                padding: const EdgeInsets.fromLTRB(8, 4, 8, 6),
              ),
            ),
          ],
        ),
        GameRuleLine.horizontal(color: scope.palette.hairline),
        Expanded(
          child: _NotesRow(
            notes: data.notes,
            flexes: const [130, 110],
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          ),
        ),
      ],
    );
  }
}

/// 휴대폰 오른쪽 아래 고정 버튼입니다.
class _PhoneButtons extends StatelessWidget {
  const _PhoneButtons({required this.height, this.onReplayTutorial});

  final double height;
  final VoidCallback? onReplayTutorial;

  @override
  Widget build(BuildContext context) {
    final ok = _OkButton(height: height, fontSize: 15);
    if (onReplayTutorial == null) return ok;
    return Row(
      children: [
        Expanded(
          child: _TutorialButton(
            height: height,
            fontSize: 15,
            onPressed: onReplayTutorial!,
          ),
        ),
        const SizedBox(width: 10),
        SizedBox(width: 104, child: ok),
      ],
    );
  }
}

// ===========================================================================
// 조각들
// ===========================================================================
class _Header extends StatelessWidget {
  const _Header({required this.fontSize, required this.closeSize});

  final double fontSize;
  final double closeSize;

  @override
  Widget build(BuildContext context) {
    final scope = GameRuleScope.of(context);
    final palette = scope.palette;
    // 닫기는 아래 확인 버튼과 판 바깥 누르기로 합니다. 위쪽 X 버튼은 두지 않습니다.
    return Row(
      children: [
        Expanded(
          child: MosiFitText(
            GameRuleCopy.title,
            style: MosiFonts.sans(
              size: fontSize,
              weight: FontWeight.w700,
              color: palette.fg,
              letterSpacing: -1,
            ),
            alignment: Alignment.centerLeft,
          ),
        ),
      ],
    );
  }
}

/// ①②③ 번호입니다.
class GameRuleBadge extends StatelessWidget {
  const GameRuleBadge({super.key, required this.number, this.size = 26});

  final int number;
  final double size;

  @override
  Widget build(BuildContext context) {
    final palette = GameRuleScope.of(context).palette;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: palette.badgeBg, shape: BoxShape.circle),
      child: MosiText(
        '$number',
        style: MosiFonts.sans(
          size: size >= 24 ? 13 : 12,
          weight: FontWeight.w700,
          color: palette.badgeFg,
        ),
      ),
    );
  }
}

/// 칸을 나누는 가는 선입니다.
class GameRuleLine extends StatelessWidget {
  const GameRuleLine.horizontal({super.key, required this.color})
    : vertical = false;
  const GameRuleLine.vertical({super.key, required this.color})
    : vertical = true;

  final Color color;
  final bool vertical;

  @override
  Widget build(BuildContext context) => vertical
      ? Container(width: 1, color: color)
      : Container(height: 1, color: color);
}

class _Arrow extends StatelessWidget {
  const _Arrow({required this.color, this.size = 20, this.top = 0});

  final Color color;
  final double size;

  /// 단계 칸 위에서부터 그림 가운데까지의 거리입니다.
  final double top;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(2, top, 2, 0),
    child: Icon(Icons.arrow_forward_rounded, color: color, size: size),
  );
}

/// 단계 머리글 줄입니다. 태블릿은 번호 동그라미를 앞에 붙입니다.
class _StepHeading extends StatelessWidget {
  const _StepHeading({
    required this.number,
    required this.label,
    required this.size,
    this.badgeSize,
  });

  final int number;
  final String? label;
  final double size;

  /// 비우면 번호 없이 머리글만 씁니다(휴대폰).
  final double? badgeSize;

  @override
  Widget build(BuildContext context) {
    final scope = GameRuleScope.of(context);
    final text = label;
    return Row(
      children: [
        if (badgeSize != null) ...[
          GameRuleBadge(number: number, size: badgeSize!),
          if (text != null) const SizedBox(width: 8),
        ],
        if (text != null)
          Expanded(
            child: MosiBalancedText(
              text,
              maxLines: 2,
              style: scope.title(size: size, color: scope.palette.accent),
            ),
          ),
      ],
    );
  }
}

/// ①·③ — 위에 머리글, 그림, 제목·설명(태블릿·휴대폰 가로).
class _StepColumn extends StatelessWidget {
  const _StepColumn({
    required this.number,
    required this.step,
    required this.artHeight,
    required this.labelSize,
    this.badgeSize,
    this.padding = const EdgeInsets.fromLTRB(12, 10, 12, 14),
  });

  final int number;
  final GameRuleStep step;
  final double artHeight;
  final double labelSize;
  final double? badgeSize;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final scope = GameRuleScope.of(context);
    final hasHeading = badgeSize != null || step.label != null;
    return Padding(
      padding: padding,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (hasHeading) ...[
            _StepHeading(
              number: number,
              label: step.label,
              size: labelSize,
              badgeSize: badgeSize,
            ),
            SizedBox(height: scope.isTablet ? 10 : 5),
          ],
          SizedBox(
            height: artHeight,
            child: Center(child: step.art),
          ),
          SizedBox(height: scope.isTablet ? 10 : 5),
          MosiBalancedText(
            step.title,
            textAlign: TextAlign.center,
            maxLines: 2,
            style: scope.title(),
          ),
          const SizedBox(height: 4),
          _RuleBodyText(
            step.body,
            textAlign: TextAlign.center,
            maxLines: 2,
            style: scope.body(),
          ),
        ],
      ),
    );
  }
}

/// ①·③ — 왼쪽에 그림, 오른쪽에 제목·설명(휴대폰 세로).
class _StepRow extends StatelessWidget {
  const _StepRow({required this.step});

  final GameRuleStep step;

  @override
  Widget build(BuildContext context) {
    final scope = GameRuleScope.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 96),
            child: Center(child: step.art),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                MosiBalancedText(step.title, maxLines: 2, style: scope.title()),
                const SizedBox(height: 2),
                _RuleBodyText(step.body, maxLines: 2, style: scope.body()),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 명시한 줄바꿈과 단어를 보존하며 실제 표시 폰트로 전체 문장을 측정합니다.
/// 지정 줄 수를 넘으면 크기를 줄여 마지막 문장이 잘리지 않게 합니다.
class _RuleBodyText extends StatelessWidget {
  const _RuleBodyText(
    this.data, {
    required this.maxLines,
    required this.style,
    this.textAlign,
  });

  final String data;
  final int maxLines;
  final TextStyle style;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final protectedData =
            Localizations.maybeLocaleOf(context)?.languageCode == 'zh'
            ? data
            : mosiKeepWords(data);
        final effectiveStyle = DefaultTextStyle.of(
          context,
        ).style.merge(style).copyWith(inherit: false);
        final fontSize = effectiveStyle.fontSize;
        var fittedStyle = effectiveStyle;
        if (fontSize != null &&
            fontSize > 0 &&
            constraints.maxWidth.isFinite &&
            constraints.maxWidth > 0) {
          final textScaler = MediaQuery.textScalerOf(context);
          final locale = Localizations.maybeLocaleOf(context);
          final targetWidth = math.max(0.0, constraints.maxWidth - .5);

          bool fits(double candidate) {
            final candidateStyle = effectiveStyle.copyWith(fontSize: candidate);
            final painter = TextPainter(
              text: TextSpan(text: protectedData, style: candidateStyle),
              textDirection: Directionality.of(context),
              textScaler: textScaler,
              locale: locale,
              maxLines: maxLines,
            )..layout(maxWidth: targetWidth);
            final fits =
                !painter.didExceedMaxLines &&
                painter.computeLineMetrics().every(
                  (line) => line.width <= targetWidth,
                ) &&
                (!constraints.maxHeight.isFinite ||
                    painter.height <= constraints.maxHeight);
            painter.dispose();
            return fits;
          }

          if (!fits(fontSize)) {
            // 플랫폼 글꼴과 비선형 글자 확대에서도 실제 측정 폭이 들어갈
            // 때까지 찾습니다. 단순 비율 계산은 일부 기기에서 끝 글자가
            // 1px 안팎으로 잘릴 수 있어 이분 탐색으로 안전 여백을 둡니다.
            var lower = .1;
            var upper = fontSize;
            for (var i = 0; i < 14; i++) {
              final candidate = (lower + upper) / 2;
              if (fits(candidate)) {
                lower = candidate;
              } else {
                upper = candidate;
              }
            }
            fittedStyle = effectiveStyle.copyWith(fontSize: lower);
          }
        }
        return MosiText(
          protectedData,
          style: fittedStyle,
          textAlign: textAlign,
          maxLines: maxLines,
          overflow: TextOverflow.clip,
          semanticsLabel: data.replaceAll('\n', ' '),
        );
      },
    );
  }
}

/// ② — '내 차례에는 둘 중 하나' + 선택지 사이 '또는'.
class _ChoiceBlock extends StatelessWidget {
  const _ChoiceBlock({
    required this.choice,
    required this.artHeight,
    required this.orbSize,
    required this.labelSize,
    this.badgeSize,
    this.padding = const EdgeInsets.fromLTRB(14, 10, 14, 14),
  });

  final GameRuleChoice choice;
  final double artHeight;
  final double orbSize;
  final double labelSize;

  /// 비우면 번호 없이 머리글만 씁니다(휴대폰).
  final double? badgeSize;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final scope = GameRuleScope.of(context);
    final artHeight = choice.artHeight ?? this.artHeight;
    final hasHeading = badgeSize != null || choice.label.isNotEmpty;
    // 선택지가 셋이면 '또는'을 조금 줄여 칸 폭을 지킵니다.
    final orb = choice.options.length > 2 ? orbSize * .72 : orbSize;
    final cells = <Widget>[];
    for (var i = 0; i < choice.options.length; i++) {
      if (i > 0) {
        cells.add(
          SizedBox(
            height: artHeight,
            child: Center(
              child: GameRuleOr(size: orb, label: choice.link),
            ),
          ),
        );
      }
      final option = choice.options[i];
      cells.add(
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                height: artHeight,
                child: Center(child: option.art),
              ),
              SizedBox(height: scope.isTablet ? 8 : 6),
              MosiBalancedText(
                option.title,
                textAlign: TextAlign.center,
                maxLines: 2,
                style: scope.title(),
              ),
              const SizedBox(height: 3),
              _RuleBodyText(
                option.body,
                textAlign: TextAlign.center,
                maxLines: 2,
                style: scope.body(),
              ),
            ],
          ),
        ),
      );
    }
    return Padding(
      padding: padding,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (hasHeading) ...[
            _StepHeading(
              number: 2,
              label: choice.label.isEmpty ? null : choice.label,
              size: labelSize,
              badgeSize: badgeSize,
            ),
            const SizedBox(height: 6),
          ],
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: cells),
        ],
      ),
    );
  }
}

/// 선택지 사이의 '또는' 동그라미입니다.
class GameRuleOr extends StatelessWidget {
  const GameRuleOr({super.key, this.size = 48, this.label});

  final double size;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final palette = GameRuleScope.of(context).palette;
    // 강조색과 선이 둘 다 어두우면 글자가 묻히므로 번호 글자색을 씁니다.
    final blends =
        ThemeData.estimateBrightnessForColor(palette.accent) ==
        ThemeData.estimateBrightnessForColor(palette.line);
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: palette.accent,
        shape: BoxShape.circle,
        border: Border.all(color: palette.line, width: 2),
      ),
      child: MosiText(
        label ?? GameRuleCopy.or,
        style: MosiFonts.sans(
          size: size * .29,
          weight: FontWeight.w700,
          color: blends ? palette.badgeFg : palette.line,
        ),
      ),
    );
  }
}

class _NotesRow extends StatelessWidget {
  const _NotesRow({
    required this.notes,
    required this.flexes,
    this.padding = const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
  });

  final List<Widget> notes;
  final List<int> flexes;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final hairline = GameRuleScope.of(context).palette.hairline;
    final children = <Widget>[];
    for (var i = 0; i < notes.length; i++) {
      if (i > 0) children.add(GameRuleLine.vertical(color: hairline));
      children.add(
        Expanded(
          flex: i < flexes.length ? flexes[i] : 100,
          child: Padding(
            padding: padding,
            // 글이 길어지는 언어에서도 넘치지 않게, 칸보다 크면 줄여서 넣습니다.
            child: LayoutBuilder(
              builder: (context, constraints) => FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: SizedBox(width: constraints.maxWidth, child: notes[i]),
              ),
            ),
          ),
        ),
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    );
  }
}

/// 아래 칸 한 줄: 그림 + 제목 + 설명.
class GameRuleNote extends StatelessWidget {
  const GameRuleNote({
    super.key,
    required this.art,
    required this.title,
    required this.body,
    this.titleSize,
    this.bodySize,
    this.artWidth,
    this.below,
  });

  final Widget art;
  final String title;
  final String body;
  final double? titleSize;
  final double? bodySize;

  /// 여러 줄을 한 칸에 묶을 때 그림 폭을 맞춥니다.
  final double? artWidth;

  /// 설명 아래에 붙이는 작은 줄(팁 등)입니다.
  final Widget? below;

  @override
  Widget build(BuildContext context) {
    final scope = GameRuleScope.of(context);
    final big = scope.isTablet;
    return Row(
      children: [
        artWidth == null
            ? art
            : SizedBox(
                width: artWidth,
                child: Center(child: art),
              ),
        SizedBox(width: big ? 14 : 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              MosiBalancedText(
                title,
                maxLines: 2,
                style: scope.title(
                  size: titleSize ?? (big ? 21 : scope.titleSize + .5),
                ),
              ),
              const SizedBox(height: 3),
              _RuleBodyText(
                body,
                maxLines: 4,
                style: scope.body(
                  size: bodySize ?? (big ? 16 : scope.bodySize),
                ),
              ),
              if (below != null) ...[const SizedBox(height: 4), below!],
            ],
          ),
        ),
      ],
    );
  }
}

/// 작은 꼬리표 + 한 줄(예: 팀 팁)입니다.
class GameRuleTip extends StatelessWidget {
  const GameRuleTip({super.key, required this.tag, required this.text});

  final String tag;
  final String text;

  @override
  Widget build(BuildContext context) {
    final scope = GameRuleScope.of(context);
    final size = scope.isTablet ? 15.5 : 12.0;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
          decoration: BoxDecoration(
            color: scope.palette.line,
            borderRadius: BorderRadius.circular(6),
          ),
          child: MosiText(
            tag,
            style: MosiFonts.sans(
              size: size - 1.5,
              weight: FontWeight.w700,
              color: scope.palette.accent,
            ),
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: _RuleBodyText(
            text,
            maxLines: 4,
            style: scope.body(size: size),
          ),
        ),
      ],
    );
  }
}

class _TutorialButton extends StatelessWidget {
  const _TutorialButton({
    required this.height,
    required this.fontSize,
    required this.onPressed,
  });

  final double height;
  final double fontSize;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final palette = GameRuleScope.of(context).palette;
    final dot = height >= 52 ? 28.0 : 22.0;
    return Semantics(
      button: true,
      label: GameRuleCopy.replay,
      excludeSemantics: true,
      child: MosiFocusable(
        onPressed: onPressed,
        child: GestureDetector(
          onTap: onPressed,
          child: Container(
            height: height,
            decoration: BoxDecoration(
              color: palette.tutorialBg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: palette.line, width: 3),
              boxShadow: [
                BoxShadow(
                  color: MosiPressShadow.color,
                  offset: Offset(height >= 52 ? 5 : 4, height >= 52 ? 5 : 4),
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: dot,
                  height: dot,
                  decoration: BoxDecoration(
                    color: palette.tutorialFg,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.play_arrow_rounded,
                    color: palette.tutorialBg,
                    size: dot * .78,
                  ),
                ),
                const SizedBox(width: 9),
                Flexible(
                  child: MosiFitText(
                    GameRuleCopy.replay,
                    style: MosiFonts.sans(
                      size: fontSize,
                      weight: FontWeight.w700,
                      color: palette.tutorialFg,
                    ),
                    alignment: Alignment.centerLeft,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _OkButton extends StatelessWidget {
  const _OkButton({required this.height, required this.fontSize});

  final double height;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final palette = GameRuleScope.of(context).palette;
    return Semantics(
      button: true,
      label: GameRuleCopy.ok,
      excludeSemantics: true,
      child: MosiFocusable(
        onPressed: () => Navigator.of(context).pop(),
        child: GestureDetector(
          onTap: () => Navigator.of(context).pop(),
          child: Container(
            height: height,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: palette.button,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: palette.line, width: 3),
              boxShadow: [
                BoxShadow(
                  color: MosiPressShadow.color,
                  offset: Offset(height >= 52 ? 5 : 4, height >= 52 ? 5 : 4),
                ),
              ],
            ),
            child: MosiText(
              GameRuleCopy.ok,
              style: MosiFonts.sans(
                size: fontSize,
                weight: FontWeight.w700,
                color: palette.buttonFg,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ===========================================================================
// 공용 그림: 마지막 생존자 · 마지막 팀
// ===========================================================================

/// 가운데 한 명만 왕관을 쓰고 남고, 양옆은 탈락한 프로필입니다.
class GameRuleSurvivorIcon extends StatelessWidget {
  const GameRuleSurvivorIcon({
    super.key,
    this.size = 46,
    this.winner = 'cat',
    this.losers = const ['bear', 'bee'],
  });

  final double size;
  final String winner;
  final List<String> losers;

  @override
  Widget build(BuildContext context) {
    final palette = GameRuleScope.of(context).palette;
    final small = size * .7;
    return Padding(
      padding: EdgeInsets.only(top: size * .45),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          _OutFace(characterId: losers.first, size: small),
          SizedBox(width: size * .08),
          _CrownedFace(
            characterIds: [winner],
            size: size,
            crown: palette.accent,
          ),
          SizedBox(width: size * .08),
          _OutFace(characterId: losers.last, size: small),
        ],
      ),
    );
  }
}

/// 왕관 아래 두 사람이 붙어 있는 팀 그림입니다(팀전).
class GameRuleTeamIcon extends StatelessWidget {
  const GameRuleTeamIcon({
    super.key,
    this.size = 56,
    this.members = const ['cat', 'penguin'],
  });

  final double size;
  final List<String> members;

  @override
  Widget build(BuildContext context) {
    final palette = GameRuleScope.of(context).palette;
    return Padding(
      padding: EdgeInsets.only(top: size * .42),
      child: _CrownedFace(
        characterIds: members,
        size: size,
        crown: palette.accent,
      ),
    );
  }
}

class _CrownedFace extends StatelessWidget {
  const _CrownedFace({
    required this.characterIds,
    required this.size,
    required this.crown,
  });

  final List<String> characterIds;
  final double size;
  final Color crown;

  @override
  Widget build(BuildContext context) {
    final overlap = size * .22;
    final width =
        size * characterIds.length - overlap * (characterIds.length - 1);
    return SizedBox(
      width: width,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          for (var i = 0; i < characterIds.length; i++)
            Positioned(
              left: i * (size - overlap),
              top: 0,
              child: Container(
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(color: MosiColors.lime, spreadRadius: 2.5),
                  ],
                ),
                child: MosiFace(
                  characterId: characterIds[i],
                  size: size,
                  ring: true,
                ),
              ),
            ),
          Positioned(
            left: width / 2 - size * .4,
            top: -size * .46,
            child: CustomPaint(
              size: Size(size * .8, size * .52),
              painter: _CrownPainter(crown),
            ),
          ),
        ],
      ),
    );
  }
}

class _OutFace extends StatelessWidget {
  const _OutFace({required this.characterId, required this.size});

  final String characterId;
  final double size;

  static const _grey = ColorFilter.matrix(<double>[
    .5, .4, .1, 0, 0, //
    .3, .6, .1, 0, 0, //
    .3, .4, .3, 0, 0, //
    0, 0, 0, 1, 0, //
  ]);

  @override
  Widget build(BuildContext context) => SizedBox(
    width: size,
    height: size,
    child: Stack(
      children: [
        Opacity(
          opacity: .55,
          child: ColorFiltered(
            colorFilter: _grey,
            child: MosiFace(characterId: characterId, size: size, ring: true),
          ),
        ),
        Positioned.fill(child: CustomPaint(painter: _CrossPainter())),
      ],
    ),
  );
}

class _CrownPainter extends CustomPainter {
  const _CrownPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 28;
    final sy = size.height / 18;
    final path = Path()
      ..moveTo(2 * sx, 16 * sy)
      ..lineTo(4 * sx, 4 * sy)
      ..lineTo(10 * sx, 10 * sy)
      ..lineTo(14 * sx, 2 * sy)
      ..lineTo(18 * sx, 10 * sy)
      ..lineTo(24 * sx, 4 * sy)
      ..lineTo(26 * sx, 16 * sy)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
    canvas.drawPath(
      path,
      Paint()
        ..color = MosiColors.ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8 * sx
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant _CrownPainter oldDelegate) =>
      oldDelegate.color != color;
}

class _CrossPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFE0243A)
      ..strokeWidth = size.width * .11
      ..strokeCap = StrokeCap.round;
    final a = size.width * .23;
    final b = size.width * .77;
    canvas.drawLine(Offset(a, a), Offset(b, b), paint);
    canvas.drawLine(Offset(b, a), Offset(a, b), paint);
  }

  @override
  bool shouldRepaint(covariant _CrossPainter oldDelegate) => false;
}
