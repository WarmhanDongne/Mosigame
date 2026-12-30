// [rule_summary.dart] 파이널콜 규칙 요약판(룰북 B안)의 내용입니다.
//
// 뼈대는 game_kit의 [TabletGameRuleSummary]·[PhoneGameRuleSummary]가 그리고,
// 이 파일은 크기별 그림(실제 카드·덱·CALL·하트·프로필)과 문구만 만듭니다.

// ========================[ import ]==========================
import 'package:game_kit/analytics/usage_telemetry.dart';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:game_final_call/game_theme.dart';
import 'package:game_final_call/shared/models/game_models.dart';
import 'package:game_final_call/shared/widgets/card_view.dart';
import 'package:game_final_call/shared/widgets/party_pop.dart';
import 'package:game_final_call/tutorial/quick_tutorial.dart';
import 'package:game_kit/localization/game_locale.dart';
import 'package:game_kit/models/game_room_context.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:game_kit/mosi_ui/mosi_game_art.dart';
import 'package:game_kit/mosi_ui/mosi_text.dart';
import 'package:game_kit/rulebook/game_rule_summary.dart';

// ============================================================

/// 로비 파이널콜 색(court: 파랑·흰 글씨·노랑 버튼·남색 테두리)입니다.
/// '게임 설명 다시 보기'는 '알겠어요'(노랑)와 겹치지 않게 흰색으로 둡니다.
final GameRulePalette finalCallRulePalette = GameRulePalette.fromShelf(
  MosiGameArt.finalCall.detailTheme,
  tutorialBg: MosiColors.white,
  tutorialFg: MosiColors.navy,
  shadow: MosiColors.navy,
  hairlineAlpha: .3,
);

class FinalCallTabletRuleSummary extends StatelessWidget {
  const FinalCallTabletRuleSummary({super.key, required this.provider});

  final GameRoomContext provider;

  @override
  Widget build(BuildContext context) => UsageTelemetryView(
    event: MosigameAnalyticsEvent.rulebookOpen,
    gameId: 'final_call',
    device: 'tablet',
    child: TabletGameRuleSummary(
      palette: finalCallRulePalette,
      content: finalCallRuleContent,
      onReplayTutorial: () => replayRoomGameTutorial(
        context,
        provider: provider,
        tutorial: const FinalCallTutorial(),
      ),
    ),
  );
}

class FinalCallPhoneRuleSummary extends StatelessWidget {
  const FinalCallPhoneRuleSummary({super.key, this.uid = ''});

  final String uid;

  @override
  Widget build(BuildContext context) => UsageTelemetryView(
    event: MosigameAnalyticsEvent.rulebookOpen,
    gameId: 'final_call',
    device: 'phone',
    child: PhoneGameRuleSummary(
      palette: finalCallRulePalette,
      content: finalCallRuleContent,
    ),
  );
}

