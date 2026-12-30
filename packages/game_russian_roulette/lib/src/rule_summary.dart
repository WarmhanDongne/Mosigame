// [rule_summary.dart] 러시안 룰렛 규칙 요약판(룰북 B안)의 내용입니다.
//
// 뼈대는 game_kit의 [TabletGameRuleSummary]·[PhoneGameRuleSummary]가 그리고,
// 이 파일은 크기별 그림(자리·총구·조작 버튼·프로필)과 문구만 만듭니다.

// ========================[ import ]==========================
import 'package:game_kit/analytics/usage_telemetry.dart';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:game_kit/localization/game_locale.dart';
import 'package:game_kit/models/game_room_context.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:game_kit/mosi_ui/mosi_text.dart';
import 'package:game_kit/rulebook/game_rule_summary.dart';
import 'package:game_russian_roulette/src/theme.dart';
import 'package:game_russian_roulette/src/tutorial.dart';

// ============================================================

/// 러시안 룰렛 요약판 색입니다.
///
/// 로비의 빨강 바탕은 작은 글씨가 잘 읽히지 않아 크림 바탕 + 먹색 글씨로 두고,
/// 빨강은 번호·머리글·'또는'·'알겠어요'·화살표에만 씁니다.
const _rulePaper = Color(0xFFF4EDE0);
final GameRulePalette russianRouletteRulePalette = GameRulePalette(
  ground: _rulePaper,
  panel: const Color(0xFFEAE1D0),
  line: RouletteColors.ink,
  fg: RouletteColors.ink,
  dim: RouletteColors.ink.withValues(alpha: .9),
  accent: RouletteColors.red,
  button: RouletteColors.red,
  buttonFg: _rulePaper,
  tutorialBg: RouletteColors.ink,
  tutorialFg: _rulePaper,
  badgeBg: RouletteColors.red,
  badgeFg: _rulePaper,
  hairline: RouletteColors.ink.withValues(alpha: .18),
  shadow: RouletteColors.ink,
);

class RussianRouletteTabletRuleSummary extends StatelessWidget {
  const RussianRouletteTabletRuleSummary({super.key, required this.provider});

  final GameRoomContext provider;

  @override
  Widget build(BuildContext context) => UsageTelemetryView(
    event: MosigameAnalyticsEvent.rulebookOpen,
    gameId: 'russian_roulette',
    device: 'tablet',
    child: TabletGameRuleSummary(
      palette: russianRouletteRulePalette,
      content: russianRouletteRuleContent,
      onReplayTutorial: () => replayRoomGameTutorial(
        context,
        provider: provider,
        tutorial: const RussianRouletteTutorial(),
      ),
    ),
  );
}

class RussianRoulettePhoneRuleSummary extends StatelessWidget {
  const RussianRoulettePhoneRuleSummary({super.key, this.uid = ''});

  final String uid;

  @override
  Widget build(BuildContext context) => UsageTelemetryView(
    event: MosigameAnalyticsEvent.rulebookOpen,
    gameId: 'russian_roulette',
    device: 'phone',
    child: PhoneGameRuleSummary(
      palette: russianRouletteRulePalette,
      content: russianRouletteRuleContent,
    ),
  );
}

