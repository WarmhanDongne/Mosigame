// [game_detail_parts.dart] 는 태블릿 게임 상세의 '구성품' 판을 그리는 파일이다.
//
// - [Platform] : 태블릿 로비 · 게임 상세
// - [Widget] : 위에는 구성품, 아래에는 세 줄짜리 간단 규칙
//
// 즉, 긴 설명 없이 무엇이 들어 있고 어떻게 노는지 한눈에 보이게 하기 위해 필요한 파일이다.
part of 'game_detail_previews.dart';

/// 등록된 게임이면 구성품 판을, 아니면 null을 돌려줍니다.
///
/// [playerCount]는 지금 방의 참가자 수입니다. 인원에 따라 달라지는 구성품은
/// 이 값에 맞는 칸을 노란색으로 표시합니다.
Widget? buildGameParts(String gameId, {int? playerCount}) =>
    GamePresentationCatalog.find(gameId)?.parts(playerCount);

abstract final class GamePartsBuilders {
  static Widget liars(int? count) => _LiarParts(playerCount: count);
  static Widget finalCall(int? count) => const _FinalParts();
  static Widget mafia(int? count) => const _MafiaParts();
  static Widget holdem(int? count) => const _HoldemParts();
  static Widget yutClassic(int? count) => const _YutParts(strategy: false);
  static Widget yutStrategy(int? count) => const _YutParts(strategy: true);
  static Widget yutEdition(int? count) =>
      const _YutParts(strategy: true, edition: true);
  static Widget rouletteGame(int? count) => const _RussianRouletteParts();
  static Widget elevenGame(int? count) => const _ElevenParts();
  static Color liarsBackground({
    MosiColorTheme mosiTheme = MosiColorTheme.base,
  }) => mosiTheme.pick(MosiColorRole.darkSurface, _liarPartsGround);
  static Color finalCallBackground({
    MosiColorTheme mosiTheme = MosiColorTheme.base,
  }) => mosiTheme.pick(MosiColorRole.darkSurface, FinalCallColors.night);
  static Color rouletteBackground({
    MosiColorTheme mosiTheme = MosiColorTheme.base,
  }) => mosiTheme.pick(MosiColorRole.darkSurface, roulette.RouletteColors.ink);
  static Color elevenBackground({
    MosiColorTheme mosiTheme = MosiColorTheme.base,
  }) =>
      mosiTheme.pick(MosiColorRole.darkSurface, eleven.ElevenNoirColors.table);
}

/// 구성품 탭에서 상세 상자 바탕을 게임 색으로 칠할 때의 색입니다.
///
/// 구성품 판 안쪽에만 색을 깔면 기기 크기에 따라 상자 테두리와 판 사이에
/// 상자 바탕색 띠가 보입니다. 상자 자체를 칠해 띠가 생기지 않게 합니다.
Color? gamePartsBackground(
  String gameId, {
  MosiColorTheme mosiTheme = MosiColorTheme.base,
}) => GamePresentationCatalog.find(
  gameId,
)?.partsBackground?.call(mosiTheme: mosiTheme);

class _RussianRouletteParts extends StatelessWidget {
  const _RussianRouletteParts();

  /// 라이어스·파이널콜과 같은 형식: 흰 블록 없이 게임 바탕(먹색) 위에
  /// 리볼버 1정 · 방패 1인 1개 · 행동 카드 1인 3장을 놓고, 규칙만 흰 블록에 둡니다.
  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: Alignment(0, -0.2),
          radius: 1.1,
          colors: [
            _detailTheme(
              const Color(0xFF2A1A17),
              mosiTheme: MosiColorTheme.of(context),
            ),
            _detailTheme(
              const Color(0xFF151211),
              mosiTheme: MosiColorTheme.of(context),
            ),
            _detailTheme(
              const Color(0xFF070606),
              mosiTheme: MosiColorTheme.of(context),
            ),
          ],
          stops: [0, 0.6, 1],
        ),
      ),
      child: _PartsLayout(
        plainParts: true,
        plainLabelColor: roulette.RouletteColors.gold,
        plainDividerColor: const Color(0x40ECE3D0),
        parts: [
          _Part(
            label: GameLocale.select(
              ko: '리볼버',
              en: 'Revolver',
              zhHans: '左轮手枪',
              zhHant: '左輪手槍',
            ),
            count: GameLocale.select(
              ko: '1정',
              en: '×1',
              zhHans: '1 把',
              zhHant: '1 把',
            ),
            flex: 4,
            child: Container(
              width: 200,
              height: 200,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: _detailTheme(
                  roulette.RouletteColors.red,
                  mosiTheme: MosiColorTheme.of(context),
                ),
                shape: BoxShape.circle,
                border: Border.all(
                  color: _detailTheme(
                    MosiColors.ink,
                    mosiTheme: MosiColorTheme.of(context),
                  ),
                  width: 3,
                ),
                boxShadow: const [
                  BoxShadow(color: Color(0xFF000000), offset: Offset(4, 5)),
                ],
              ),
              child: const roulette.RouletteRevolver(
                size: 184,
                angle: -math.pi / 6,
                disc: false,
              ),
            ),
          ),
          _Part(
            label: GameLocale.select(
              ko: '방패',
              en: 'Shield',
              zhHans: '护盾',
              zhHant: '護盾',
            ),
            count: GameLocale.select(
              ko: '1인 1개',
              en: '1 each',
              zhHans: '每人 1 个',
              zhHant: '每人 1 個',
            ),
            flex: 3,
            child: const Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                roulette.RouletteShield(size: 114),
                SizedBox(height: 18),
                roulette.RouletteShieldTop(width: 150, shadowOpacity: .35),
              ],
            ),
          ),
          _Part(
            label: GameLocale.select(
              ko: '행동 카드',
              en: 'Action cards',
              zhHans: '行动卡',
              zhHant: '行動卡',
            ),
            count: GameLocale.select(
              ko: '1인 3장',
              en: '3 each',
              zhHans: '每人 3 张',
              zhHant: '每人 3 張',
            ),
            flex: 4,
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                roulette.RouletteActionCard(
                  action: roulette.RouletteAction.spin,
                  tilt: -8,
                ),
                SizedBox(width: 4),
                roulette.RouletteActionCard(
                  action: roulette.RouletteAction.shield,
                ),
                SizedBox(width: 4),
                roulette.RouletteActionCard(
                  action: roulette.RouletteAction.none,
                  tilt: 8,
                ),
              ],
            ),
          ),
        ],
        rules: [
          _Rule(
            GameLocale.select(
              ko: '몰래 고르기',
              en: 'Choose secretly',
              zhHans: '秘密选择',
              zhHant: '秘密選擇',
            ),
            GameLocale.select(
              ko: '돌리기·방패·아무것도 안 하기 중 하나를 동시에 골라요. 방패는 두 턴 연속 못 써요.',
              en: 'Everyone picks Spin, Shield or Do nothing at once. No shield two turns in a row.',
              zhHans: '所有人同时选择转动、护盾或什么都不做。护盾不能连续两回合使用。',
              zhHant: '所有人同時選擇轉動、護盾或什麼都不做。護盾不能連續兩回合使用。',
            ),
          ),
          _Rule(
            GameLocale.select(
              ko: '공개하고 돌리기',
              en: 'Reveal and spin',
              zhHans: '公开并转动',
              zhHant: '公開並轉動',
            ),
            GameLocale.select(
              ko: '총구 대상부터 차례로 공개하고, 돌린 사람 수만큼 총구가 한 칸씩 돌아요.',
              en: 'Reveal from the target, then the gun turns one seat per Spin.',
              zhHans: '从枪口对象开始依次公开，枪口按转动人数逐格转动。',
              zhHant: '從槍口對象開始依次公開，槍口按轉動人數逐格轉動。',
            ),
          ),
          _Rule(
            GameLocale.select(ko: '발포', en: 'Fire', zhHans: '开枪', zhHant: '開槍'),
            GameLocale.select(
              ko: '멈춘 자리에 발포! 방패면 막고, 아니면 탈락. 최후의 1인이 이겨요.',
              en: 'Fire at the stop. A shield blocks it, otherwise out. Last one standing wins.',
              zhHans: '向停下的位置开枪！有护盾则挡住，否则淘汰。最后一人获胜。',
              zhHant: '向停下的位置開槍！有護盾則擋住，否則淘汰。最後一人獲勝。',
            ),
          ),
        ],
      ),
    );
  }
}

