// [rule_summary.dart] 파이널콜 규칙 요약판(룰북 B안)의 내용입니다.
//
// 뼈대는 game_kit의 [TabletGameRuleSummary]·[PhoneGameRuleSummary]가 그리고,
// 이 파일은 크기별 그림(실제 카드·덱·CALL·하트·프로필)과 문구만 만듭니다.

// ========================[ import ]==========================
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:game_final_call/game_theme.dart';
import 'package:game_final_call/shared/models/game_models.dart';
import 'package:game_final_call/shared/widgets/card_view.dart';
import 'package:game_final_call/shared/widgets/party_pop.dart';
import 'package:game_final_call/tutorial/final_call_tutorial.dart';
import 'package:game_kit/localization/game_locale.dart';
import 'package:game_kit/models/game_room_context.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:game_kit/mosi_ui/mosi_game_art.dart';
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
  Widget build(BuildContext context) => TabletGameRuleSummary(
    palette: finalCallRulePalette,
    content: finalCallRuleContent,
    onReplayTutorial: () => replayRoomGameTutorial(
      context,
      provider: provider,
      tutorial: const FinalCallTutorial(),
    ),
  );
}

class FinalCallPhoneRuleSummary extends StatelessWidget {
  const FinalCallPhoneRuleSummary({super.key, this.uid = ''});

  final String uid;

  @override
  Widget build(BuildContext context) => PhoneGameRuleSummary(
    palette: finalCallRulePalette,
    content: finalCallRuleContent,
  );
}

GameRuleSummaryContent finalCallRuleContent(GameRuleSize size) {
  final tablet = size == GameRuleSize.tablet;
  final card = tablet ? 46.0 : 30.0;
  return GameRuleSummaryContent(
    start: GameRuleStep(
      art: _CardFan(
        cards: const [('red', 7), ('blue', 3), ('green', 9), ('yellow', 2)],
        width: card,
      ),
      title: _t('4장씩 받기', 'Get 4 cards', '各拿 4 张', '各拿 4 張'),
      body: tablet
          ? _t(
              '하트 3개로 시작\n마주 앉은 사람이 내 팀',
              'Start with 3 hearts\nThe player opposite is your partner',
              '以 3 颗爱心开始\n对面的人是队友',
              '以 3 顆愛心開始\n對面的人是隊友',
            )
          : _t(
              '하트 3개 · 마주 앉은 사람이 팀',
              '3 hearts · opposite is your partner',
              '3 颗爱心 · 对面是队友',
              '3 顆愛心 · 對面是隊友',
            ),
    ),
    turn: GameRuleChoice(
      label: _t(
        '내 차례에는 둘 중 하나',
        'On your turn, pick one',
        '轮到你时二选一',
        '輪到你時二選一',
      ),
      options: [
        GameRuleStep(
          art: _DrawSource(width: card),
          title: _t('한 장 가져오기', 'Draw a card', '拿一张牌', '拿一張牌'),
          body: tablet
              ? _t(
                  '덱이나 공개 카드에서 1장\n내 카드와 바꾸거나 버리기',
                  'From the deck or the open card\nswap it in or discard it',
                  '从牌堆或公开牌拿 1 张\n与手牌交换或弃掉',
                  '從牌堆或公開牌拿 1 張\n與手牌交換或棄掉',
                )
              : _t('바꾸거나 버리기', 'Swap or discard', '交换或弃掉', '交換或棄掉'),
        ),
        GameRuleStep(
          art: _CallBadge(
            width: tablet ? 132 : 92,
            height: tablet ? 64 : 44,
            label: tablet,
          ),
          title: 'CALL!',
          body: tablet
              ? _t(
                  '내 패에 자신 있으면 선언',
                  'Declare when you trust your hand',
                  '对手牌有信心就宣布',
                  '對手牌有信心就宣布',
                )
              : _t('자신 있으면 선언', 'Declare when ready', '有信心就宣布', '有信心就宣布'),
        ),
      ],
    ),
    result: GameRuleStep(
      art: Column(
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
      ),
      title: _t('CALL하면 공개', 'CALL reveals all', 'CALL 后公开', 'CALL 後公開'),
      body: tablet
          ? _t(
              '나머지는 한 번 더 바꾼 뒤\n점수가 가장 낮으면 하트를 잃어요',
              'Others swap once more, then\nthe lowest score loses hearts',
              '其他人再换一次后\n分数最低者失去爱心',
              '其他人再換一次後\n分數最低者失去愛心',
            )
          : _t(
              '점수가 가장 낮으면 하트를 잃어요',
              'Lowest score loses hearts',
              '分数最低者失去爱心',
              '分數最低者失去愛心',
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
        body: tablet
            ? _t(
                '팀원 한 명이라도 하트를 다 잃으면\n둘 다 탈락합니다',
                'If either teammate runs out of hearts,\nboth are out',
                '只要一名队员失去全部爱心\n两人一起淘汰',
                '只要一名隊員失去全部愛心\n兩人一起淘汰',
              )
            : _t(
                '한 명이라도 하트를 다 잃으면 둘 다 탈락',
                'One out of hearts, both are out',
                '一人爱心归零，两人都淘汰',
                '一人愛心歸零，兩人都淘汰',
              ),
        below: tablet ? null : _teamTip(short: true),
      ),
    ],
  );
}