GameRuleSummaryContent russianRouletteRuleContent(GameRuleSize size) {
  final tablet = size == GameRuleSize.tablet;
  final portrait = size == GameRuleSize.phonePortrait;
  final ring = tablet ? 132.0 : (portrait ? 84.0 : 70.0);
  final face = tablet ? 26.0 : (portrait ? 20.0 : 17.0);
  final tile = tablet
      ? const Size(92, 104)
      : (portrait ? const Size(64, 54) : const Size(60, 54));
  return GameRuleSummaryContent(
    start: GameRuleStep(
      label: tablet ? GameRuleCopy.start : null,
      art: _SeatRing(size: ring, face: face, target: 0),
      title: _t('첫 대상은 무작위', 'Random first target', '首个目标随机', '首個目標隨機'),
      body: _t(
        '시작하면 총구가 한 명을 겨눠요',
        'The gun starts aimed at one player',
        '开始时枪口对准一人',
        '開始時槍口對準一人',
      ),
    ),
    turn: GameRuleChoice(
      label: tablet
          ? _t(
              '매 턴, 30초 안에 몰래 셋 중 하나',
              'Each turn, secretly pick one in 30s',
              '每回合 30 秒内秘密三选一',
              '每回合 30 秒內秘密三選一',
            )
          : '',
      options: [
        GameRuleStep(
          art: _ChoiceTile(kind: _Tile.spin, size: tile),
          title: _t('돌리기', 'Spin', '转动', '轉動'),
          body: _t('총구가 한 칸 이동', 'Gun moves one seat', '枪口移动一格', '槍口移動一格'),
        ),
        GameRuleStep(
          art: _ChoiceTile(kind: _Tile.shield, size: tile),
          title: _t('방패', 'Shield', '护盾', '護盾'),
          body: _t('맞아도 살아요', 'Survive a hit', '中弹也能活', '中彈也能活'),
        ),
        GameRuleStep(
          art: _ChoiceTile(kind: _Tile.none, size: tile),
          title: _t('안 하기', 'Do nothing', '不行动', '不行動'),
          body: _t('총구 그대로', 'Gun stays', '枪口不动', '槍口不動'),
        ),
      ],
    ),
    result: GameRuleStep(
      label: tablet
          ? _t('모두 고르면', 'Once everyone picks', '所有人选完后', '所有人選完後')
          : null,
      art: _SeatRing(size: ring, face: face, target: 0, stop: 2),
      title: _t('멈춘 자리가 맞아요', 'Where it stops is shot', '停下的人中弹', '停下的人中彈'),
      body: _t(
        '돌리기 고른 수만큼 시계 방향으로 이동',
        'Moves clockwise once per Spin',
        '按选择转动的人数顺时针移动',
        '按選擇轉動的人數順時針移動',
      ),
    ),
    notes: portrait
        ? [const _PhoneNotes()]
        : [
            const _ShieldNotes(),
            GameRuleNote(
              art: GameRuleSurvivorIcon(
                size: tablet ? 56 : 30,
                winner: 'cat',
                losers: const ['kindbear', 'whale'],
              ),
              title: GameRuleCopy.survive,
              body: _surviveBody,
            ),
          ],
  );
}

String get _surviveBody => _t(
  '총에 맞으면 탈락하고 끝까지 남은 한 명이 이깁니다',
  'Shot players are out and the last one standing wins',
  '中弹即淘汰，最后留下的一人获胜',
  '中彈即淘汰，最後留下的一人獲勝',
);

String _t(String ko, String en, String zhHans, String zhHant) =>
    GameLocale.select(ko: ko, en: en, zhHans: zhHans, zhHant: zhHant);

String get _shieldTitle => _t(
  '방패는 두 턴 연속 못 써요',
  'No shield two turns in a row',
  '护盾不能连续两回合使用',
  '護盾不能連續兩回合使用',
);
String get _shieldBody => _t(
  '방패를 든 다음 턴엔 돌리기나 안 하기만',
  'After a shield, only Spin or Do nothing',
  '用过护盾的下一回合只能转动或不行动',
  '用過護盾的下一回合只能轉動或不行動',
);
String get _timeTitle =>
    _t('30초가 지나면', 'After 30 seconds', '超过 30 秒', '超過 30 秒');
String get _timeBody => _t(
  "'아무것도 안 하기'가 자동으로 골라져요",
  'Do nothing is picked for you',
  '自动选择“什么都不做”',
  '自動選擇「什麼都不做」',
);

// ---------------------------------------------------------------------------
// 아래 칸
// ---------------------------------------------------------------------------

/// 태블릿·휴대폰 가로: 방패 규칙과 시간 초과 두 줄.
class _ShieldNotes extends StatelessWidget {
  const _ShieldNotes();

  @override
  Widget build(BuildContext context) {
    final scope = GameRuleScope.of(context);
    final icon = scope.isTablet ? 40.0 : 24.0;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GameRuleNote(
          art: Icon(
            Icons.remove_moderator,
            color: scope.palette.fg,
            size: icon,
          ),
          title: _shieldTitle,
          body: _shieldBody,
          titleSize: scope.isTablet ? 19 : 13,
          bodySize: scope.isTablet ? 16 : 12,
        ),
        SizedBox(height: scope.isTablet ? 12 : 6),
        GameRuleNote(
          art: Icon(Icons.timer_outlined, color: scope.palette.fg, size: icon),
          title: _timeTitle,
          body: _timeBody,
          titleSize: scope.isTablet ? 19 : 13,
          bodySize: scope.isTablet ? 16 : 12,
        ),
      ],
    );
  }
}