//=======================구성품 공통 틀==============================
/// 구성품 한 칸입니다. [flex]는 윗줄에서 차지하는 폭의 비율입니다.
class _Part {
  const _Part({
    required this.label,
    required this.child,
    this.count,
    this.flex = 1,
  });

  final String label;
  final String? count;
  final Widget child;
  final int flex;
}

/// 간단 규칙 한 줄입니다. [title]은 두세 글자의 짧은 말, [body]는 한 문장입니다.
class _Rule {
  const _Rule(this.title, this.body);

  final String title;
  final String body;
}

/// 구성품 판의 틀입니다. 위는 구성품 카드 한 장, 아래는 규칙 세 칸입니다.
///
/// 그림은 정해진 크기로 그린 뒤 칸에 맞춰 줄이므로 어느 태블릿에서도 넘치지
/// 않습니다.
class _PartsLayout extends StatelessWidget {
  const _PartsLayout({
    required this.parts,
    required this.rules,
    this.plainParts = false,
    this.plainLabelColor = const Color(0xFFE2C27E),
    this.plainDividerColor = const Color(0x55E2C27E),
    this.middleStrip,
    this.bottomStrip,
  });

  final List<_Part> parts;
  final List<_Rule> rules;
  final Widget? middleStrip;

  /// 규칙 블록 아래에 붙는 줄입니다(ELEVEN 카드 예시).
  final Widget? bottomStrip;

  /// 구성품을 흰 블록 없이 어두운 바탕 위에 바로 놓습니다. 글자는 밝게 씁니다.
  final bool plainParts;

  /// [plainParts]일 때 "구성품" 제목과 칸 구분선 색입니다. 게임 배경에 맞춥니다.
  final Color plainLabelColor;
  final Color plainDividerColor;

  @override
  Widget build(BuildContext context) {
    final partsBody = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SectionLabel('구성품', color: plainParts ? plainLabelColor : null),
        const SizedBox(height: 6),
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (i, part) in parts.indexed) ...[
                if (i > 0)
                  _CellDivider(color: plainParts ? plainDividerColor : null),
                Expanded(
                  flex: part.flex,
                  child: _PartCell(part: part, onDark: plainParts),
                ),
              ],
            ],
          ),
        ),
      ],
    );
    final partsPanel = plainParts
        ? _EnterIn(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(4, 0, 4, 4),
              child: partsBody,
            ),
          )
        : _partsCard(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 14),
            child: partsBody,
          );
    final rulesPanel = _partsCard(
      delay: const Duration(milliseconds: 120),
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _SectionLabel('이렇게 해요'),
          const SizedBox(height: 8),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final (i, rule) in rules.indexed) ...[
                  if (i > 0) const SizedBox(width: 16),
                  Expanded(
                    child: _RuleCell(number: i + 1, rule: rule),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            flex: middleStrip == null && bottomStrip == null ? 11 : 8,
            child: partsPanel,
          ),
          if (middleStrip != null) ...[
            const SizedBox(height: 14),
            Expanded(flex: 3, child: middleStrip!),
          ],
          const SizedBox(height: 14),
          Expanded(flex: 5, child: rulesPanel),
          if (bottomStrip != null) ...[
            const SizedBox(height: 14),
            Expanded(flex: 3, child: bottomStrip!),
          ],
        ],
      ),
    );
  }
}

/// 카드 위쪽의 작은 제목입니다.
class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text, {this.color});

  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) => Text(
    text.localized,
    maxLines: 1,
    style: MosiFonts.sans(
      size: 13,
      weight: FontWeight.w700,
      color: color ?? MosiColors.muted,
      letterSpacing: 1,
    ),
  );
}

/// 구성품 칸 사이의 가는 세로선입니다.
class _CellDivider extends StatelessWidget {
  const _CellDivider({this.color});

  final Color? color;

  @override
  Widget build(BuildContext context) => Container(
    width: 2,
    margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    color: color ?? MosiColors.cream,
  );
}

/// 구성품 한 칸: 그림을 크게, 이름과 수량을 아래에 붙입니다.
class _PartCell extends StatelessWidget {
  const _PartCell({required this.part, this.onDark = false});

  final _Part part;
  final bool onDark;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Expanded(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Center(
            child: FittedBox(fit: BoxFit.contain, child: part.child),
          ),
        ),
      ),
      const SizedBox(height: 6),
      FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              part.label.localized,
              maxLines: 1,
              style: MosiFonts.sans(
                size: 15,
                weight: FontWeight.w700,
                color: onDark ? const Color(0xFFF3EEE6) : MosiColors.navy,
              ),
            ),
            if (part.count != null) ...[
              const SizedBox(width: 6),
              _CountBadge(part.count!, onDark: onDark),
            ],
          ],
        ),
      ),
    ],
  );
}

/// 규칙 한 칸: 번호 · 짧은 제목 · 한 문장.
class _RuleCell extends StatelessWidget {
  const _RuleCell({required this.number, required this.rule});

