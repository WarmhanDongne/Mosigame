// [rule_summary.dart] ELEVEN 규칙 요약판(룰북 B안)의 내용입니다.
//
// 뼈대는 game_kit의 [PhoneGameRuleSummary](휴대폰 가로 720×351)가 그리고, 이 파일은
// 크기별 그림(실제 ELEVEN 타일)과 문구만 만듭니다. 태블릿은 [TabletGameRuleSummary]
// (1040×680)로 같은 내용을 씁니다(tablet_board.dart의 showElevenTabletRules).
// 태블릿의 '게임 설명 다시 보기'는 방 전체가 함께 보는 첫 플레이 튜토리얼을 엽니다.

// ========================[ import ]==========================
import 'package:flutter/material.dart';
import 'package:game_kit/localization/game_locale.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:game_kit/mosi_ui/mosi_game_art.dart';
import 'package:game_kit/models/game_room_context.dart';
import 'package:game_kit/rulebook/game_rule_summary.dart';
import 'package:game_eleven/shared/widgets/noir_tile.dart';
import 'package:game_eleven/tutorial/eleven_tutorial.dart';

// ============================================================

/// 시안 강조색입니다. 로비 빨강(#C9242A)은 먹색 바탕 위 대비가 2.75라
/// 머리글·화살표·'또는'에는 이 색(대비 5.48)을 씁니다.
const elevenRuleAccent = Color(0xFFFF6B5E);

/// 게임 화면 위에 까는 딤(검정 .86)입니다.
const elevenRuleBarrier = Color(0xDB000000);

/// 로비 ELEVEN 색(먹색 바탕·크림 글자·빨강 버튼)에 시안 강조색만 덮어씁니다.
final GameRulePalette elevenRulePalette = GameRulePalette.fromShelf(
  MosiGameArt.eleven.detailTheme,
  accent: elevenRuleAccent,
  shadow: MosiGameArt.eleven.detailTheme.deep,
);

/// 휴대폰 규칙 요약판입니다. '게임 설명 다시 보기' 없이 '알겠어요' 하나만 둡니다.
class ElevenPhoneRuleSummary extends StatelessWidget {
  const ElevenPhoneRuleSummary({super.key});

  @override
  Widget build(BuildContext context) => PhoneGameRuleSummary(
    palette: elevenRulePalette,
    content: elevenRuleContent,
  );
}

/// 태블릿 규칙 요약판입니다.
///
/// [provider]가 있으면 '게임 설명 다시 보기'로 방 전체 첫 플레이 튜토리얼을 엽니다.
/// 방 정보 없이 그리는 검수 화면에서는 버튼을 두지 않습니다.
class ElevenTabletRuleSummary extends StatelessWidget {
  const ElevenTabletRuleSummary({super.key, this.provider});

  final GameRoomContext? provider;

  @override
  Widget build(BuildContext context) {
    final provider = this.provider;
    return TabletGameRuleSummary(
      palette: elevenRulePalette,
      content: elevenRuleContent,
      onReplayTutorial: provider == null
          ? null
          : () => replayRoomGameTutorial(
              context,
              provider: provider,
              tutorial: const ElevenFirstPlayTutorial(),
            ),
    );
  }
}