String _t(String ko, String en, String zhHans, String zhHant) =>
    GameLocale.select(ko: ko, en: en, zhHans: zhHans, zhHant: zhHant);

/// 팀원이 위험할 때 일부러 점수를 낮춰 대신 하트를 잃는 작전입니다.
Widget _teamTip({required bool short}) => GameRuleTip(
  tag: _t('팀 팁', 'Team tip', '团队技巧', '團隊技巧'),
  text: short
      ? _t(
          '팀원이 위험하면 1장만 맞춰 대신 하트를 잃어 줄 수 있어요',
          'Keep only one card counting to take the loss for your partner',
          '队友危险时，只让 1 张计分，替队友失去爱心',
          '隊友危險時，只讓 1 張計分，替隊友失去愛心',
        )
      : _t(
          '팀원이 위험하면 카드 1장만 점수가 되게 맞춰 일부러 낮게 — 내가 대신 하트를 잃어 줄 수 있어요',
          'If your partner is in danger, keep only one card counting so you score lowest and lose the heart instead',
          '队友危险时，故意只让 1 张牌计分、压低分数——由你替队友失去爱心',
          '隊友危險時，故意只讓 1 張牌計分、壓低分數——由你替隊友失去愛心',
        ),
);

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
          child: Text(
            GameRuleCopy.or,
            style: scope.body(size: scope.isTablet ? 13 : 11),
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
      color: FinalCallColors.red,
      borderRadius: BorderRadius.circular(height * .25),
      border: Border.all(color: FinalCallColors.ink, width: 4),
      boxShadow: const [
        BoxShadow(color: FinalCallColors.ink, offset: Offset(0, 5)),
      ],
    ),
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          'CALL!',
          style:
              MosiFonts.sans(
                size: height * .4,
                weight: FontWeight.w700,
                color: MosiColors.white,
                height: 1.05,
              ).copyWith(
                shadows: const [
                  Shadow(color: FinalCallColors.ink, offset: Offset(2, 2)),
                ],
              ),
        ),
        if (label)
          Text(
            _t('꾹 눌러서 선언', 'Hold to call', '长按宣布', '長按宣布'),
            style: MosiFonts.sans(
              size: 11,
              weight: FontWeight.w700,
              color: MosiColors.white,
            ),
          ),
      ],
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
                          child: CustomPaint(painter: _CrackPainter()),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '−$count',
            style: scope.title(
              size: big ? 20 : 14,
              color: scope.palette.accent,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            label,
            style: scope.body(size: big ? 14 : 11, color: scope.palette.fg),
          ),
        ],
      ),
    );
  }
}

class _CrackPainter extends CustomPainter {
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
        ..color = FinalCallColors.ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4 * sx
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant _CrackPainter oldDelegate) => false;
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
    final label = tablet ? 15.0 : 11.0;
    final expr = tablet ? 18.0 : 12.0;
    Widget line(String kind, String formula, bool mine) => FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: label * 4.4,
            child: Text(kind, style: scope.body(size: label)),
          ),
          Text(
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
              child: Text(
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
              Text(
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
              if (tablet) ...[
                const SizedBox(height: 6),
                _teamTip(short: false),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
