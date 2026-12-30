// [rule_summary.dart] 라이어스 포커 규칙 요약판(룰북 B안)의 내용입니다.
//
// 뼈대는 game_kit의 [TabletGameRuleSummary]·[PhoneGameRuleSummary]가 그리고,
// 이 파일은 크기별 그림(실제 카드·Liar 버튼·벌칙 룰렛·프로필)과 문구만 만듭니다.

// ========================[ import ]==========================
import 'package:game_kit/analytics/usage_telemetry.dart';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:game_kit/localization/game_locale.dart';
import 'package:game_kit/models/game_room_context.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:game_kit/mosi_ui/mosi_game_art.dart';
import 'package:game_kit/mosi_ui/mosi_text.dart';
import 'package:game_kit/rulebook/game_rule_summary.dart';
import 'package:game_liars_poker/shared/widgets/card_face_view.dart';
import 'package:game_liars_poker/shared/widgets/pressable_button.dart';
import 'package:game_liars_poker/tutorial/liars_tutorial.dart';

// ============================================================

/// 로비 ‘설명보기’ 색(먹갈색·뼈색·카드 빨강·금색)입니다.
final GameRulePalette liarsPokerRulePalette = GameRulePalette.fromShelf(
  MosiGameArt.liarsPoker.detailTheme,
  shadow: const Color(0xFFB9A782),
);

const _lieText = Color(0xFFF0656A);
const _truthText = Color(0xFF6FC69A);

/// 태블릿 규칙 요약판입니다.
class LiarsPokerTabletRuleSummary extends StatelessWidget {
  const LiarsPokerTabletRuleSummary({super.key, required this.provider});

  final GameRoomContext provider;

  @override
  Widget build(BuildContext context) => UsageTelemetryView(
    event: MosigameAnalyticsEvent.rulebookOpen,
    gameId: 'liars_poker',
    device: 'tablet',
    child: TabletGameRuleSummary(
      palette: liarsPokerRulePalette,
      content: liarsPokerRuleContent,
      onReplayTutorial: () => replayRoomGameTutorial(
        context,
        provider: provider,
        tutorial: const LiarsPokerQuickTutorial(),
      ),
    ),
  );
}

/// 휴대폰 규칙 요약판입니다. [uid]는 튜토리얼을 끝까지 본 기록에 씁니다.
class LiarsPokerPhoneRuleSummary extends StatelessWidget {
  const LiarsPokerPhoneRuleSummary({super.key, this.uid = ''});

  final String uid;

  @override
  Widget build(BuildContext context) => UsageTelemetryView(
    event: MosigameAnalyticsEvent.rulebookOpen,
    gameId: 'liars_poker',
    device: 'phone',
    child: PhoneGameRuleSummary(
      palette: liarsPokerRulePalette,
      content: liarsPokerRuleContent,
    ),
  );
}