GameRuleSummaryContent elevenRuleContent(GameRuleSize size) {
  final tablet = size == GameRuleSize.tablet;
  final portrait = size == GameRuleSize.phonePortrait;
  double pick(double t, double p, double l) => tablet ? t : (portrait ? p : l);
  return GameRuleSummaryContent(
    start: GameRuleStep(
      art: _BackStack(tileHeight: pick(96, 50, 46)),
      label: GameRuleCopy.start,
      title: _t('카드 뽑아 선공 정하기', 'Draw for first move', '抽牌决定先手', '抽牌決定先手'),
      body: _t(
        '뒤집힌 11장 중 한 장씩, 큰 숫자가 먼저 내요',
        'Draw 1 of 11 hidden cards; higher plays first',
        '从 11 张背面牌中各抽一张，数字大的先出',
        '從 11 張背面牌中各抽一張，數字大的先出',
      ),
    ),
    turn: GameRuleChoice(
      label: _t(
        '내 차례에는 60초 안에 둘 중 하나',
        'On your turn, pick one within 60s',
        '轮到你时，60 秒内二选一',
        '輪到你時，60 秒內二選一',
      ),
      options: [
        GameRuleStep(
          art: _TileFan(values: const [0, 6, 11], tileHeight: pick(86, 56, 48)),
          title: _t('흑 타일 내기', 'Play a black tile', '出黑牌', '出黑牌'),
          body: _t(
            '0·2·4·6·8·11 중 한 장',
            'One of 0·2·4·6·8·11',
            '0·2·4·6·8·11 中选一张',
            '0·2·4·6·8·11 中選一張',
          ),
        ),
        GameRuleStep(
          art: _TileFan(values: const [1, 5, 9], tileHeight: pick(86, 56, 48)),
          title: _t('백 타일 내기', 'Play a white tile', '出白牌', '出白牌'),
          body: _t(
            '1·3·5·7·9 중 한 장',
            'One of 1·3·5·7·9',
            '1·3·5·7·9 中选一张',
            '1·3·5·7·9 中選一張',
          ),
        ),
      ],
    ),
    result: GameRuleStep(
      label: _t('둘 다 내면', 'When both have played', '双方都出牌后', '雙方都出牌後'),
      art: _SumRows(tileHeight: pick(40, 24, 22)),
      title: _t('이기면 +1점', 'Win: +1 point', '赢了 +1 分', '贏了 +1 分'),
      body: _t('다음 라운드 선공', 'and go first next round', '下一回合先出', '下一回合先出'),
    ),
    notes: [
      _MustKnowNote(size: size),
      _GoalNote(
        title: _t(
          '11라운드 동안 더 많이 이기세요',
          'Win more of the 11 rounds',
          '11 回合中赢得更多',
          '11 回合中贏得更多',
        ),
        body: _t(
          '점수 차가 남은 라운드보다 커지면 바로 끝나요. 11라운드 뒤 점수가 같으면 무승부예요',
          'It ends early once the lead exceeds the rounds left. Tied after 11 rounds is a draw',
          '分差大于剩余回合数时立即结束。11 回合后同分即为平局',
          '分差大於剩餘回合數時立即結束。11 回合後同分即為平局',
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

/// 룰북 그림 타일: 안내 카드(50×66)와 같고 좌상단 작은 숫자만 뺍니다.
/// 그림이 작아 숫자가 두 개 보이면 헷갈리므로 가운데 숫자 하나만 둡니다.
final ElevenTileSpec elevenRuleTileSpec = _withoutCornerNumber(
  ElevenTileSpec.phoneGuide,
);

ElevenTileSpec _withoutCornerNumber(ElevenTileSpec s) => ElevenTileSpec(
  size: s.size,
  radius: s.radius,
  numberSize: s.numberSize,
  border: s.border,
  shadow: s.shadow,
  innerInset: s.innerInset,
  innerRadius: s.innerRadius,
  dotRadius: s.dotRadius,
  dotAnchor: s.dotAnchor,
  inHistoryRow: s.inHistoryRow,
);

/// 실제 타일(룰북 [elevenRuleTileSpec])을 [height]에 맞춰 같은 비율로 줄인 그림입니다.
class _Tile extends StatelessWidget {
  const _Tile({
    required this.height,
    this.value,
    this.back = false,
    this.state = ElevenTileState.normal,
  });

  final double height;
  final int? value;
  final bool back;
  final ElevenTileState state;

  static final _spec = elevenRuleTileSpec;

  @override
  Widget build(BuildContext context) {
    final value = this.value;
    final face = back || value == null
        ? ElevenTileFace.back
        : ElevenTileFace.ofValue(value);
    return SizedBox(
      width: height * _spec.size.width / _spec.size.height,
      height: height,
      child: FittedBox(
        child: ElevenNoirTile(
          face: face,
          spec: _spec,
          value: value,
          state: state,
          creamEdge: face != ElevenTileFace.white,
        ),
      ),
    );
  }
}

/// ① 뒤집힌 뽑기 카드 묶음입니다.
class _BackStack extends StatelessWidget {
  const _BackStack({required this.tileHeight});

  final double tileHeight;

  static const _count = 4;

  @override
  Widget build(BuildContext context) {
    final width = tileHeight * 50 / 66;
    final step = width * .42;
    return ExcludeSemantics(
      child: SizedBox(
        width: width + step * (_count - 1),
        height: tileHeight,
        child: Stack(
          children: [
            for (var i = 0; i < _count; i++)
              Positioned(
                left: i * step,
                top: 0,
                child: _Tile(height: tileHeight, back: true),
              ),
          ],
        ),
      ),
    );
  }
}

/// ② 같은 색 타일 세 장을 살짝 겹쳐 펼친 그림입니다.
class _TileFan extends StatelessWidget {
  const _TileFan({required this.values, required this.tileHeight});

  final List<int> values;
  final double tileHeight;

  @override
  Widget build(BuildContext context) {
    final width = tileHeight * 50 / 66;
    final step = width * .72;
    return ExcludeSemantics(
      child: SizedBox(
        width: width + step * (values.length - 1),
        height: tileHeight,
        child: Stack(
          children: [
            for (var i = 0; i < values.length; i++)
              Positioned(
                left: i * step,
                top: 0,
                child: _Tile(height: tileHeight, value: values[i]),
              ),
          ],
        ),
      ),
    );
  }
}

/// ③ 합 < 10 → 큰 수 승 / 합 ≥ 10 → 작은 수 승. 이긴 타일에 빨간 외곽선을 둡니다.
class _SumRows extends StatelessWidget {
  const _SumRows({required this.tileHeight});

  final double tileHeight;

  @override
  Widget build(BuildContext context) {
    final scope = GameRuleScope.of(context);
    final fontSize = scope.isTablet ? 16.0 : 13.0;
    Widget row((int, int) pair, int winner, String text) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _Tile(
          height: tileHeight,
          value: pair.$1,
          state: pair.$1 == winner
              ? ElevenTileState.guideWin
              : ElevenTileState.guideLose,
        ),
        SizedBox(width: tileHeight * .16),
        _Tile(
          height: tileHeight,
          value: pair.$2,
          state: pair.$2 == winner
              ? ElevenTileState.guideWin
              : ElevenTileState.guideLose,
        ),
        SizedBox(width: tileHeight * .34),
        Text(
          text,
          maxLines: 1,
          style: MosiFonts.sans(
            size: fontSize,
            weight: FontWeight.w700,
            color: scope.palette.fg,
          ),
        ),
      ],
    );
    // 칸이 좁은 언어에서도 넘치지 않게 칸보다 크면 같이 줄입니다.
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Padding(
        // 이긴 타일 외곽선(4+3)이 잘리지 않게 둘레를 비웁니다.
        padding: const EdgeInsets.all(3),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            row(
              (3, 4),
              4,
              _t(
                '합 < 10 → 큰 수 승',
                'Sum < 10 → higher wins',
                '和 < 10 → 大者胜',
                '和 < 10 → 大者勝',
              ),
            ),
            SizedBox(height: scope.isTablet ? 12 : 6),
            row(
              (6, 7),
              6,
              _t(
                '합 ≥ 10 → 작은 수 승',
                'Sum ≥ 10 → lower wins',
                '和 ≥ 10 → 小者胜',
                '和 ≥ 10 → 小者勝',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 아래 왼쪽 '꼭 알아야 할 규칙' 세 줄입니다.
class _MustKnowNote extends StatelessWidget {
  const _MustKnowNote({required this.size});

  final GameRuleSize size;

  @override
  Widget build(BuildContext context) {
    final scope = GameRuleScope.of(context);
    final tablet = size == GameRuleSize.tablet;
    // 휴대폰은 칸이 낮아서 줄마다 한 줄로 쓰고, 그림도 겹쳐 좁게 둡니다. 그래야
    // 칸 전체가 줄어들지 않아 글자가 작아지지 않습니다.
    final tile = tablet ? 30.0 : 18.0;
    final tileWidth = tile * 50 / 66;
    final artWidth = tileWidth * 1.55;
    final fontSize = tablet ? 16.0 : 13.0;
    Widget line(Widget art, String strong, String rest) => Padding(
      padding: EdgeInsets.only(top: tablet ? 12 : 5),
      child: Row(
        children: [
          SizedBox(
            width: artWidth,
            child: Center(child: art),
          ),
          SizedBox(width: tablet ? 12 : 8),
          Expanded(
            // 한 줄에 다 들어가지 않는 언어만 그 줄을 조금 줄입니다.
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: strong,
                      style: scope.title(size: fontSize),
                    ),
                    TextSpan(
                      text: ' · $rest',
                      style: scope.body(size: fontSize),
                    ),
                  ],
                ),
                maxLines: 1,
              ),
            ),
          ),
        ],
      ),
    );
    // 이긴 쪽이 있으면 이긴 타일은 외곽선, 진 타일은 흐리게 그립니다.
    ElevenTileState stateOf(int value, int? winner) => switch (winner) {
      null => ElevenTileState.normal,
      _ when winner == value => ElevenTileState.guideWin,
      _ => ElevenTileState.guideLose,
    };
    Widget pair(int a, int b, {int? winner}) => ExcludeSemantics(
      child: SizedBox(
        width: artWidth,
        height: tile,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            _Tile(height: tile, value: a, state: stateOf(a, winner)),
            Positioned(
              left: tileWidth * .55,
              child: _Tile(height: tile, value: b, state: stateOf(b, winner)),
            ),
          ],
        ),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          _t('꼭 알아야 할 규칙', 'Good to know', '必须知道的规则', '必須知道的規則'),
          maxLines: 1,
          style: scope.title(size: tablet ? 21 : scope.titleSize),
        ),
        line(
          pair(9, 11, winner: 11),
          _t(
            '합이 20이면 11 승리',
            'Sum 20: 11 wins',
            '和为 20 时 11 胜',
            '和為 20 時 11 勝',
          ),
          _t(
            '9와 11이 만나면 11이 이겨요',
            '11 beats 9',
            '9 遇上 11，11 获胜',
            '9 遇上 11，11 獲勝',
          ),
        ),
        line(
          pair(5, 5),
          _t('동점이면 둘 다 0점', 'Tie: no points', '平手双方 0 分', '平手雙方 0 分'),
          _t('선공은 그대로', 'same player goes first', '先手不变', '先手不變'),
        ),
        line(
          _TimerBadge(size: tile),
          _t('60초가 지나면', 'After 60 seconds', '60 秒后', '60 秒後'),
          _t(
            '남은 타일 하나가 무작위로 나가요',
            'a random tile is played for you',
            '随机打出一张剩余的牌',
            '隨機打出一張剩餘的牌',
          ),
        ),
      ],
    );
  }
}

/// '60' 시간 동그라미입니다.
class _TimerBadge extends StatelessWidget {
  const _TimerBadge({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    final palette = GameRuleScope.of(context).palette;
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: palette.line,
          border: Border.all(color: palette.accent, width: 2),
        ),
        child: Text(
          '60',
          style: MosiFonts.sans(
            size: size * .4,
            weight: FontWeight.w700,
            color: palette.fg,
          ),
        ),
      ),
    );
  }
}

/// 목표 칸입니다. 그림 없이 제목과 설명만 두고 글자는 [GameRuleNote]와 같게 씁니다.
class _GoalNote extends StatelessWidget {
  const _GoalNote({required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final scope = GameRuleScope.of(context);
    final big = scope.isTablet;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        MosiBalancedText(
          title,
          maxLines: 2,
          style: scope.title(size: big ? 21 : scope.titleSize + .5),
        ),
        const SizedBox(height: 3),
        MosiBalancedText(
          body,
          maxLines: 4,
          style: scope.body(size: big ? 16 : scope.bodySize),
        ),
      ],
    );
  }
}