  final int number;
  final _Rule rule;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Container(
        width: 28,
        height: 28,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: MosiColors.navy,
          shape: BoxShape.circle,
          border: Border.all(color: MosiColors.ink, width: 2),
        ),
        child: Text(
          '$number',
          style: MosiFonts.grotesk(
            size: 14,
            color: MosiColors.white,
            height: 1,
          ),
        ),
      ),
      const SizedBox(width: 10),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              rule.title.localized,
              maxLines: 1,
              style: MosiFonts.sans(
                size: 17,
                weight: FontWeight.w700,
                color: MosiColors.navy,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              rule.body.localized,
              style: MosiFonts.sans(
                size: 14,
                color: MosiColors.navy,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    ],
  );
}

/// 수량을 알리는 남색 알약입니다.
class _CountBadge extends StatelessWidget {
  const _CountBadge(this.text, {this.onDark = false});

  final String text;

  /// 어두운 게임 배경 위에서는 밝은 알약으로 뒤집어 묻히지 않게 합니다.
  final bool onDark;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
    decoration: BoxDecoration(
      color: onDark ? MosiColors.white : MosiColors.navy,
      borderRadius: BorderRadius.circular(999),
      border: Border.all(color: MosiColors.ink, width: 2),
    ),
    child: Text(
      text,
      maxLines: 1,
      style: MosiFonts.grotesk(
        size: 12,
        color: onDark ? MosiColors.navy : MosiColors.white,
        height: 1.2,
      ),
    ),
  );
}

/// 게임 화면 바탕처럼 어두운 판입니다. 버튼·손패를 게임과 같은 색 위에 놓습니다.
Widget _darkPlate(Color color, Widget child, {EdgeInsetsGeometry? padding}) =>
    Container(
      padding: padding ?? const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: MosiColors.ink, width: 2),
      ),
      child: child,
    );

/// 카드를 부채꼴로 펼칩니다. [cards]는 왼쪽부터 놓입니다.
Widget _fan(List<Widget> cards, {double overlap = 18, double spread = 7}) {
  final mid = (cards.length - 1) / 2;
  return Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      for (final (i, card) in cards.indexed)
        Transform.translate(
          offset: Offset(-overlap * i + overlap * mid, (i - mid).abs() * 3),
          child: _rotated(spread * (i - mid), card),
        ),
    ],
  );
}

/// 인원별 전체 카드 수입니다. 서버 덱 규칙([liarsPokerDeckCounts])에서
/// 바로 계산해, 규칙이 바뀌어도 구성품 숫자가 어긋나지 않게 합니다.
/// (2·3인 15장, 4인부터 인원×5장)
final _liarDecks = [
  for (var players = 2; players <= 6; players++)
    (
      players,
      liarsPokerDeckCounts(players).truth + liarsPokerDeckCounts(players).lie,
    ),
];

/// 라이어스 카드와 같은 판화 색입니다.
const _liarTruth = Color(0xFF2E6B4E);
const _liarLie = Color(0xFFB8262B);
const _liarBone = Color(0xFFF3EEE6);
const _liarInk = Color(0xFF17110F);

/// 라이어스 구성품 바탕색입니다. 게임 안 월넛 테이블의 기본색과 같습니다.
const _liarPartsGround = Color(0xFF351707);

//=======================구성품 · 라이어스 포커==============================
/// 흰 블록 없이 게임 월넛 테이블 위에 구성품을 놓고, 규칙만 흰 블록에 둡니다.
class _LiarParts extends StatelessWidget {
  const _LiarParts({this.playerCount});

  final int? playerCount;