GameRuleSummaryContent finalCallRuleContent(GameRuleSize size) {
  final tablet = size == GameRuleSize.tablet;
  final card = tablet ? 46.0 : 30.0;
  final resultArt = Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _HeartLoss(
        count: 1,
        label: _t('점수 최하위', 'Lowest score', '分数最低', '分數最低'),
        big: tablet,
      ),
      SizedBox(height: tablet ? 12 : 8),
      _HeartLoss(
        count: 2,
        label: _t('CALL했는데 최하위', 'Caller is lowest', '宣布者最低', '宣布者最低'),
        big: tablet,
      ),
    ],
  );
  return GameRuleSummaryContent(
    start: GameRuleStep(
      art: _CardFan(
        cards: const [('red', 7), ('blue', 3), ('green', 9), ('yellow', 2)],
        width: card,
      ),
      label: tablet ? GameRuleCopy.start : null,
      title: _t('4장씩 받기', 'Get 4 cards', '各拿 4 张', '各拿 4 張'),
      body: _t(
        '하트 3개로 시작하고\n마주 앉은 사람이 내 팀입니다',
        'Start with 3 hearts and team up with the player opposite you',
        '以 3 颗爱心开始，对面的人是你的队友',
        '以 3 顆愛心開始，對面的人是你的隊友',
      ),
    ),
    turn: GameRuleChoice(
      label: tablet
          ? _t('내 차례에는 둘 중 하나', 'On your turn, pick one', '轮到你时二选一', '輪到你時二選一')
          : '',
      options: [
        GameRuleStep(
          art: _DrawSource(width: card),
          title: _t('한 장 가져오기', 'Draw a card', '拿一张牌', '拿一張牌'),
          body: _t(
            size == GameRuleSize.phoneLandscape
                ? '덱이나 공개 카드에서 1장을\n가져와 내 카드와 바꾸거나 버리기'
                : '덱이나 공개 카드에서 1장을 가져와\n내 카드와 바꾸거나 버리기',
            'Take 1 card from the deck or open card, then swap or discard it',
            '从牌堆或公开牌拿 1 张，与手牌交换或弃掉',
            '從牌堆或公開牌拿 1 張，與手牌交換或棄掉',
          ),
        ),
        GameRuleStep(
          art: _CallBadge(
            width: tablet ? 132 : 92,
            height: tablet ? 64 : 44,
            label: tablet,
          ),
          title: 'CALL!',
          body: _t(
            '내 패에 자신 있으면\nCALL 선언',
            'Declare when you trust your hand',
            '对手牌有信心就宣布',
            '對手牌有信心就宣布',
          ),
        ),
      ],
    ),
    result: GameRuleStep(
      label: tablet ? _t('라운드 끝', 'Round end', '回合结束', '回合結束') : null,
      // 휴대폰 세로에서는 긴 결과 라벨의 intrinsic width가 본문 칸을
      // 97px까지 밀어내지 않도록 그림 폭을 고정합니다. 각 _HeartLoss가
      // FittedBox로 축소되므로 내용은 잘리지 않고 본문은 지정한 두 줄을
      // 확보합니다.
      art: tablet ? resultArt : SizedBox(width: 96, child: resultArt),
      title: _t('CALL하면 공개', 'CALL reveals all', 'CALL 后公开', 'CALL 後公開'),
      body: _t(
        '나머지는 한 번 더 바꾼 뒤\n점수가 가장 낮으면 하트를 잃어요',
        'Others swap once more, then the lowest score loses hearts',
        '其他人再换一次后，分数最低者失去爱心',
        '其他人再換一次後，分數最低者失去愛心',
      ),
    ),
    notes: [
      _ScoreNote(size: size),
      GameRuleNote(
        art: GameRuleTeamIcon(size: tablet ? 56 : 30),
        title: _t(
          '마지막 팀까지 살아남으세요',
          'Be the last team standing',
          '坚持到最后一队',
          '堅持到最後一隊',
        ),
        body: _t(
          '팀원 한 명이라도 하트를 다 잃으면 둘 다 탈락합니다',
          'If either teammate runs out of hearts, both are out',
          '只要一名队员失去全部爱心，两人一起淘汰',
          '只要一名隊員失去全部愛心，兩人一起淘汰',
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

FinalCallCard _card(String color, int value) =>
    FinalCallCard(id: 'rule-$color-$value', color: color, value: value);

class _CardFan extends StatelessWidget {
  const _CardFan({required this.cards, required this.width});

  final List<(String, int)> cards;
  final double width;

  @override
  Widget build(BuildContext context) {
    final height = width * 1026 / 700;
    final step = width - width * .35;
    return SizedBox(
      width: width + step * (cards.length - 1) + width * .3,
      height: height + width * .3,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          for (var i = 0; i < cards.length; i++)
            Positioned(
              left: width * .15 + i * step,
              top: width * .15,
              child: Transform.rotate(
                angle: (i - (cards.length - 1) / 2) * 6 * math.pi / 180,
                child: FinalCallCardFace(
                  card: _card(cards[i].$1, cards[i].$2),
                  width: width,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// 덱 또는 공개 카드입니다.
class _DrawSource extends StatelessWidget {
  const _DrawSource({required this.width});

  final double width;

  @override
  Widget build(BuildContext context) {
    final scope = GameRuleScope.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        FinalCallCardBack(width: width),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: MosiText(
            GameRuleCopy.or,
            style: scope.body(size: scope.isTablet ? 15 : 12.5),
          ),
        ),
        FinalCallCardFace(card: _card('green', 7), width: width),
      ],
    );
  }
}

/// 휴대폰의 ‘CALL!’ 버튼 모양입니다.
class _CallBadge extends StatelessWidget {
  const _CallBadge({
    required this.width,
    required this.height,
    required this.label,
  });

  final double width;
  final double height;
  final bool label;

  @override
  Widget build(BuildContext context) => Container(
    width: width,
    height: height,
    decoration: BoxDecoration(
      color: MosiColorTheme.of(context).resolve(FinalCallColors.red),
      borderRadius: BorderRadius.circular(height * .25),
      border: Border.all(
        color: MosiColorTheme.of(
          context,
        ).pick(MosiColorRole.text, FinalCallColors.ink),
        width: 4,
      ),
      boxShadow: [
        BoxShadow(
          color: MosiColorTheme.of(
            context,
          ).pick(MosiColorRole.text, FinalCallColors.ink),
          offset: const Offset(0, 5),
        ),
      ],
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            MosiText(
              'CALL!',
              style:
                  MosiFonts.sans(
                    size: height * .4,
                    weight: FontWeight.w700,
                    color: MosiColors.white,
                    height: 1.05,
                  ).copyWith(
                    shadows: [
                      Shadow(
                        color: MosiColorTheme.of(
                          context,
                        ).pick(MosiColorRole.text, FinalCallColors.ink),
                        offset: const Offset(2, 2),
                      ),
                    ],
                  ),
            ),
            if (label)
              MosiText(
                _t('꾹 눌러서 선언', 'Hold to call', '长按宣布', '長按宣布'),
                style: MosiFonts.sans(
                  size: 11,
                  weight: FontWeight.w700,
                  color: MosiColors.white,
                ),
              ),
          ],
        ),
      ),
    ),
  );
}

/// 금 간 하트 + 잃는 개수 + 누가.
class _HeartLoss extends StatelessWidget {
  const _HeartLoss({
    required this.count,
    required this.label,
    required this.big,
  });

  final int count;
  final String label;
  final bool big;

  @override
  Widget build(BuildContext context) {
    final scope = GameRuleScope.of(context);
    final heart = big ? 28.0 : 18.0;
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: heart * 2 + 2,
            child: Row(
              children: [
                for (var i = 0; i < count; i++) ...[
                  if (i > 0) const SizedBox(width: 2),
                  SizedBox(
                    width: heart,
                    height: heart * 22 / 24,
                    child: Stack(
                      children: [
                        FinalCallPopHeart(
                          color: FinalCallColors.red,
                          size: heart,
                        ),
                        Positioned.fill(
                          child: CustomPaint(
                            painter: _CrackPainter(
                              mosiTheme: MosiColorTheme.of(context),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          MosiText(
            '−$count',
            style: scope.title(
              size: big ? 20 : 14,
              color: scope.palette.accent,
            ),
          ),
          const SizedBox(width: 8),
          MosiText(
            label,
            style: scope.body(size: big ? 14 : 11, color: scope.palette.fg),
          ),
        ],
      ),
    );
  }
}

class _CrackPainter extends CustomPainter {
  final MosiColorTheme mosiTheme;
  const _CrackPainter({this.mosiTheme = MosiColorTheme.base});

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 24;
    final sy = size.height / 22;
    final path = Path()
      ..moveTo(12 * sx, 4 * sy)
      ..lineTo(10 * sx, 10 * sy)
      ..lineTo(14 * sx, 12 * sy)
      ..lineTo(12 * sx, 19 * sy);
    canvas.drawPath(
      path,
      Paint()
        ..color = mosiTheme.pick(MosiColorRole.text, FinalCallColors.ink)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4 * sx
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant _CrackPainter oldDelegate) =>
      oldDelegate.mosiTheme != mosiTheme || (false);
}

/// 점수 = 같은 색 합과 같은 숫자 합 중 높은 쪽.
class _ScoreNote extends StatelessWidget {
  const _ScoreNote({required this.size});

  final GameRuleSize size;

  @override
  Widget build(BuildContext context) {
    final scope = GameRuleScope.of(context);
    final tablet = size == GameRuleSize.tablet;
    final cardWidth = tablet ? 46.0 : 24.0;
    final label = tablet ? 16.5 : 12.5;
    final expr = tablet ? 18.0 : 12.0;
    Widget line(String kind, String formula, bool mine) => FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: label * 4.4,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: MosiText(
                kind,
                maxLines: 1,
                style: scope.body(size: label),
              ),
            ),
          ),
          MosiText(
            formula,
            style: scope.title(
              size: expr,
              color: mine ? scope.palette.fg : scope.palette.dim,
            ),
          ),
          if (mine) ...[
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: scope.palette.accent,
                borderRadius: BorderRadius.circular(999),
              ),
              child: MosiText(
                _t('내 점수', 'My score', '我的分数', '我的分數'),
                style: MosiFonts.sans(
                  size: 12,
                  weight: FontWeight.w700,
                  color: scope.palette.line,
                ),
              ),
            ),
          ],
        ],
      ),
    );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (color, value) in const [
              ('red', 7),
              ('red', 3),
              ('blue', 7),
              ('yellow', 2),
            ]) ...[
              FinalCallCardFace(card: _card(color, value), width: cardWidth),
              SizedBox(width: tablet ? 6 : 4),
            ],
          ],
        ),
        SizedBox(width: tablet ? 12 : 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              MosiText(
                _t(
                  '점수 = 둘 중 높은 쪽',
                  'Score = the higher one',
                  '分数 = 取较高者',
                  '分數 = 取較高者',
                ),
                style: scope.title(size: tablet ? 20 : 13),
              ),
              const SizedBox(height: 5),
              line(_t('같은 색', 'Same color', '同色', '同色'), '7 + 3 = 10', false),
              const SizedBox(height: 3),
              line(
                _t('같은 숫자', 'Same number', '同数字', '同數字'),
                '7 + 7 = 14',
                true,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