/// 휴대폰 세로: 방패 · 30초 · 생존을 한 칸에 묶습니다(안쪽 선 없음).
class _PhoneNotes extends StatelessWidget {
  const _PhoneNotes();

  @override
  Widget build(BuildContext context) {
    final ink = GameRuleScope.of(context).palette.fg;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        GameRuleNote(
          artWidth: 64,
          art: Icon(Icons.remove_moderator, color: ink, size: 28),
          title: _shieldTitle,
          body: _shieldBody,
          titleSize: 14.5,
          bodySize: 13,
        ),
        const SizedBox(height: 10),
        GameRuleNote(
          artWidth: 64,
          art: Icon(Icons.timer_outlined, color: ink, size: 28),
          title: _timeTitle,
          body: _timeBody,
          titleSize: 14.5,
          bodySize: 13,
        ),
        const SizedBox(height: 10),
        GameRuleNote(
          artWidth: 64,
          art: const GameRuleSurvivorIcon(
            size: 24,
            winner: 'cat',
            losers: ['kindbear', 'whale'],
          ),
          title: GameRuleCopy.survive,
          body: _surviveBody,
          titleSize: 14.5,
          bodySize: 13,
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// 그림
// ---------------------------------------------------------------------------

enum _Tile { spin, shield, none }

/// 휴대폰 조작부 버튼 모양입니다(각진 상자, 같은 아이콘). 먹색 바탕 위에 놓습니다.
class _ChoiceTile extends StatelessWidget {
  const _ChoiceTile({required this.kind, required this.size});

  final _Tile kind;
  final Size size;

  @override
  Widget build(BuildContext context) {
    final spin = kind == _Tile.spin;
    final fg = spin
        ? MosiColorTheme.of(
            context,
          ).pick(MosiColorRole.surface, RouletteColors.cream)
        : MosiColorTheme.of(
            context,
          ).pick(MosiColorRole.text, RouletteColors.ink);
    final big = size.width >= 80;
    return Container(
      color: MosiColorTheme.of(
        context,
      ).pick(MosiColorRole.text, RouletteColors.ink),
      padding: EdgeInsets.all(math.max(4, size.width / 14)),
      child: Container(
        width: size.width,
        height: size.height,
        padding: EdgeInsets.all(big ? 10 : 6),
        decoration: BoxDecoration(
          color: spin
              ? MosiColorTheme.of(
                  context,
                ).pick(MosiColorRole.primary, RouletteColors.red)
              : MosiColorTheme.of(
                  context,
                ).pick(MosiColorRole.surface, RouletteColors.cream),
          border: Border.all(
            color: spin
                ? MosiColorTheme.of(
                    context,
                  ).pick(MosiColorRole.surface, RouletteColors.cream)
                : MosiColorTheme.of(
                    context,
                  ).pick(MosiColorRole.text, RouletteColors.ink),
            width: 3,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              switch (kind) {
                _Tile.spin => Icons.rotate_right,
                _Tile.shield => Icons.shield,
                _Tile.none => Icons.remove_circle_outline,
              },
              color: fg,
              size: big ? 30 : 18,
            ),
            SizedBox(height: big ? 6 : 3),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: MosiText(
                switch (kind) {
                  _Tile.spin => _t('돌리기', 'Spin', '转动', '轉動'),
                  _Tile.shield => _t('방패', 'Shield', '护盾', '護盾'),
                  _Tile.none => _t('안 하기', 'None', '不行动', '不行動'),
                },
                maxLines: 1,
                style: MosiFonts.sans(
                  size: big ? 20 : 13,
                  weight: FontWeight.w700,
                  color: fg,
                  height: 1,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 여섯 자리와 가운데 총구입니다. [stop]을 주면 [target]에서 시계 방향으로 이동한 모습입니다.
class _SeatRing extends StatelessWidget {
  const _SeatRing({
    required this.size,
    required this.face,
    required this.target,
    this.stop,
  });

  final double size;
  final double face;
  final int target;
  final int? stop;

  static const _seats = ['cat', 'bear', 'bee', 'kindbear', 'penguin', 'whale'];

  @override
  Widget build(BuildContext context) {
    final palette = GameRuleScope.of(context).palette;
    final c = size / 2;
    final r = size / 2 - face / 2 - 2;
    final aim = stop ?? target;
    Offset at(int i) {
      final a = 2 * math.pi * i / _seats.length;
      return Offset(c + r * math.sin(a), c - r * math.cos(a));
    }

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: _GunPainter(
                seats: _seats.length,
                target: target,
                stop: stop,
                radius: r,
                arrow: palette.accent,
                ring: palette.fg,
                mosiTheme: MosiColorTheme.of(context),
              ),
            ),
          ),
          for (var i = 0; i < _seats.length; i++)
            Positioned(
              left: at(i).dx - face / 2,
              top: at(i).dy - face / 2,
              child: Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  boxShadow: [
                    if (i == aim)
                      BoxShadow(
                        color: MosiColorTheme.of(
                          context,
                        ).resolve(const Color(0xFFE0243A)),
                        spreadRadius: 2.5,
                      ),
                    if (stop != null && i == stop)
                      BoxShadow(
                        color: MosiColorTheme.of(
                          context,
                        ).resolve(const Color(0xBFE0243A)),
                        blurRadius: 14,
                        spreadRadius: 4,
                      ),
                  ],
                ),
                child: MosiFace(characterId: _seats[i], size: face, ring: true),
              ),
            ),
        ],
      ),
    );
  }
}

class _GunPainter extends CustomPainter {
  final MosiColorTheme mosiTheme;

  const _GunPainter({
    required this.seats,
    required this.target,
    required this.stop,
    required this.radius,
    required this.arrow,
    required this.ring,
    this.mosiTheme = MosiColorTheme.base,
  });

  final int seats;
  final int target;
  final int? stop;
  final double radius;
  final Color arrow;
  final Color ring;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final aim = stop ?? target;
    final angle = 2 * math.pi * aim / seats;

    // 이동한 길(점선 호와 화살촉)
    if (stop != null && stop != target) {
      final rr = radius * .62;
      final a0 = 2 * math.pi * target / seats + .2;
      final a1 = 2 * math.pi * stop! / seats - .18;
      final paint = Paint()
        ..color = mosiTheme.resolve(arrow)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round;
      const dash = .12;
      for (var a = a0; a < a1; a += dash * 2) {
        final end = math.min(a + dash, a1);
        canvas.drawArc(
          Rect.fromCircle(center: c, radius: rr),
          a - math.pi / 2,
          end - a,
          false,
          paint,
        );
      }
      final tip = Offset(c.dx + rr * math.sin(a1), c.dy - rr * math.cos(a1));
      final back = a1 - .25;
      for (final side in [-.09, .09]) {
        final r2 = rr + side * radius;
        canvas.drawLine(
          tip,
          Offset(c.dx + r2 * math.sin(back), c.dy - r2 * math.cos(back)),
          paint,
        );
      }
    }

    // 총구: 가운데 원 + 겨누는 쪽 막대
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(angle);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(-4, -radius * .48, 8, radius * .48),
        const Radius.circular(2),
      ),
      Paint()..color = mosiTheme.pick(MosiColorRole.text, RouletteColors.ink),
    );
    canvas.restore();
    canvas.drawCircle(
      c,
      size.width * .1,
      Paint()..color = mosiTheme.pick(MosiColorRole.text, RouletteColors.ink),
    );
    canvas.drawCircle(
      c,
      size.width * .1,
      Paint()
        ..color = mosiTheme.resolve(ring)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    canvas.drawCircle(
      c,
      3,
      Paint()..color = mosiTheme.resolve(const Color(0xFFE0243A)),
    );
  }

  @override
  bool shouldRepaint(covariant _GunPainter oldDelegate) =>
      oldDelegate.mosiTheme != mosiTheme ||
      (oldDelegate.target != target ||
          oldDelegate.stop != stop ||
          oldDelegate.radius != radius ||
          oldDelegate.arrow != arrow ||
          oldDelegate.ring != ring);
}