GameRuleSummaryContent liarsPokerRuleContent(GameRuleSize size) {
  final tablet = size == GameRuleSize.tablet;
  final landscape = size == GameRuleSize.phoneLandscape;
  final portrait = size == GameRuleSize.phonePortrait;
  return GameRuleSummaryContent(
    start: GameRuleStep(
      art: _BackFan(
        count: 5,
        width: tablet ? 44 : (portrait ? 30 : 26),
        overlap: tablet ? 26 : 18,
        tilt: 5,
      ),
      label: tablet ? GameRuleCopy.start : null,
      title: _t('5장씩 받기', 'Get 5 cards', '各拿 5 张', '各拿 5 張'),
      body: _t(
        '진실·거짓이 섞인 덱에서 나눠 받습니다',
        'Dealt from a deck of Truth and Lie',
        '从真话与谎言混合的牌堆发牌',
        '從真話與謊言混合的牌堆發牌',
      ),
    ),
    turn: GameRuleChoice(
      label: tablet
          ? _t('내 차례에는 둘 중 하나', 'On your turn, pick one', '轮到你时二选一', '輪到你時二選一')
          : '',
      // 휴대폰 세로는 Liar 버튼을 크게 그려 글자가 붙어 보이지 않게 합니다.
      artHeight: portrait ? 86 : null,
      options: [
        GameRuleStep(
          art: _BackFan(
            count: 3,
            width: tablet ? 56 : (portrait ? 36 : 32),
            overlap: tablet ? 14 : 9,
            tilt: 7,
          ),
          title: _t('카드 내기', 'Play cards', '出牌', '出牌'),
          body: _t(
            '1~3장을 뒷면으로',
            '1–3 cards face down',
            '背面打出 1–3 张',
            '背面打出 1–3 張',
          ),
        ),
        GameRuleStep(
          art: _LiarKnob(size: tablet ? 100 : (portrait ? 84 : 60)),
          title: 'LIAR!',
          body: _t('앞 사람 카드를 의심', "Doubt the last play", '怀疑上一家的牌', '懷疑上一家的牌'),
        ),
      ],
    ),
    result: GameRuleStep(
      label: tablet
          ? _t('LIAR가 나오면', 'When LIAR is called', '有人喊 LIAR 时', '有人喊 LIAR 時')
          : null,
      art: _JudgeRows(cardWidth: tablet ? 22 : (landscape ? 16 : 20)),
      title: _t('판정', 'Reveal', '判定', '判定'),
      body: _t(
        'LIAR를 외치면 추측이 틀린 쪽이 벌칙',
        'After LIAR, whoever guessed wrong is penalized',
        '喊 LIAR 后猜错的一方受罚',
        '喊 LIAR 後猜錯的一方受罰',
      ),
    ),
    notes: [
      _PenaltyNote(size: size),
      GameRuleNote(
        art: GameRuleSurvivorIcon(size: tablet ? 46 : (portrait ? 36 : 30)),
        title: GameRuleCopy.survive,
        body: _t(
          '끝까지 남은 한 명이 이깁니다',
          'The last one standing wins',
          '最后留下的一人获胜',
          '最後留下的一人獲勝',
        ),
      ),
    ],
  );
}

String _t(String ko, String en, String zhHans, String zhHant) =>
    GameLocale.select(ko: ko, en: en, zhHans: zhHans, zhHant: zhHant);

// ---------------------------------------------------------------------------
// 그림
// ---------------------------------------------------------------------------

/// 부채꼴로 겹친 카드 뒷면입니다.
class _BackFan extends StatelessWidget {
  const _BackFan({
    required this.count,
    required this.width,
    required this.overlap,
    required this.tilt,
  });

  final int count;
  final double width;
  final double overlap;
  final double tilt;