  @override
  Widget build(BuildContext context) {
    const wheels = [(16, 4), (15, 5), (12, 11)];
    final buttons = liar.Assets.games.liarsPoker.images.button;
    final current = _liarDecks
        .where((deck) => deck.$1 == playerCount)
        .firstOrNull;
    final (displayPlayers, displayTotal) = current ?? _liarDecks[2];
    final (:truth, :lie) = liarsPokerDeckCounts(displayPlayers);
    final truthCount = truth;
    final lieCount = lie;

    return LiarsPokerWoodTableBackground(
      child: _PartsLayout(
        plainParts: true,
        middleStrip: _LiarPlayerCountStrip(playerCount: playerCount),
        parts: [
          _Part(
            label: GameLocale.select(
              ko: '진실·거짓 카드',
              en: 'Truth & Lie cards',
              zhHans: '真话·谎言牌',
              zhHant: '真話·謊言牌',
            ),
            flex: 5,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _LiarFaceStack(
                  face: LiarsCardFace.truth,
                  color: _liarTruth,
                  label: GameLocale.select(
                    ko: '진실 $truthCount',
                    en: 'Truth $truthCount',
                    zhHans: '真话 $truthCount',
                    zhHant: '真話 $truthCount',
                  ),
                ),
                const SizedBox(width: 14),
                _LiarFaceStack(
                  face: LiarsCardFace.lie,
                  color: _liarLie,
                  delay: .3,
                  label: GameLocale.select(
                    ko: '거짓 $lieCount',
                    en: 'Lie $lieCount',
                    zhHans: '谎言 $lieCount',
                    zhHant: '謊言 $lieCount',
                  ),
                ),
              ],
            ),
          ),
          _Part(
            label: GameLocale.select(
              ko: '한 판 분배',
              en: 'Each round',
              zhHans: '每轮发牌',
              zhHant: '每輪發牌',
            ),
            flex: 5,
            child: _LiarRoundDeal(
              players: displayPlayers,
              total: displayTotal,
              highlighted: current != null,
            ),
          ),
          _Part(
            label: '벌칙 룰렛'.localized,
            flex: 5,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final (i, (all, bad)) in wheels.indexed) ...[
                  if (i > 0) const SizedBox(width: 12),
                  Column(
                    children: [
                      CustomPaint(
                        size: const Size.square(76),
                        painter: _WheelPainter(all: all, bad: bad),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '$bad/$all',
                        style: MosiFonts.grotesk(
                          size: 14,
                          color: LiarsPokerColors.pink,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          _Part(
            label: '버튼'.localized,
            flex: 3,
            child: Semantics(
              image: true,
              label: GameLocale.select(
                ko: 'Liar, 제출, Fold 버튼',
                en: 'LIAR, Submit, and Fold buttons',
                zhHans: 'LIAR、提交与 Fold 按钮',
                zhHant: 'LIAR、提交與 Fold 按鈕',
              ),
              excludeSemantics: true,
              child: _darkPlate(
                MosiColorTheme.of(
                  context,
                ).pick(MosiColorRole.darkSurface, LiarsPokerColors.night),
                // 게임 휴대폰과 같은 버튼 그림입니다.
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final (i, (asset, name)) in [
                      (buttons.buttonLiar, 'Liar'),
                      (
                        buttons.buttonSubmit,
                        GameLocale.select(
                          ko: '제출',
                          en: 'Submit',
                          zhHans: '提交',
                          zhHant: '提交',
                        ),
                      ),
                      (buttons.buttonFold, 'Fold'),
                    ].indexed) ...[
                      if (i > 0) const SizedBox(height: 8),
                      _partsImage(
                        asset.game,
                        GameLocale.select(
                          ko: '$name 버튼',
                          en: '$name button',
                          zhHans: '$name 按钮',
                          zhHant: '$name 按鈕',
                        ),
                        width: 56,
                        height: 56,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
        rules: [
          _Rule(
            GameLocale.select(
              ko: '진실이라 주장',
              en: 'Claim Truth',
              zhHans: '宣称真话',
              zhHant: '宣稱真話',
            ),
            GameLocale.select(
              ko: '1~3장을 뒷면으로 내요. 거짓 카드를 섞어도 돼요.',
              en: 'Play 1–3 cards face down. You may mix in Lies.',
              zhHans: '背面打出 1–3 张，可以混入谎言牌。',
              zhHant: '背面打出 1–3 張，可以混入謊言牌。',
            ),
          ),
          _Rule(
            'LIAR!',
            GameLocale.select(
              ko: '거짓이 하나라도 있으면 낸 사람이, 전부 진실이면 외친 사람이 룰렛을 돌려요.',
              en: 'Any Lie: the player spins. All Truth: the caller spins.',
              zhHans: '有谎言则出牌者转轮盘，全是真话则质疑者转。',
              zhHant: '有謊言則出牌者轉輪盤，全是真話則質疑者轉。',
            ),
          ),
          _Rule(
            '끝까지 생존'.localized,
            GameLocale.select(
              ko: '손패를 비워도 이긴 게 아니에요. 마지막까지 살아남은 한 명이 승리해요.',
              en: 'An empty hand is not a win. The last survivor wins.',
              zhHans: '出完手牌不算赢，最后存活的人获胜。',
              zhHant: '出完手牌不算贏，最後存活的人獲勝。',
            ),
          ),
        ],
      ),
    );
  }
}

/// 진실 또는 거짓 카드 두 장을 겹친 묶음과 장수 알약입니다.
class _LiarFaceStack extends StatelessWidget {
  const _LiarFaceStack({
    required this.face,
    required this.color,
    required this.label,
    this.delay = 0,
  });

  final LiarsCardFace face;
  final Color color;
  final String label;
  final double delay;

  static const double _card = 58;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      _Float(
        delay: delay,
        // 기울인 카드 모서리까지 들어가도록 상자를 넉넉히 잡습니다.
        child: SizedBox(
          width: 96,
          height: 118,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Transform.translate(
                offset: const Offset(-10, 4),
                child: _rotated(
                  -9,
                  LiarsPokerCardView(face: face, rounded: true, width: _card),
                ),
              ),
              Transform.translate(
                offset: const Offset(8, -2),
                child: _rotated(
                  5,
                  LiarsPokerCardView(face: face, rounded: true, width: _card),
                ),
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 8),
      _LiarPill(label: label, color: color, textColor: _liarBone),
    ],
  );
}

/// 한 사람 5장과 끝까지 숨기는 카드(2인만 5장), 지금 인원의 전체 장수를 보여 줍니다.
class _LiarRoundDeal extends StatelessWidget {
  const _LiarRoundDeal({
    required this.players,
    required this.total,
    required this.highlighted,
  });

  final int players;
  final int total;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final caption = MosiFonts.sans(
      size: 14,
      weight: FontWeight.w600,
      color: _liarBone,
    );
    Widget row(List<Widget> cards, String text) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 92,
          height: 40,
          child: Stack(
            children: [
              for (final (i, card) in cards.indexed)
                Positioned(left: i * 14.0, top: 0, child: card),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Text(text, maxLines: 1, style: caption),
      ],
    );
    const hand = [
      LiarsCardFace.truth,
      LiarsCardFace.lie,
      LiarsCardFace.truth,
      LiarsCardFace.truth,
      LiarsCardFace.lie,
    ];
    // 2·3인은 덱이 15장이라 나눠 주고 남는 카드가 생길 수 있습니다.
    final hidden = total - players * 5;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        row(
          [
            for (final face in hand)
              LiarsPokerCardView(face: face, rounded: true, width: 25),
          ],
          GameLocale.select(
            ko: '한 사람 5장',
            en: '5 per player',
            zhHans: '每人 5 张',
            zhHant: '每人 5 張',
          ),
        ),
        const SizedBox(height: 14),
        row(
          [
            for (var i = 0; i < math.min(hidden, 5); i++)
              const LiarsPokerCardView(
                face: LiarsCardFace.back,
                rounded: true,
                width: 25,
              ),
          ],
          hidden > 0
              ? GameLocale.select(
                  ko: '$hidden장은 끝까지 숨김',
                  en: '$hidden stay hidden',
                  zhHans: '$hidden 张全程隐藏',
                  zhHant: '$hidden 張全程隱藏',
                )
              : GameLocale.select(
                  ko: '숨기는 카드 없음',
                  en: 'No hidden cards',
                  zhHans: '没有隐藏牌',
                  zhHant: '沒有隱藏牌',
                ),
        ),
        const SizedBox(height: 16),
        Center(
          child: _LiarPill(
            key: const Key('liar-round-total'),
            label: GameLocale.select(
              ko: '$players명 → $total장',
              en: '$players players → $total cards',
              zhHans: '$players 人 → $total 张',
              zhHant: '$players 人 → $total 張',
            ),
            color: highlighted ? MosiColors.sun : _liarBone,
            textColor: _liarInk,
          ),
        ),
      ],
    );
  }
}

/// 구성품과 규칙 사이에 들어가는 인원별 진실 카드 안내입니다.
///
/// 덱 전체 장수와 비율처럼 이미 다른 영역에서 확인할 수 있는 정보는 반복하지 않고,
/// 게임을 고를 때 필요한 인원수별 진실 카드 수만 크게 보여 줍니다.
class _LiarPlayerCountStrip extends StatelessWidget {
  const _LiarPlayerCountStrip({required this.playerCount});

  final int? playerCount;

  @override
  Widget build(BuildContext context) {
    final columns = [
      for (final (players, _) in _liarDecks)
        (players: players, truth: liarsPokerDeckCounts(players).truth),
    ];
    return Semantics(
      container: true,
      label: GameLocale.select(
        ko: '인원별 진실 카드 수',
        en: 'Truth cards by player count',
        zhHans: '按人数显示真话牌数量',
        zhHant: '按人數顯示真話牌數量',
      ),
      child: Container(
        key: const Key('liar-player-count-strip'),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(
          color: const Color(0x800D0912),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0x80E2C27E), width: 2),
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final compact = constraints.maxWidth < 620;
            return Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: compact ? 82 : 112,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        GameLocale.select(
                          ko: '인원별\n진실 카드',
                          en: 'TRUTH CARDS\nBY PLAYERS',
                          zhHans: '按人数\n真话牌',
                          zhHant: '按人數\n真話牌',
                        ),
                        maxLines: 2,
                        style: MosiFonts.sans(
                          size: 17,
                          height: 1.25,
                          weight: FontWeight.w800,
                          color: _liarBone,
                        ),
                      ),
                    ),
                  ),
                ),
                SizedBox(width: compact ? 4 : 10),
                for (final column in columns)
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: compact ? 2 : 4,
                      ),
                      child: _LiarTruthCountTile(
                        players: column.players,
                        truth: column.truth,
                        highlighted: column.players == playerCount,
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _LiarTruthCountTile extends StatelessWidget {
  const _LiarTruthCountTile({
    required this.players,
    required this.truth,
    required this.highlighted,
  });

  final int players;
  final int truth;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final playerLabel = GameLocale.select(
      ko: '$players인',
      en: '${players}P',
      zhHans: '$players人',
      zhHant: '$players人',
    );
    final truthLabel = GameLocale.select(
      ko: '$truth장',
      en: '$truth cards',
      zhHans: '$truth张',
      zhHant: '$truth張',
    );
    return Semantics(
      label: GameLocale.select(
        ko: '$playerLabel, 진실 카드 $truthLabel',
        en: '$playerLabel, $truthLabel',
        zhHans: '$playerLabel，真话牌 $truthLabel',
        zhHant: '$playerLabel，真話牌 $truthLabel',
      ),
      selected: highlighted,
      child: Container(
        key: Key('liar-player-column-$players'),
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 5),
        decoration: BoxDecoration(
          color: highlighted ? MosiColors.sun : const Color(0x3321100B),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: highlighted ? _liarInk : const Color(0x55E2C27E),
            width: 2,
          ),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                playerLabel,
                maxLines: 1,
                style: MosiFonts.sans(
                  size: 15,
                  height: 1,
                  weight: FontWeight.w700,
                  color: highlighted ? _liarInk : _liarBone,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                truthLabel,
                key: Key('liar-truth-count-$players'),
                maxLines: 1,
                style: MosiFonts.grotesk(
                  size: 24,
                  height: 1,
                  weight: FontWeight.w800,
                  color: highlighted ? _liarInk : const Color(0xFF8FD3AE),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 장수를 적는 둥근 알약입니다.
class _LiarPill extends StatelessWidget {
  const _LiarPill({
    super.key,
    required this.label,
    required this.color,
    required this.textColor,
  });

  final String label;
  final Color color;
  final Color textColor;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(999),
      border: Border.all(color: _liarInk, width: 2),
    ),
    child: Text(
      label,
      maxLines: 1,
      style: MosiFonts.sans(
        size: 13,
        weight: FontWeight.w700,
        color: textColor,
      ),
    ),
  );
}

class _WheelPainter extends CustomPainter {
  const _WheelPainter({required this.all, required this.bad});

  final int all;
  final int bad;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 100);
    const center = Offset(50, 50);
    final rect = Rect.fromCircle(center: center, radius: 46);
    final sweep = 2 * math.pi / all;
    // 칸 경계를 또렷하게: 안전 칸은 흰색·크림색을 번갈아 칠하고 선을 굵게 둡니다.
    // 빨간 칸의 자리(12시부터 시계 방향 [bad]칸)는 그대로입니다.
    final stroke = Paint()
      ..isAntiAlias = true
      ..color = MosiColors.ink
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = 1.8;
    for (var i = 0; i < all; i++) {
      final start = i * sweep - math.pi / 2;
      final path = Path()
        ..moveTo(50, 50)
        ..arcTo(rect, start, sweep, false)
        ..close();
      canvas.drawPath(
        path,
        Paint()
          ..color = i < bad
              ? const Color(0xFFE8231F)
              : i.isEven
              ? MosiColors.white
              : MosiColors.cream,
      );
      canvas.drawPath(path, stroke);
    }
    canvas.drawCircle(
      center,
      46,
      Paint()
        ..color = MosiColors.ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4,
    );
    canvas.drawCircle(center, 9, Paint()..color = MosiColors.ink);
  }

  @override
  bool shouldRepaint(covariant _WheelPainter oldDelegate) =>
      oldDelegate.all != all || oldDelegate.bad != bad;
}

//=======================구성품 · 파이널콜==============================
class _FinalParts extends StatelessWidget {
  const _FinalParts();

  @override
  Widget build(BuildContext context) {
    const colors = ['red', 'blue', 'yellow', 'green'];

    Widget team(String label, Color color, {bool extra = false}) => Container(
      width: 64,
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: extra ? MosiColors.white : color,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: extra ? color : MosiColors.ink, width: 2.5),
      ),
      child: Column(
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < 2; i++)
                Icon(
                  Icons.person_rounded,
                  size: 20,
                  color: extra ? color : MosiColors.white,
                ),
            ],
          ),
          Text(
            label,
            style: MosiFonts.sans(
              size: 12,
              weight: FontWeight.w700,
              color: extra ? color : MosiColors.white,
            ),
          ),
        ],
      ),
    );

    // 라이어스와 같은 형식: 흰 블록 없이 게임 배경(남보라 점무늬) 위에
    // 구성품을 놓고, 규칙만 흰 블록에 둡니다.
    return FinalCallPopBackground(
      child: _PartsLayout(
        plainParts: true,
        plainLabelColor: FinalCallColors.yellow,
        plainDividerColor: const Color(0x40FFFFFF),
        parts: [
          _Part(
            label: '숫자 카드'.localized,
            count: GameLocale.select(
              ko: '4색 × 1~10',
              en: '4 colors × 1–10',
              zhHans: '4 色 × 1–10',
              zhHant: '4 色 × 1–10',
            ),
            flex: 6,
            child: Column(
              children: [
                for (final (row, color) in colors.indexed) ...[
                  if (row > 0) const SizedBox(height: 4),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (var n = 1; n <= 10; n++) ...[
                        if (n > 1) const SizedBox(width: 3),
                        _finalCardFace(color, n, 24),
                      ],
                    ],
                  ),
                ],
              ],
            ),
          ),
          _Part(
            label: '팀'.localized,
            count: '2:2 · 2:2:2',
            flex: 3,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    team(
                      GameLocale.select(
                        ko: '레드',
                        en: 'Red',
                        zhHans: '红队',
                        zhHant: '紅隊',
                      ),
                      FinalCallColors.red,
                    ),
                    const SizedBox(width: 8),
                    team(
                      GameLocale.select(
                        ko: '블루',
                        en: 'Blue',
                        zhHans: '蓝队',
                        zhHant: '藍隊',
                      ),
                      FinalCallColors.blue,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                team(
                  GameLocale.select(
                    ko: '그린',
                    en: 'Green',
                    zhHans: '绿队',
                    zhHant: '綠隊',
                  ),
                  FinalCallColors.green,
                  extra: true,
                ),
              ],
            ),
          ),
          _Part(
            label: '팀 하트'.localized,
            count: GameLocale.select(
              ko: '3개',
              en: '3',
              zhHans: '3 个',
              zhHant: '3 個',
            ),
            flex: 3,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const FinalCallPopHeart(color: FinalCallColors.red, size: 34),
                const SizedBox(width: 8),
                const FinalCallPopHeart(color: FinalCallColors.red, size: 34),
                const SizedBox(width: 8),
                _Float(
                  child: const FinalCallPopHeart(
                    color: FinalCallColors.red,
                    size: 34,
                  ),
                ),
              ],
            ),
          ),
          _Part(
            label: '선언'.localized,
            flex: 3,
            child: Semantics(
              image: true,
              excludeSemantics: true,
              label: GameLocale.select(
                ko: 'CALL 버튼',
                en: 'CALL button',
                zhHans: 'CALL 按钮',
                zhHant: 'CALL 按鈕',
              ),
              child: FinalCallPopBox(
                color: FinalCallColors.red,
                radius: 14,
                borderWidth: 3,
                shadowDepth: 4,
                width: 120,
                height: 54,
                child: Center(
                  child: Text(
                    'CALL!',
                    style: finalCallPopText(
                      22,
                      color: Colors.white,
                      shadows: finalCallPopOutline(
                        2,
                        MosiColorTheme.of(context),
                      ),
                      mosiTheme: MosiColorTheme.of(context),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
        rules: const [
          _Rule('점수', '손패 4장에서 같은 색 합과 같은 숫자 합 중 큰 쪽이에요.'),
          _Rule('내 차례', '카드 1장을 가져와 손패와 바꾸거나 그대로 버려요.'),
          _Rule('CALL!', '자신 있으면 선언해요. 점수가 가장 낮은 사람이 하트를 잃어요.'),
        ],
      ),
    );
  }
}

//=======================구성품 · 마피아==============================
class _MafiaParts extends StatelessWidget {
  const _MafiaParts();

  @override
  Widget build(BuildContext context) {
    final groups = [
      (
        GameLocale.select(
          ko: '시민 팀',
          en: 'Citizens',
          zhHans: '市民阵营',
          zhHant: '市民陣營',
        ),
        19,
        ['citizen', 'police', 'doctor', 'bodyguard'],
      ),
      (
        GameLocale.select(
          ko: '마피아 팀',
          en: 'Mafia',
          zhHans: '黑手党阵营',
          zhHant: '黑手黨陣營',
        ),
        15,
        ['mafia', 'mafia_boss', 'spy', 'madam'],
      ),
      (
        GameLocale.select(ko: '중립', en: 'Neutral', zhHans: '中立', zhHant: '中立'),
        9,
        ['jester', 'survivor', 'cult_leader', 'vampire'],
      ),
    ];

    Widget roleCard(String id) {
      final role = MafiaRoles.find(id)!;
      return _partsImage(
        role.card!,
        GameLocale.select(
          ko: '${role.localizedDisplayName} 역할 카드',
          en: '${role.localizedDisplayName} role card',
          zhHans: '${role.localizedDisplayName}身份牌',
          zhHant: '${role.localizedDisplayName}身分牌',
        ),
        width: 52,
        height: 76,
      );
    }

    return _PartsLayout(
      parts: [
        for (final (name, count, ids) in groups)
          _Part(
            label: name,
            count: GameLocale.select(
              ko: '$count종',
              en: '$count roles',
              zhHans: '$count 种',
              zhHant: '$count 種',
            ),
            child: _fan(
              [for (final id in ids) roleCard(id)],
              overlap: 14,
              spread: 6,
            ),
          ),
      ],
      rules: const [
        _Rule('밤', '신분별로 몰래 능력을 써요. 선택은 비공개예요.'),
        _Rule('낮', '토론한 뒤 비밀 투표로 한 명을 처형해요.'),
        _Rule('승리', '위협을 모두 없애면 시민, 수가 따라잡으면 마피아가 이겨요.'),
      ],
    );
  }
}

//=======================구성품 · 홀덤==============================
class _HoldemParts extends StatelessWidget {
  const _HoldemParts();

  @override
  Widget build(BuildContext context) {
    final suits = [
      (
        _holdemCard('a', 'spades'),
        GameLocale.select(ko: '스페이드', en: 'Spades', zhHans: '黑桃', zhHant: '黑桃'),
      ),
      (
        _holdemCard('k', 'hearts'),
        GameLocale.select(ko: '하트', en: 'Hearts', zhHans: '红桃', zhHant: '紅心'),
      ),
      (
        _holdemCard('q', 'diamonds'),
        GameLocale.select(
          ko: '다이아',
          en: 'Diamonds',
          zhHans: '方块',
          zhHant: '方塊',
        ),
      ),
      (
        _holdemCard('j', 'clubs'),
        GameLocale.select(ko: '클로버', en: 'Clubs', zhHans: '梅花', zhHant: '梅花'),
      ),
    ];

    Widget face(HoldemCardModel card, double width) =>
        HoldemCardView(card: card, width: width, layout: HoldemCardLayout.hand);

    return _PartsLayout(
      parts: [
        _Part(
          label: '카드'.localized,
          count: GameLocale.select(
            ko: '52장',
            en: '52 cards',
            zhHans: '52 张',
            zhHant: '52 張',
          ),
          flex: 5,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final (i, (card, name)) in suits.indexed) ...[
                if (i > 0) const SizedBox(width: 10),
                Column(
                  children: [
                    _Float(
                      delay: i * .3,
                      child: SizedBox(
                        width: 60,
                        height: 82,
                        child: Stack(
                          children: [
                            Positioned(
                              left: 6,
                              top: 0,
                              child: _holdemBackCard(52),
                            ),
                            Positioned(left: 0, top: 6, child: face(card, 52)),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      name,
                      style: MosiFonts.sans(
                        size: 12,
                        weight: FontWeight.w700,
                        color: MosiColors.navy,
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
        _Part(
          label: '시작 칩'.localized,
          count: '1,000',
          flex: 3,
          child: SizedBox(
            width: 90,
            height: 80,
            child: Stack(
              children: [
                for (var i = 0; i < 5; i++)
                  Positioned(
                    left: 20 + (i.isEven ? 0 : 4),
                    bottom: i * 9.0,
                    child: const HoldemChip(size: 40),
                  ),
              ],
            ),
          ),
        ),
        _Part(
          label: '버튼'.localized,
          flex: 4,
          child: Semantics(
            image: true,
            label: GameLocale.select(
              ko: 'Fold, Call, Raise 버튼',
              en: 'Fold, Call, and Raise buttons',
              zhHans: 'Fold、Call 与 Raise 按钮',
              zhHant: 'Fold、Call 與 Raise 按鈕',
            ),
            child: ExcludeSemantics(
              child: IgnorePointer(
                // 초록 판 대신 버튼마다 초록 그림자를 둬 흰 바탕과 구분합니다.
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _puckGlow(
                      HoldemPuckButton(
                        label: 'Fold',
                        dark: true,
                        size: 52,
                        onPressed: () {},
                      ),
                    ),
                    const SizedBox(width: 12),
                    _puckGlow(
                      HoldemPuckButton(
                        label: 'Call',
                        amount: '400',
                        size: 58,
                        onPressed: () {},
                      ),
                    ),
                    const SizedBox(width: 12),
                    _puckGlow(
                      HoldemPuckButton(
                        label: 'Raise',
                        size: 52,
                        onPressed: () {},
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
      rules: const [
        _Rule('카드 조합', '내 카드 2장과 공용 카드 5장으로 가장 강한 5장을 만들어요.'),
        _Rule('베팅', '라운드마다 폴드·콜·레이즈 등으로 팟을 겨뤄요.'),
        _Rule('토너먼트', '블라인드가 5판마다 두 배가 돼요. 마지막 한 명이 승리해요.'),
      ],
    );
  }
}

/// 퍽 버튼 둘레에 초록 그림자를 얕게 깔아 흰 바탕에서도 모양이 보이게 합니다.
Widget _puckGlow(Widget puck) => DecoratedBox(
  decoration: BoxDecoration(
    shape: BoxShape.circle,
    boxShadow: [
      BoxShadow(
        color: HoldemColors.felt.withValues(alpha: .75),
        blurRadius: 12,
        spreadRadius: 3,
        offset: const Offset(0, 3),
      ),
    ],
  ),
  child: puck,
);

//=======================윷놀이 3종 구성품 판==============================
// 시안 `게임 상세 · 구성품`을 옮겼습니다: 윷판 1개, 얼굴이 들어간 윷가락 4개,
// 팀 말 더미 둘. 일반판은 네 사람의 말 네 묶음, 에디션은 홀로그램 부품입니다.
class _YutParts extends StatelessWidget {
  const _YutParts({required this.strategy, this.edition = false});

  final bool strategy;
  final bool edition;

  static const _characters = ['frog', 'cat', 'crab', 'whale'];

  @override
  Widget build(BuildContext context) {
    final board = Container(
      width: 240,
      height: 240,
      decoration: BoxDecoration(
        color: edition ? yut.YutColors.night : const Color(0xFFC98A4B),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: edition ? yut.YutColors.lilac : MosiColors.ink,
          width: 3,
        ),
        boxShadow: const [BoxShadow(color: _deepest, offset: Offset(5, 5))],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(11),
        // 일반·전략 윷놀이는 게임과 같은 오크 판(E안), 에디션은 홀로그램 판입니다.
        child: edition
            ? Image(image: yut.YutImages.boardHolo, fit: BoxFit.fill)
            : const yut.YutOakBoard(side: 234),
      ),
    );
    final sticks = Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (final (i, angle) in [-8.0, -3.0, 3.0, 8.0].indexed)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 3),
            child: Transform.rotate(
              angle: angle * math.pi / 180,
              child: yut.YutStick(
                // 일반판은 한 사람이 던지는 윷 네 개, 전략판은 사람마다 하나입니다.
                front: strategy || i != 2,
                width: 46,
                edition: edition,
                characterId: strategy ? _characters[i] : _characters.first,
                marked: !strategy && i == 2,
              ),
            ),
          ),
      ],
    );
    final teams = strategy
        ? [yut.YutTeam.blue, yut.YutTeam.white]
        : [
            yut.YutTeam.east,
            yut.YutTeam.south,
            yut.YutTeam.west,
            yut.YutTeam.north,
          ];
    final pieceSize = strategy ? 66.0 : 46.0;
    final stacks = SizedBox(
      width: strategy ? 186 : 210,
      height: strategy ? 128 : 112,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          for (final (t, team) in teams.indexed)
            // 일반판은 한 사람에 2개, 전략판은 한 팀에 4개입니다.
            for (final (k, dx) in [
              10.0,
              12.0,
              6.0,
              16.0,
            ].take(strategy ? 4 : 2).indexed)
              Positioned(
                left: (strategy ? 98.0 : 52.0) * t + dx * (strategy ? 1 : .6),
                bottom: k * (strategy ? 14.0 : 11.0),
                child: yut.YutPieceToken(
                  team: team,
                  label: '',
                  size: pieceSize,
                  edition: edition,
                  characterId: strategy ? null : _characters[t],
                ),
              ),
        ],
      ),
    );
    final piecesCount = strategy && !edition
        ? GameLocale.select(
            ko: '청 4 · 홍 4',
            en: 'Blue 4 · Red 4',
            zhHans: '青 4 · 红 4',
            zhHant: '青 4 · 紅 4',
          )
        : strategy
        ? GameLocale.select(
            ko: '청 4 · 백 4',
            en: 'Blue 4 · White 4',
            zhHans: '青 4 · 白 4',
            zhHant: '青 4 · 白 4',
          )
        : GameLocale.select(
            ko: '4색 · 2개씩',
            en: '4 colors · 2 each',
            zhHans: '4色 · 各2枚',
            zhHant: '4色 · 各2枚',
          );
    return _PartsLayout(
      parts: [
        _Part(
          label: GameLocale.select(
            ko: '윷판',
            en: 'Board',
            zhHans: '柶盘',
            zhHant: '柶盤',
          ),
          count: GameLocale.select(
            ko: '1개',
            en: '1',
            zhHans: '1个',
            zhHant: '1個',
          ),
          flex: 13,
          child: _Float(child: board),
        ),
        _Part(
          label: GameLocale.select(
            ko: '윷가락',
            en: 'Sticks',
            zhHans: '柶',
            zhHant: '柶',
          ),
          count: strategy
              ? GameLocale.select(
                  ko: '4개 · 1인 1개',
                  en: '4 · 1 each',
                  zhHans: '4根 · 每人1根',
                  zhHant: '4根 · 每人1根',
                )
              : GameLocale.select(
                  ko: '4개',
                  en: '4 sticks',
                  zhHans: '4根',
                  zhHant: '4根',
                ),
          flex: 10,
          child: _Float(delay: .3, child: sticks),
        ),
        _Part(
          label: GameLocale.select(
            ko: '말',
            en: 'Pieces',
            zhHans: '棋子',
            zhHant: '棋子',
          ),
          count: piecesCount,
          flex: 10,
          child: _Float(delay: .6, child: stacks),
        ),
      ],
      rules: strategy
          ? [
              _Rule(
                GameLocale.select(
                  ko: '앞·뒤 고르기',
                  en: 'Pick a side',
                  zhHans: '选正反',
                  zhHant: '選正反',
                ),
                GameLocale.select(
                  ko: '네 명이 각자 윷 하나의 앞이나 뒤를 골라요. 공개 전까지는 서로 볼 수 없어요.',
                  en: 'All four secretly pick front or back on one stick.',
                  zhHans: '四人各自秘密选择一根柶的正面或反面。',
                  zhHant: '四人各自秘密選擇一根柶的正面或反面。',
                ),
              ),
              _Rule(
                GameLocale.select(
                  ko: '동시 공개',
                  en: 'Reveal',
                  zhHans: '同时公开',
                  zhHant: '同時公開',
                ),
                GameLocale.select(
                  ko: '평평한 뒷면 개수로 도·개·걸·윷·모가 정해져요. 상대 차례에도 막을 수 있어요.',
                  en: 'Flat backs decide the throw. You can block the other team too.',
                  zhHans: '平面（反面）数量决定结果，也能在对方回合阻挡。',
                  zhHant: '平面（反面）數量決定結果，也能在對方回合阻擋。',
                ),
              ),
              _Rule(
                GameLocale.select(
                  ko: '말 2개 완주',
                  en: 'Bring 2 home',
                  zhHans: '2子到家',
                  zhHant: '2子到家',
                ),
                GameLocale.select(
                  ko: '팀 말 중 2개를 먼저 내보내는 팀이 이겨요.',
                  en: 'The first team to bring two pieces home wins.',
                  zhHans: '先让本队2枚棋子回家的一队获胜。',
                  zhHant: '先讓本隊2枚棋子回家的一隊獲勝。',
                ),
              ),
            ]
          : [
              _Rule(
                GameLocale.select(
                  ko: '흔들어 던지기',
                  en: 'Shake',
                  zhHans: '摇动投掷',
                  zhHant: '搖動投擲',
                ),
                GameLocale.select(
                  ko: '휴대폰을 흔들거나 버튼을 꾹 눌러 윷을 던져요. 6초가 넘으면 낙!',
                  en: 'Shake the phone or press and hold to throw. Past 6 seconds it is out!',
                  zhHans: '摇动手机或长按按钮来掷柶。超过6秒就算落！',
                  zhHant: '搖動手機或長按按鈕來擲柶。超過6秒就算落！',
                ),
              ),
              _Rule(
                GameLocale.select(
                  ko: '한 번 더',
                  en: 'Again',
                  zhHans: '再来一次',
                  zhHant: '再來一次',
                ),
                GameLocale.select(
                  ko: '윷·모가 나오거나 상대 말을 잡으면 한 번 더 던져요.',
                  en: 'Yut, Mo or a capture earns another throw.',
                  zhHans: '掷出柶、模或吃子可再掷一次。',
                  zhHant: '擲出柶、模或吃子可再擲一次。',
                ),
              ),
              _Rule(
                GameLocale.select(
                  ko: '말 2개 완주',
                  en: 'Bring 2 home',
                  zhHans: '2子到家',
                  zhHant: '2子到家',
                ),
                GameLocale.select(
                  ko: '내 말 2개를 먼저 내보내면 1등! 들어온 순서대로 등수가 정해져요.',
                  en: 'Bring both pieces home first to win. Others are ranked in order.',
                  zhHans: '先让2枚棋子都到家就是第一名，其余按到家顺序排名。',
                  zhHant: '先讓2枚棋子都到家就是第一名，其餘按到家順序排名。',
                ),
              ),
            ],
    );
  }
}

//=======================구성품 · ELEVEN==============================
/// 라이어스·룰렛과 같은 형식: 흰 블록 없이 게임 테이블 위에 숫자 타일 11장과
/// 공용 뽑기 카드 11장을 놓고, 판정표를 가운데 줄에, 규칙만 흰 블록에 둡니다.
class _ElevenParts extends StatelessWidget {
  const _ElevenParts();

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: eleven.ElevenNoirColors.table,
    child: _PartsLayout(
      plainParts: true,
      plainLabelColor: eleven.ElevenNoirColors.greyBeige,
      plainDividerColor: const Color(0x40F7F0E4),
      // 시안: 카드 예시 줄은 '이렇게 해요' 블록 아래에 둡니다.
      bottomStrip: const eleven.ElevenJudgeStrip(),
      parts: [
        _Part(
          label: GameLocale.select(
            ko: '숫자 타일',
            en: 'Number tiles',
            zhHans: '数字牌',
            zhHant: '數字牌',
          ),
          count: GameLocale.select(
            ko: '1인 11장',
            en: '11 each',
            zhHans: '每人 11 张',
            zhHant: '每人 11 張',
          ),
          flex: 7,
          child: const eleven.ElevenTileSetArt(),
        ),
        _Part(
          label: GameLocale.select(
            ko: '뽑기 카드',
            en: 'Draw cards',
            zhHans: '抽牌',
            zhHant: '抽牌',
          ),
          count: GameLocale.select(
            ko: '0–9·11 11장',
            en: '0–9·11 ×11',
            zhHans: '0–9·11 共 11 张',
            zhHant: '0–9·11 共 11 張',
          ),
          flex: 4,
          child: const eleven.ElevenDrawDeckArt(),
        ),
      ],
      rules: [
        _Rule(
          GameLocale.select(
            ko: '한 장씩 대결',
            en: 'One tile each',
            zhHans: '各出一张',
            zhHant: '各出一張',
          ),
          GameLocale.select(
            ko: '선공이 먼저, 후공이 이어 내요. 상대 타일은 색만 보여요.',
            en: 'Leader plays first, then the other. You see only their color.',
            zhHans: '先手先出，后手再出。只能看到对方牌的颜色。',
            zhHant: '先手先出，後手再出。只能看到對方牌的顏色。',
          ),
        ),
        _Rule(
          GameLocale.select(
            ko: '합으로 판정',
            en: 'Judge by the sum',
            zhHans: '按和判定',
            zhHant: '按和判定',
          ),
          GameLocale.select(
            ko: '합이 10 미만이면 큰 수, 10 이상이면 작은 수가 이겨요.',
            en: 'Sum under 10: higher wins. 10 or more: lower wins.',
            zhHans: '和小于 10 大数胜，大于等于 10 小数胜。',
            zhHant: '和小於 10 大數勝，大於等於 10 小數勝。',
          ),
        ),
        _Rule(
          GameLocale.select(
            ko: '11라운드',
            en: '11 rounds',
            zhHans: '11 回合',
            zhHant: '11 回合',
          ),
          GameLocale.select(
            ko: '이기면 1점. 점수가 높은 사람이 승리하고, 역전이 불가능하면 일찍 끝나요.',
            en: '1 point per win. Most points wins; ends early if no comeback is possible.',
            zhHans: '获胜得 1 分，分高者胜。无法追上时提前结束。',
            zhHant: '獲勝得 1 分，分高者勝。無法追上時提前結束。',
          ),
        ),
      ],
    ),
  );
}