  @override
  Widget build(BuildContext context) {
    final height = width * 1.6;
    final step = width - overlap;
    return SizedBox(
      width: width + step * (count - 1) + width * .2,
      height: height + width * .2,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          for (var i = 0; i < count; i++)
            Positioned(
              left: width * .1 + i * step,
              top: width * .1,
              child: Transform.rotate(
                angle: (i - (count - 1) / 2) * tilt * math.pi / 180,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    boxShadow: [
                      BoxShadow(
                        color: MosiColorTheme.of(
                          context,
                        ).resolve(const Color(0x73000000)),
                        blurRadius: 5,
                        offset: Offset(0, 3),
                      ),
                    ],
                  ),
                  child: LiarsPokerCardView(
                    face: LiarsCardFace.back,
                    width: width,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// 실제 Liar 버튼 그림입니다(누르지 않은 상태).
class _LiarKnob extends StatelessWidget {
  const _LiarKnob({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: LiarsPokerArcadeButtonSurface(
      label: 'Liar',
      width: size,
      height: size,
      pressed: false,
      labelLetterSpacing: .5,
    ),
  );
}

/// 거짓이 섞이면 낸 사람, 전부 진실이면 외친 사람 — 두 줄입니다.
class _JudgeRows extends StatelessWidget {
  const _JudgeRows({required this.cardWidth});

  final double cardWidth;

  @override
  Widget build(BuildContext context) {
    final scope = GameRuleScope.of(context);
    final fontSize = cardWidth >= 22 ? 12.5 : 11.5;
    Widget row(List<LiarsCardFace> faces, String who, Color color) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < faces.length; i++) ...[
          if (i > 0) SizedBox(width: cardWidth * .18),
          LiarsPokerCardView(face: faces[i], width: cardWidth),
        ],
        const SizedBox(width: 6),
        MosiText(
          '→ $who',
          style: MosiFonts.sans(
            size: fontSize,
            weight: FontWeight.w700,
            color: color,
          ),
        ),
      ],
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        row(
          const [LiarsCardFace.truth, LiarsCardFace.truth, LiarsCardFace.lie],
          _t('낸 사람', 'Player', '出牌者', '出牌者'),
          _lieText,
        ),
        SizedBox(height: scope.isTablet ? 10 : 6),
        row(
          const [LiarsCardFace.truth, LiarsCardFace.truth, LiarsCardFace.truth],
          _t('외친 사람', 'Caller', '喊的人', '喊的人'),
          _truthText,
        ),
      ],
    );
  }
}

/// 벌칙 룰렛 세 번 — 16칸 중 4 / 15칸 중 5 / 12칸 중 11.
class _PenaltyNote extends StatelessWidget {
  const _PenaltyNote({required this.size});

  final GameRuleSize size;

  static const _spins = [(16, 4), (15, 5), (12, 11)];

  @override
  Widget build(BuildContext context) {
    final scope = GameRuleScope.of(context);
    final tablet = size == GameRuleSize.tablet;
    final wheel = tablet
        ? 70.0
        : (size == GameRuleSize.phonePortrait ? 46.0 : 40.0);
    final orders = [
      _t('첫 번째', '1st', '第一次', '第一次'),
      _t('두 번째', '2nd', '第二次', '第二次'),
      _t('세 번째', '3rd', '第三次', '第三次'),
    ];
    return Row(
      children: [
        SizedBox(
          width: tablet ? 120 : 72,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              MosiText(
                _t('벌칙', 'Penalty', '惩罚', '懲罰'),
                style: scope.title(size: tablet ? 17 : 15),
              ),
              const SizedBox(height: 4),
              MosiBalancedText(
                _t('받을수록 불리해져요', 'Worse every time', '越受罚越不利', '越受罰越不利'),
                maxLines: 2,
                style: scope.body(size: tablet ? 15 : 13.5),
              ),
            ],
          ),
        ),
        Expanded(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              for (var i = 0; i < _spins.length; i++)
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CustomPaint(
                      size: Size.square(wheel),
                      painter: _PenaltyWheelPainter(
                        slots: _spins[i].$1,
                        losing: _spins[i].$2,
                        mosiTheme: MosiColorTheme.of(context),
                      ),
                    ),
                    const SizedBox(height: 4),
                    MosiText(
                      orders[i],
                      style: scope.body(size: tablet ? 14 : 12.5),
                    ),
                    MosiText(
                      '${(_spins[i].$2 * 100 / _spins[i].$1).round()}%',
                      style: scope.title(
                        size: tablet ? 18 : 15,
                        color: _spins[i].$2 * 2 > _spins[i].$1
                            ? _lieText
                            : scope.palette.fg,
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _PenaltyWheelPainter extends CustomPainter {
  final MosiColorTheme mosiTheme;

  const _PenaltyWheelPainter({
    required this.slots,
    required this.losing,
    this.mosiTheme = MosiColorTheme.base,
  });

  final int slots;
  final int losing;

  static const _ink = Color(0xFF17110F);
  static const _paper = Color(0xFFE6D8BC);
  static const _lie = Color(0xFFB8262B);
  static const _hub = Color(0xFF351707);

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final outer = size.width * .426;
    final inner = size.width * .293;
    canvas.drawCircle(c, inner, Paint()..color = mosiTheme.resolve(_hub));
    final step = 2 * math.pi / slots;
    const gap = 2.6 * math.pi / 180;
    final stroke = Paint()
      ..color = mosiTheme.resolve(_ink)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (var i = 0; i < slots; i++) {
      final a0 = -math.pi / 2 + i * step + gap / 2;
      final sweep = step - gap;
      final path = Path()
        ..arcTo(Rect.fromCircle(center: c, radius: outer), a0, sweep, true)
        ..arcTo(
          Rect.fromCircle(center: c, radius: inner),
          a0 + sweep,
          -sweep,
          false,
        )
        ..close();
      canvas.drawPath(
        path,
        Paint()..color = mosiTheme.resolve(i < losing ? _lie : _paper),
      );
      canvas.drawPath(path, stroke);
    }
    canvas.drawCircle(
      c,
      outer,
      Paint()
        ..color = mosiTheme.resolve(_ink)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(covariant _PenaltyWheelPainter oldDelegate) =>
      oldDelegate.mosiTheme != mosiTheme ||
      (oldDelegate.slots != slots || oldDelegate.losing != losing);
}
