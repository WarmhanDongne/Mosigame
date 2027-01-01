// [quick_tutorial.dart] 파이널콜 '1분 요약' 튜토리얼(태블릿 + 휴대폰)이다.
//
// 캔버스 시안(FinalCallQuick.dc.html)의 좌표·크기·색·시각을 그대로 옮긴 화면입니다.
// 태블릿은 시안 기기 안쪽 796×536, 휴대폰은 가로 640×290을 설계 크기로 씁니다.
// 등장인물은 시안과 같은 4명(택배·냄비·후드·수박)으로 고정합니다.
//
// 단계와 길이(시안 DUR, 밀리초)
//  0 시작 2600 · 1 팀 4600 · 2 카드 4600 · 3 조합 7200 · 4 내 차례 6400
//  5 바꾸기 7600 · 6 CALL 4600 · 7 한 번씩 더 5600 · 8 공개 7800
//  9 포카드 6200 · 10 포카드 CALL 5800 · 11 먼저 CALL 6600 · 12 팀 탈락 5000
//  13 승리 2800 · 14 당부 5400 · 15 끝

// ========================[ import ]==========================
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:game_kit/localization/game_locale.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:game_kit/tutorial/game_tutorial.dart';
import 'package:game_final_call/game_sounds.dart';
import 'package:game_final_call/game_theme.dart';
import 'package:game_final_call/shared/models/game_models.dart';
import 'package:game_final_call/shared/widgets/card_view.dart';
import 'package:game_final_call/shared/widgets/party_pop.dart';
import 'package:game_kit/mosi_ui/mosi_text.dart';

// ============================================================

String _t(String ko, String en, String zhHans, String zhHant) =>
    GameLocale.select(ko: ko, en: en, zhHans: zhHans, zhHant: zhHant);

Duration _ms(num ms) => Duration(milliseconds: ms.round());

const _ink = FinalCallColors.ink;
const _violet = FinalCallColors.violet;
const _lilac = FinalCallColors.lilac;
const _red = FinalCallColors.red;
const _blue = FinalCallColors.blue;
const _green = FinalCallColors.green;
const _gold = FinalCallColors.yellow;
const _muted = Color(0xFF6B6390);
const _sub = Color(0xFF55527A);
const _dead = Color(0xFF4A4170);
const _white = Color(0xFFFFFFFF);

/// 시안과 같은 등장인물입니다(이름, 캐릭터 아이디, 팀).
const _cast = [
  ('택배', 'kindbear', 0),
  ('냄비', 'bee', 1),
  ('후드', 'hedgehog', 0),
  ('수박', 'whale', 1),
];

/// 시안 좌석입니다(796×536 비율 위치와 회전 각도).
const _seatAt = [
  (.50, .89, 0.0),
  (.13, .50, 90.0),
  (.50, .11, 180.0),
  (.87, .50, -90.0),
];

Color _teamColor(int team) => team == 0 ? _red : _blue;

double _rad(double deg) => deg * math.pi / 180;

/// [start]부터 [dur]초 동안 0 → 1로 흐르는 값입니다.
double _at(double t, double start, double dur) =>
    ((t - start) / dur).clamp(0.0, 1.0);

/// 시안 qPop입니다(0.6배에서 튀어나옵니다).
(double, double) _pop(double t, double start, [double dur = .45]) {
  final k = const Cubic(.3, 1.4, .5, 1).transform(_at(t, start, dur));
  return (k.clamp(0.0, 1.0), .6 + .4 * k);
}

/// 시안 qRise입니다(아래에서 14px 올라옵니다).
(double, double) _rise(
  double t,
  double start, [
  double dur = .4,
  double from = 14,
]) {
  final k = Curves.easeOut.transform(_at(t, start, dur));
  return (k, from * (1 - k));
}

/// 시안 capOut입니다([start]부터 흐려집니다).
double _out(double t, double? start, [double dur = .3]) =>
    start == null ? 1 : 1 - _at(t, start, dur);

/// 시안 카드입니다(시안은 1 : 1.381, 실제 게임 카드는 1 : 1.466이라 실제 쪽을 씁니다).
Widget _card(String color, int value, double width) => FinalCallCardFace(
  card: FinalCallCard(id: '$color$value', color: color, value: value),
  width: width,
);

Widget _back(double width) => FinalCallCardBack(width: width);

double _cardH(double width) => width * finalCallCardHeightRatio;

/// 시안 알약입니다.
Widget _chip(
  String text, {
  required Color background,
  Color color = _white,
  double size = 18,
  MosiColorTheme mosiTheme = MosiColorTheme.base,
}) => Container(
  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 3),
  decoration: BoxDecoration(
    color: background,
    borderRadius: BorderRadius.circular(99),
    border: Border.all(color: _ink, width: 3),
    boxShadow: const [BoxShadow(color: _ink, offset: Offset(0, 3))],
  ),
  child: MosiText(
    text,
    style: finalCallPopText(size, color: color, mosiTheme: mosiTheme),
  ),
);

/// 시안 Jua 제목입니다(글자에 먹색 테두리).
TextStyle _jua(
  double size,
  Color color, {
  double stroke = 2,
  MosiColorTheme mosiTheme = MosiColorTheme.base,
}) => finalCallPopText(
  size,
  color: color,
  height: 1.1,
  shadows: finalCallPopRing(stroke, mosiTheme),
  mosiTheme: mosiTheme,
);

/// 시간이 흐르는 장면입니다. [builder]에 흐른 초를 건네줍니다.
class _Scene extends StatefulWidget {
  const _Scene({required this.builder});

  final Widget Function(double t) builder;

  @override
  State<_Scene> createState() => _SceneState();
}

class _SceneState extends State<_Scene> with SingleTickerProviderStateMixin {
  /// 장면이 시작한 뒤 흐른 시간을 재는 시계입니다.
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 60),
  )..forward();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    builder: (context, _) => widget.builder(_c.value * 60),
  );
}

/// [opacity]와 [offset]·[scale]을 한 번에 입히는 짧은 도우미입니다.
Widget _fx({
  required Widget child,
  double opacity = 1,
  double scale = 1,
  Offset offset = Offset.zero,
  double angle = 0,
}) {
  var out = child;
  if (angle != 0) out = Transform.rotate(angle: angle, child: out);
  if (scale != 1) out = Transform.scale(scale: scale, child: out);
  if (offset != Offset.zero) {
    out = Transform.translate(offset: offset, child: out);
  }
  if (opacity != 1) out = Opacity(opacity: opacity.clamp(0.0, 1.0), child: out);
  return out;
}

//======================================================================
// 튜토리얼
//======================================================================
class FinalCallTutorial extends GameTutorial {
  const FinalCallTutorial();

  /// 시안 DUR입니다(밀리초).
  static const _durations = [
    2600, 4600, 4600, 7200, 6400, 7600, 4600, 5600, //
    7800, 6200, 5800, 6600, 5000, 2800, 5400,
  ];

  @override
  String get gameId => 'final_call';

  @override
  String get backgroundMusicAsset => FinalCallSounds.background;

  @override
  String get title => _t('파이널콜', 'Final Call', '最终宣告', '最終宣告');

  @override
  int get stepCount => _durations.length + 1;

  @override
  bool isInfo(int step, int phase) => true;

  @override
  bool get autoPlay => true;

  @override
  Duration autoDuration(int step) =>
      _ms(_durations[step.clamp(0, _durations.length - 1)]);

  /// 시안 기기 안쪽 크기입니다.
  @override
  Size get tabletDesignSize => const Size(796, 536);

  /// 휴대폰은 가로입니다. 실제 게임 휴대폰 화면도 가로예요.
  @override
  Size get phoneDesignSize => const Size(640, 290);

  @override
  bool get phoneLandscape => true;

  @override
  Widget buildTabletBackground(BuildContext context) => const _Dots();

  @override
  Widget buildPhoneBackground(BuildContext context) => const _Dots();

  @override
  Widget buildTablet(BuildContext context, TutorialTabletView view) =>
      _FcTablet(step: view.step);

  @override
  Widget buildPhone(BuildContext context, TutorialPhoneView view) =>
      _FcPhone(view: view);

  @override
  TutorialEndStyle get autoEndStyle => TutorialEndStyle(
    ink: _ink,
    cream: _lilac,
    accent: _gold,
    goBg: const Color(0xFFA4D65E),
    shade: const Color(0xD1080418),
    numStyle: finalCallPopText(26, color: _ink, mosiTheme: MosiColorTheme.base),
    labelStyle: finalCallPopText(
      20,
      color: _ink,
      mosiTheme: MosiColorTheme.base,
    ),
    goStyle: finalCallPopText(
      38,
      color: _ink,
      height: 1.2,
      mosiTheme: MosiColorTheme.base,
    ),
  );

  @override
  Widget buildAutoEndSlogan(BuildContext context) => MosiText.rich(
    TextSpan(
      children: [
        TextSpan(
          text: _t('팀과 함께\n', 'With your team,\n', '和队友一起\n', '和隊友一起\n'),
          style: const TextStyle(color: _red),
        ),
        TextSpan(
          text: _t(
            '마지막까지 하트를 지키세요!',
            'protect your hearts to the end!',
            '守护爱心到最后！',
            '守護愛心到最後！',
          ),
        ),
      ],
    ),
    textAlign: TextAlign.center,
    style: finalCallPopText(
      50,
      color: _lilac,
      height: 1.25,
      shadows: const [Shadow(color: _ink, offset: Offset(0, 4))],
      mosiTheme: MosiColorTheme.of(context),
    ),
  );

  @override
  Widget buildPhoneEnd(BuildContext context, TutorialPhoneView view) => _Dots(
    child: Center(
      child: _LookAtTablet(
        title: _t('태블릿을 봐 주세요!', 'Look at the tablet!', '请看平板！', '請看平板！'),
        body: _t('곧 게임이 시작돼요', 'The game starts soon', '游戏即将开始', '遊戲即將開始'),
      ),
    ),
  );
}

/// 시안 배경입니다(남보라 바탕에 흰 점).
class _Dots extends StatelessWidget {
  const _Dots({this.child});

  final Widget? child;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _DotsPainter(mosiTheme: MosiColorTheme.of(context)),
    child: child ?? const SizedBox.expand(),
  );
}

class _DotsPainter extends CustomPainter {
  final MosiColorTheme mosiTheme;

  const _DotsPainter({this.mosiTheme = MosiColorTheme.base});

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..color = mosiTheme.pick(
          MosiColorRole.darkSurface,
          FinalCallColors.night,
        ),
    );
    final dot = Paint()
      ..color = mosiTheme.resolve(_white.withValues(alpha: .08));
    // 점을 가장자리(0)에서 시작하면 반쪽 점이 화면 끝에 줄지어 연한 테두리처럼
    // 보이므로, 반 칸(14) 안쪽에서 시작합니다.
    for (var y = 14.0; y < size.height; y += 28) {
      for (var x = 14.0; x < size.width; x += 28) {
        canvas.drawCircle(Offset(x, y), 2.25, dot);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DotsPainter oldDelegate) =>
      oldDelegate.mosiTheme != mosiTheme || (false);
}

/// 시안 '태블릿을 봐 주세요'입니다(태블릿 그림 + 제목 + 설명).
class _LookAtTablet extends StatelessWidget {
  const _LookAtTablet({required this.title, this.body});

  final String title;
  final String? body;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 30),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        TutorialPulse(
          radius: 15,
          child: CustomPaint(
            size: const Size(164, 116),
            painter: const TutorialTabletPainter(),
          ),
        ),
        const SizedBox(width: 30),
        SizedBox(
          width: 330,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              MosiText(
                title,
                style: finalCallPopText(
                  36,
                  color: _lilac,
                  height: 1.2,
                  shadows: const [Shadow(color: _ink, offset: Offset(0, 3))],
                  mosiTheme: MosiColorTheme.of(context),
                ),
              ),
              const SizedBox(height: 10),
              if (body != null)
                MosiBalancedText(
                  body!,
                  maxLines: 2,
                  style: finalCallPopText(
                    21,
                    color: _lilac.withValues(alpha: .9),
                    height: 1.45,
                    mosiTheme: MosiColorTheme.of(context),
                  ),
                ),
            ],
          ),
        ),
      ],
    ),
  );
}

//======================================================================
// 태블릿
//======================================================================
class _FcTablet extends StatelessWidget {
  const _FcTablet({required this.step});

  final int step;

  static const _w = 796.0;
  static const _h = 536.0;
  static const _center = Offset(_w / 2, _h / 2);

  Offset _seatCenter(int i) => Offset(_seatAt[i].$1 * _w, _seatAt[i].$2 * _h);

  /// 자리에 남은 하트 수입니다(시안 heartsOf).
  int _lives(int i) {
    if (step == 10) return i.isOdd ? 2 : 3;
    if (step >= 12) return i == 3 ? 0 : (i == 1 ? 1 : 3);
    return 3;
  }

  /// 이번 장면에서 깨지는 하트입니다(시안 breaking).
  double? _breakAt(int i, int k) {
    if (step == 10 && i.isOdd && k == 2) return 2.3;
    if (step == 12 && ((i == 3 && k <= 1) || (i == 1 && k == 1))) {
      return .4 + k * .3;
    }
    return null;
  }

  // 장면은 시안 크기(796×536) 좌표로 그립니다. 화면 비율에 맞춰 늘어난 그림
  // 영역의 왼쪽 위에 붙으면 한쪽으로 쏠리므로, 시안 크기 판을 가운데에 둡니다.
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => _Scene(
      builder: (t) => Stack(
        children: [
          Center(
            child: SizedBox(
              width: _w,
              height: _h,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  // 둥근 테이블
                  Positioned(
                    left: _center.dx - 180,
                    top: _center.dy - 180,
                    width: 360,
                    height: 360,
                    child: const DecoratedBox(
                      decoration: BoxDecoration(
                        color: _lilac,
                        shape: BoxShape.circle,
                        border: Border.fromBorderSide(
                          BorderSide(color: _ink, width: 5),
                        ),
                        boxShadow: [
                          BoxShadow(color: _ink, offset: Offset(0, 10)),
                        ],
                      ),
                    ),
                  ),
                  for (var i = 0; i < 4; i++) _seat(i, t),
                  ..._scene(t, mosiTheme: MosiColorTheme.of(context)),
                ],
              ),
            ),
          ),
          // 조명은 고정 796×536 무대가 아닌 전체 표시 영역을 덮습니다.
          // 넓은 태블릿 양끝에 어둡지 않은 띠가 남지 않도록 구멍만 평행 이동합니다.
          if (step == 10)
            Positioned.fill(
              child: IgnorePointer(
                child: Opacity(
                  opacity: _at(t, 1.8, .4),
                  child: CustomPaint(
                    key: const ValueKey('final-call-tutorial-full-stage-shade'),
                    painter: _SpotlightPainter(
                      holes: [
                        for (final i in [1, 3])
                          _seatCenter(i) +
                              Offset(
                                (constraints.maxWidth - _w) / 2,
                                (constraints.maxHeight - _h) / 2,
                              ),
                      ],
                      radius: 74,
                      feather: 96,
                      mosiTheme: MosiColorTheme.of(context),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    ),
  );

  //=======================자리==============================
  Widget _seat(int i, double t) {
    final (_, characterId, team) = _cast[i];
    final ring = step >= 1 ? _teamColor(team) : _ink;
    final out = step >= 12 && team == 1;
    final crown = step == 13 && team == 0;
    final cross = step == 12 && out;
    final center = _seatCenter(i);
    return Positioned(
      left: center.dx - 70,
      top: center.dy - 70,
      width: 140,
      height: 140,
      child: Opacity(
        opacity: step >= 13 && out ? .3 : 1,
        child: Transform.rotate(
          angle: _rad(_seatAt[i].$3),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.center,
                children: [
                  DecoratedBox(
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      boxShadow: [BoxShadow(color: _ink, spreadRadius: 3)],
                    ),
                    child: FinalCallPopAvatar(
                      key: ValueKey('final-call-tutorial-profile-$i'),
                      characterId: characterId,
                      color: ring,
                      size: 76,
                      borderWidth: 5,
                    ),
                  ),
                  if (crown)
                    Positioned(
                      top: -44,
                      child: () {
                        final (o, dy) = _rise(t, .3, .6, 30);
                        return _fx(
                          opacity: o,
                          offset: Offset(0, dy),
                          angle: _rad(-12 * (1 - o)),
                          child: const _Crown(width: 46),
                        );
                      }(),
                    ),
                  if (cross)
                    () {
                      final (o, s) = _pop(t, 1.6, .4);
                      return _fx(
                        opacity: o,
                        scale: s,
                        child: const _Cross(size: 76),
                      );
                    }(),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var k = 0; k < 3; k++)
                    Padding(
                      padding: EdgeInsets.only(left: k == 0 ? 0 : 3),
                      child: _heart(i, k, ring, t),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _heart(int i, int k, Color ring, double t) {
    final breakAt = _breakAt(i, k);
    final alive = k < _lives(i);
    if (breakAt == null) {
      return FinalCallPopHeart(color: alive ? ring : _dead, size: 20);
    }
    // 시안 heartBreak: 커졌다가 작아지며 흐려집니다.
    final kk = _at(t, breakAt, .8);
    final scale = kk < .4 ? 1 + .4 * (kk / .4) : 1.4 - .4 * ((kk - .4) / .6);
    return _fx(
      opacity: 1 - .75 * kk,
      scale: scale,
      child: FinalCallPopHeart(color: Color.lerp(ring, _dead, kk)!, size: 20),
    );
  }

  /// 가운데 알약 문구입니다(시안 mid).
  Widget _mid(
    String text,
    Color background,
    double t,
    double on, [
    double? off,
    MosiColorTheme mosiTheme = MosiColorTheme.base,
  ]) {
    final (o, s) = _pop(t, on, .4);
    return _centered(
      child: _fx(
        opacity: o * _out(t, off, .3),
        scale: s,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 6),
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(99),
            border: Border.all(color: _ink, width: 4),
            boxShadow: const [BoxShadow(color: _ink, offset: Offset(0, 5))],
          ),
          child: MosiText(
            text,
            style: finalCallPopText(24, color: _white, mosiTheme: mosiTheme),
          ),
        ),
      ),
    );
  }

  /// 화면 가운데에 둡니다.
  Widget _centered({
    required Widget child,
    Offset offset = Offset.zero,
    double top = .5,
  }) => Positioned(
    left: 0,
    right: 0,
    top: _h * top + offset.dy - 200,
    height: 400,
    child: Center(
      child: Transform.translate(offset: Offset(offset.dx, 0), child: child),
    ),
  );

  /// 가운데를 (0, 0)으로 두고 좌표로 놓습니다.
  Widget _atCenter(double dx, double dy, Widget child) =>
      Positioned(left: _center.dx + dx, top: _center.dy + dy, child: child);

  //======================================================================
  // 태블릿 장면
  //======================================================================
  List<Widget> _scene(
    double t, {
    MosiColorTheme mosiTheme = MosiColorTheme.base,
  }) => switch (step) {
    0 => _intro(t, mosiTheme: mosiTheme),
    1 => _teams(t, mosiTheme: mosiTheme),
    2 => _deal(t),
    3 => _combo(t, mosiTheme: mosiTheme),
    4 => _turn(t, mosiTheme: mosiTheme),
    5 => _swapOne(t, mosiTheme: mosiTheme),
    6 => _call(t, mosiTheme: mosiTheme),
    7 => _othersSwap(t, mosiTheme: mosiTheme),
    8 => _reveal(t, mosiTheme: mosiTheme),
    9 => _fourCard(t, mosiTheme: mosiTheme),
    10 => _fourCall(t, mosiTheme: mosiTheme),
    11 => _ignored(t, mosiTheme: mosiTheme),
    12 => _teamOut(t, mosiTheme: mosiTheme),
    13 => _win(t, mosiTheme: mosiTheme),
    _ => _remember(t, mosiTheme: mosiTheme),
  };

  //=======================0 · 시작==============================
  List<Widget> _intro(
    double t, {
    MosiColorTheme mosiTheme = MosiColorTheme.base,
  }) {
    final (o, s) = _pop(t, 0, .45);
    const colors = ['red', 'blue', 'green', 'yellow'];
    const tilt = [-10.0, -3.0, 4.0, 11.0];
    return [
      _centered(
        child: _fx(
          opacity: o,
          scale: s,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var k = 0; k < 4; k++)
                    Padding(
                      padding: EdgeInsets.only(left: k == 0 ? 0 : 8),
                      child: Transform.translate(
                        // 시안 bob: 1.6초마다 위아래로 8px 움직입니다.
                        offset: Offset(
                          0,
                          -8 *
                              (.5 -
                                  .5 *
                                      math.cos(
                                        (t - k * .2) / 1.6 * 2 * math.pi,
                                      )),
                        ),
                        child: Transform.rotate(
                          angle: _rad(tilt[k]),
                          child: _card(colors[k], 7, 58),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              MosiText(
                'FINAL CALL',
                style: _jua(
                  50,
                  _red,
                  mosiTheme: mosiTheme,
                ).copyWith(letterSpacing: 2),
              ),
            ],
          ),
        ),
      ),
    ];
  }

  //=======================1 · 팀==============================
  List<Widget> _teams(
    double t, {
    MosiColorTheme mosiTheme = MosiColorTheme.base,
  }) => [
    _mid(
      _t(
        '빨강 팀 · 택배 + 후드',
        'Red team · 택배 + 후드',
        '红队 · 택배 + 후드',
        '紅隊 · 택배 + 후드',
      ),
      _red,
      t,
      .4,
      2.2,
      mosiTheme,
    ),
    _mid(
      _t(
        '파랑 팀 · 냄비 + 수박',
        'Blue team · 냄비 + 수박',
        '蓝队 · 냄비 + 수박',
        '藍隊 · 냄비 + 수박',
      ),
      _blue,
      t,
      2.5,
      null,
      mosiTheme,
    ),
  ];

  //=======================2 · 카드 분배==============================
  List<Widget> _deal(double t) {
    const dirs = [
      Offset(0, 150),
      Offset(-250, 0),
      Offset(0, -150),
      Offset(250, 0),
    ];
    const turns = [0.0, 90.0, 180.0, -90.0];
    // 가운데 큰 덱 없이, 나눠 주는 작은 카드 더미만 보여 줍니다.
    return [
      for (var i = 0; i < 16; i++)
        () {
          final k = Curves.easeOutCubic.transform(_at(t, .3 + i * .09, .45));
          final dir = dirs[i % 4];
          return _atCenter(
            -20,
            -28,
            _fx(
              offset: dir * k,
              angle: _rad(turns[i % 4] * k),
              child: _back(40),
            ),
          );
        }(),
    ];
  }

  //=======================3 · 점수 계산==============================
  List<Widget> _combo(
    double t, {
    MosiColorTheme mosiTheme = MosiColorTheme.base,
  }) {
    const hand = [('red', 7), ('red', 3), ('blue', 7), ('yellow', 2)];
    return [
      _centered(
        offset: const Offset(0, -21),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var k = 0; k < hand.length; k++)
                  Padding(
                    padding: EdgeInsets.only(left: k == 0 ? 0 : 16),
                    child: () {
                      final (o, dy) = _rise(t, .2 + k * .12);
                      final red = hand[k].$1 == 'red'
                          ? _at(t, 1.0 + k * .15, .4) * _out(t, 2.9)
                          : 0.0;
                      final gold = hand[k].$2 == 7
                          ? _at(t, 3.1 + k * .1, .4)
                          : 0.0;
                      return _fx(
                        opacity: o,
                        offset: Offset(0, dy),
                        child: Stack(
                          clipBehavior: Clip.none,
                          alignment: Alignment.center,
                          children: [
                            _card(hand[k].$1, hand[k].$2, 90),
                            if (red > 0) _ring(_red, red, 90),
                            if (gold > 0) _ring(_gold, gold, 90),
                          ],
                        ),
                      );
                    }(),
                  ),
              ],
            ),
            const SizedBox(height: 18),
            // 마지막 흰 상자(34pt 글자 49 + 위아래 여백 4 + 테두리 8)가
            // 잘리지 않는 높이입니다.
            SizedBox(
              width: 460,
              height: 64,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  _popChip(
                    t,
                    1.5,
                    2.9,
                    _chip(
                      _t(
                        '같은 색 7 + 3 = 10',
                        'Same color 7 + 3 = 10',
                        '同色 7 + 3 = 10',
                        '同色 7 + 3 = 10',
                      ),
                      background: _red,
                      size: 22,
                      mosiTheme: mosiTheme,
                    ),
                  ),
                  _popChip(
                    t,
                    3.4,
                    4.9,
                    _chip(
                      _t(
                        '같은 숫자 7 + 7 = 14',
                        'Same number 7 + 7 = 14',
                        '同数字 7 + 7 = 14',
                        '同數字 7 + 7 = 14',
                      ),
                      background: _gold,
                      color: _ink,
                      size: 22,
                      mosiTheme: mosiTheme,
                    ),
                  ),
                  _popChip(
                    t,
                    5.1,
                    null,
                    _whiteBox(
                      MosiText.rich(
                        TextSpan(
                          children: [
                            const TextSpan(text: '10 vs 14 → '),
                            TextSpan(
                              text: _t('14점', '14 pts', '14分', '14分'),
                              style: const TextStyle(color: _red),
                            ),
                          ],
                        ),
                        style: finalCallPopText(
                          34,
                          color: _ink,
                          mosiTheme: mosiTheme,
                        ),
                      ),
                      padding: 22,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ];
  }

  Widget _ring(Color color, double opacity, double width) => Positioned.fill(
    left: -9,
    right: -9,
    top: -9,
    bottom: -9,
    child: Opacity(
      opacity: opacity.clamp(0.0, 1.0),
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border.all(color: color, width: 5),
          borderRadius: BorderRadius.circular(16),
        ),
      ),
    ),
  );

  Widget _popChip(double t, double on, double? off, Widget child) {
    final (o, s) = _pop(t, on, .45);
    return _fx(opacity: o * _out(t, off, .3), scale: s, child: child);
  }

  Widget _whiteBox(Widget child, {double padding = 16}) => Container(
    padding: EdgeInsets.symmetric(horizontal: padding, vertical: 2),
    decoration: BoxDecoration(
      color: _white,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: _ink, width: 4),
      boxShadow: const [BoxShadow(color: _ink, offset: Offset(0, 5))],
    ),
    child: child,
  );

  //=======================4 · 내 차례==============================
  List<Widget> _turn(
    double t, {
    MosiColorTheme mosiTheme = MosiColorTheme.base,
  }) {
    Widget pile(
      Widget card,
      String label,
      double appear,
      double ringAt, {
      MosiColorTheme mosiTheme = MosiColorTheme.base,
    }) {
      final (o, s) = _pop(t, appear, .45);
      final ring = _at(t, ringAt, .4) * _out(t, 3.0);
      return _fx(
        opacity: o,
        scale: s,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.topCenter,
          children: [
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                card,
                // 점선 테두리(카드 아래 8)가 이름을 가로지르지 않도록 띄웁니다.
                const SizedBox(height: 14),
                MosiText(
                  label,
                  style: finalCallPopText(
                    15,
                    color: _sub,
                    mosiTheme: mosiTheme,
                  ),
                ),
              ],
            ),
            Positioned(
              left: -10,
              right: -10,
              top: -10,
              height: _cardH(88) + 18,
              child: Opacity(
                opacity: ring.clamp(0.0, 1.0),
                child: const _Dashed(radius: 18, width: 4),
              ),
            ),
          ],
        ),
      );
    }

    final (callO, callS) = _pop(t, 3.3, .5);
    return [
      _atCenter(
        -104,
        -96,
        pile(
          _back(88),
          _t('덱', 'Deck', '牌堆', '牌堆'),
          .3,
          1.0,
          mosiTheme: mosiTheme,
        ),
      ),
      _atCenter(
        16,
        -96,
        pile(
          _card('green', 7, 88),
          _t('공개 카드', 'Open card', '明牌', '明牌'),
          .45,
          1.2,
          mosiTheme: mosiTheme,
        ),
      ),
      _atCenter(
        -60,
        86,
        _fx(
          opacity: callO,
          scale: callS,
          child: MosiText('CALL!', style: _jua(44, _red, mosiTheme: mosiTheme)),
        ),
      ),
    ];
  }

  //=======================5 · 카드 바꾸기==============================
  List<Widget> _swapOne(
    double t, {
    MosiColorTheme mosiTheme = MosiColorTheme.base,
  }) {
    // 움직이는 카드는 항상 다른 카드 위로 지나갑니다.
    // 1) 공개 카드가 바꿀 카드(2) 바로 위 빈 곳까지 옵니다(겹치지 않음).
    // 2) 버리는 카드(2)가 그 위로 지나 공개 자리로 갑니다.
    // 3) 공개 카드가 빈 손패 자리로 내려앉습니다.
    const hover = Offset(86, 24);
    const slot = Offset(72, 160);
    final take = Curves.easeOutCubic.transform(_at(t, 1.0, 1.0));
    final drop = Curves.easeInOutCubic.transform(_at(t, 3.6, .5));
    final takeOffset = take < .35
        ? Offset(0, -18 * (take / .35))
        : Offset.lerp(
            Offset.lerp(const Offset(0, -18), hover, (take - .35) / .65)!,
            slot,
            drop,
          )!;
    // 시안 fcGive: 버린 카드가 공개 자리로 갑니다.
    final give = Curves.easeOutCubic.transform(_at(t, 2.6, 1.0));
    final giveOffset = give < .4
        ? Offset(0, -20 * (give / .4))
        : Offset.lerp(
            const Offset(0, -20),
            const Offset(-72, -160),
            (give - .4) / .6,
          )!;
    const hand = [('red', 7), ('red', 3), ('blue', 7), ('yellow', 2)];
    final (boxO, boxS) = _pop(t, 4.2, .45);
    return [
      _atCenter(
        -100,
        -150,
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _back(80),
            const SizedBox(height: 4),
            MosiText(
              _t('덱', 'Deck', '牌堆', '牌堆'),
              style: finalCallPopText(14, color: _sub, mosiTheme: mosiTheme),
            ),
          ],
        ),
      ),
      _atCenter(
        20,
        -150,
        SizedBox(
          width: 80,
          height: _cardH(80),
          child: const _Dashed(radius: 12, width: 3, dashed: true),
        ),
      ),
      _atCenter(
        22,
        -34,
        SizedBox(
          width: 80,
          child: MosiText(
            _t('공개 카드', 'Open card', '明牌', '明牌'),
            textAlign: TextAlign.center,
            style: finalCallPopText(14, color: _sub, mosiTheme: mosiTheme),
          ),
        ),
      ),
      // 그리는 순서: 그대로 있는 손패 → 가져오는 공개 카드 → 버리는 카드.
      for (final k in const [0, 1, 2]) _handCard(t, hand, k, giveOffset, give),
      _atCenter(
        20,
        -150,
        _fx(
          offset: takeOffset,
          angle: _rad(
            take < .35 ? -6 * (take / .35) : -6 * (1 - (take - .35) / .65),
          ),
          child: _card('green', 7, 80),
        ),
      ),
      _handCard(t, hand, 3, giveOffset, give),
      _atCenter(
        118,
        -104,
        _fx(
          opacity: boxO,
          scale: boxS,
          child: _whiteBox(
            MosiText.rich(
              TextSpan(
                children: [
                  const TextSpan(text: '14 → '),
                  TextSpan(
                    text: _t('21점', '21 pts', '21分', '21分'),
                    style: const TextStyle(color: _green),
                  ),
                ],
              ),
              style: finalCallPopText(28, color: _ink, mosiTheme: mosiTheme),
            ),
            padding: 14,
          ),
        ),
      ),
    ];
  }

  /// 5단계 손패 한 장입니다. 마지막 장(2)은 공개 자리로 버려집니다.
  Widget _handCard(
    double t,
    List<(String, int)> hand,
    int k,
    Offset giveOffset,
    double give,
  ) {
    final (o, dy) = _rise(t, .2 + k * .1);
    final give4 = k == 3;
    return _atCenter(
      -190 + k * 94,
      10,
      _fx(
        opacity: o,
        offset: give4 ? giveOffset + Offset(0, dy) : Offset(0, dy),
        angle: give4 && give > .4 ? _rad(6 * (1 - (give - .4) / .6)) : 0,
        child: _card(hand[k].$1, hand[k].$2, 80),
      ),
    );
  }

  //=======================6 · CALL==============================
  List<Widget> _call(
    double t, {
    MosiColorTheme mosiTheme = MosiColorTheme.base,
  }) {
    final (o, s) = _pop(t, 2.0, .5);
    return [
      _centered(
        top: .66,
        child: _fx(
          opacity: o,
          scale: s,
          child: MosiText(
            'CALL!',
            style: _jua(64, _red, stroke: 2.5, mosiTheme: mosiTheme),
          ),
        ),
      ),
    ];
  }

  //=======================7 · 나머지가 한 번씩 더==============================
  List<Widget> _othersSwap(
    double t, {
    MosiColorTheme mosiTheme = MosiColorTheme.base,
  }) {
    // (시작 시각, 덱 → 자리 이동, 자리 쪽 회전, 버리는 카드, 자리 → 공개 자리 이동)
    const swaps = [
      (.5, Offset(-176, 0), 90.0, ('red', 1), Offset(-264, 0)),
      (1.7, Offset(44, -157), 180.0, ('yellow', 4), Offset(-44, -157)),
      (2.9, Offset(264, 0), -90.0, ('blue', 2), Offset(176, 0)),
    ];
    Widget incomingBack((double, Offset, double, (String, int), Offset) swap) {
      final (start, to, turn, (color, value), _) = swap;
      final k = Curves.easeOutCubic.transform(_at(t, start, .6));
      return _atCenter(
        -76,
        -44,
        KeyedSubtree(
          key: ValueKey('final-call-tutorial-swap-back-$color-$value'),
          child: _fx(
            opacity: _out(t, start + .9, .2),
            offset: to * k,
            angle: _rad(turn * k),
            child: _back(64),
          ),
        ),
      );
    }

    Widget outgoingFront((double, Offset, double, (String, int), Offset) swap) {
      final (start, _, turn, (color, value), back) = swap;
      final k = Curves.easeOutCubic.transform(_at(t, start + .7, .6));
      return _atCenter(
        12,
        -44,
        KeyedSubtree(
          key: ValueKey('final-call-tutorial-swap-front-$color-$value'),
          child: _fx(
            opacity: t < start + .7 ? 0 : 1,
            offset: Offset.lerp(back, Offset.zero, k)!,
            angle: _rad(turn * (1 - k)),
            child: _card(color, value, 64),
          ),
        ),
      );
    }

    final movingCards = <Widget>[];
    final redOneInFlight = t >= 1.2 && t < 1.8;
    if (redOneInFlight) {
      // 빨간 1이 중앙으로 돌아오는 짧은 겹침 구간에는 다음 뒷면보다 위에 둡니다.
      movingCards.addAll(swaps.map(incomingBack));
      movingCards.addAll(swaps.skip(1).map(outgoingFront));
      movingCards.add(outgoingFront(swaps.first));
    } else {
      // 각 교체가 끝난 뒤에는 다음 뒷면을 직전 앞면보다 위에 쌓습니다.
      // 따라서 마지막 뒷면 카드가 노란 4 아래로 지나가지 않습니다.
      for (final swap in swaps) {
        movingCards
          ..add(incomingBack(swap))
          ..add(outgoingFront(swap));
      }
    }
    final (revealO, revealS) = _pop(t, 4.2, .45);
    return [
      _centered(
        top: .70,
        child: _chip(
          _t('CALL · 교체 없음', 'CALL · no swap', 'CALL · 不换牌', 'CALL · 不換牌'),
          background: _red,
          mosiTheme: mosiTheme,
        ),
      ),
      _atCenter(
        -76,
        -44,
        KeyedSubtree(
          key: const ValueKey('final-call-tutorial-swap-deck'),
          child: _back(64),
        ),
      ),
      _atCenter(12, -44, _card('yellow', 2, 64)),
      ...movingCards,
      _centered(
        top: .30,
        child: _fx(
          opacity: revealO,
          scale: revealS,
          child: _chip(
            _t('모두 공개!', 'Reveal!', '全部公开！', '全部公開！'),
            background: _violet,
            size: 24,
            mosiTheme: mosiTheme,
          ),
        ),
      ),
    ];
  }

  //=======================8 · 카드 공개==============================
  List<Widget> _reveal(
    double t, {
    MosiColorTheme mosiTheme = MosiColorTheme.base,
  }) {
    const rows = [
      (.50, .65, 0.0, [('red', 7), ('blue', 7), ('green', 7)], 21, .8),
      (.31, .50, 90.0, [('blue', 9), ('blue', 6)], 15, 2.0),
      (.50, .35, 180.0, [('green', 4), ('green', 5), ('green', 8)], 17, 3.0),
      (.69, .50, -90.0, [('yellow', 10), ('yellow', 3)], 13, 4.2),
    ];
    final out = <Widget>[];
    for (var si = 0; si < rows.length; si++) {
      final (x, y, turn, cards, score, start) = rows[si];
      final scoreAt = start + cards.length * .3 + .1;
      final low = score == 13;
      final (scoreO, scoreS) = _pop(t, scoreAt, .35);
      // 가장 낮은 점수는 5.4초에 한 번 크게 튑니다(시안 fcLow).
      final beat = low && t >= 5.4 && t < 6.6
          ? 1 + .25 * math.sin(((t - 5.4) % .6) / .6 * math.pi)
          : 1.0;
      final (lossO, lossS) = _pop(t, 5.6, .4);
      out.add(
        Positioned(
          left: _FcTablet._w * x - 150,
          top: _FcTablet._h * y - 90,
          width: 300,
          height: 180,
          child: Transform.rotate(
            angle: _rad(turn),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (si == 0)
                      _fx(
                        opacity: scoreO,
                        scale: scoreS,
                        child: Container(
                          margin: const EdgeInsets.only(right: 8),
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          decoration: BoxDecoration(
                            color: _red,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: _ink, width: 2),
                          ),
                          child: MosiText(
                            'CALL',
                            style: finalCallPopText(
                              12,
                              color: _white,
                              mosiTheme: mosiTheme,
                            ),
                          ),
                        ),
                      ),
                    _fx(
                      opacity: scoreO,
                      scale: scoreS * beat,
                      child: _whiteBox(
                        MosiText(
                          '$score',
                          style: finalCallPopText(
                            30,
                            color: score <= 13 ? _red : _violet,
                            height: 1.25,
                            mosiTheme: mosiTheme,
                          ),
                        ),
                        padding: 14,
                      ),
                    ),
                    if (low)
                      _fx(
                        opacity: lossO,
                        scale: lossS,
                        child: Container(
                          margin: const EdgeInsets.only(left: 8),
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          decoration: BoxDecoration(
                            color: _red,
                            borderRadius: BorderRadius.circular(99),
                            border: Border.all(color: _ink, width: 3),
                          ),
                          child: MosiText(
                            '♥ −1',
                            style: finalCallPopText(
                              16,
                              color: _white,
                              mosiTheme: mosiTheme,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var k = 0; k < cards.length; k++)
                      Padding(
                        padding: EdgeInsets.only(left: k == 0 ? 0 : 6),
                        child: () {
                          final slide = Curves.easeOutCubic.transform(
                            _at(t, .1 + si * .08 + k * .09, .4),
                          );
                          final flipAt = start + k * .3;
                          final front = t >= flipAt + .18;
                          final flip = front
                              ? 1 - _at(t, flipAt + .18, .22)
                              : _at(t, flipAt, .18);
                          return _fx(
                            opacity: slide,
                            offset: Offset(0, 70 * (1 - slide)),
                            child: Transform(
                              alignment: Alignment.center,
                              transform: Matrix4.identity()
                                ..setEntry(3, 2, .0012)
                                ..rotateY(_rad(90 * flip)),
                              child: front
                                  ? _card(cards[k].$1, cards[k].$2, 44)
                                  : _back(44),
                            ),
                          );
                        }(),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    }
    return out;
  }

  //=======================9 · 포카드 완성==============================
  List<Widget> _fourCard(
    double t, {
    MosiColorTheme mosiTheme = MosiColorTheme.base,
  }) {
    final (badgeO, badgeS) = _pop(t, .1, .45);
    final (titleO, titleS) = _pop(t, 1.0, .5);
    return [
      _centered(
        top: .31,
        child: _fx(
          opacity: badgeO,
          scale: badgeS,
          child: _chip(
            _t('★ 특별 규칙 ★', '★ Special rule ★', '★ 特别规则 ★', '★ 特別規則 ★'),
            background: _gold,
            color: _ink,
            size: 24,
            mosiTheme: mosiTheme,
          ),
        ),
      ),
      _centered(
        top: .54,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _sevens(t, .4),
            const SizedBox(height: 12),
            _fx(
              opacity: titleO,
              scale: titleS,
              child: MosiText(
                'FOUR CARD!',
                style: _jua(38, _gold, mosiTheme: mosiTheme),
              ),
            ),
          ],
        ),
      ),
    ];
  }

  /// 금빛으로 빛나는 7 네 장입니다.
  Widget _sevens(
    double t,
    double start, {
    double width = 60,
    double plain = 0,
  }) {
    const colors = ['red', 'blue', 'green', 'yellow'];
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var k = 0; k < 4; k++)
          Padding(
            padding: EdgeInsets.only(left: k == 0 ? 0 : 8),
            child: () {
              final (o, dy) = _rise(t, start + k * .12, .35);
              return _fx(
                opacity: o,
                offset: Offset(0, dy),
                child: Opacity(
                  // 시안 fcPlain: 빛이 꺼지고 색이 가라앉습니다.
                  opacity: 1 - .35 * plain,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: [
                        BoxShadow(
                          color: _gold.withValues(alpha: 1 - plain),
                          spreadRadius: 4,
                        ),
                        BoxShadow(
                          color: _gold.withValues(alpha: .7 * (1 - plain)),
                          blurRadius: 18,
                          spreadRadius: 6,
                        ),
                      ],
                    ),
                    child: _card(colors[k], 7, width),
                  ),
                ),
              );
            }(),
          ),
      ],
    );
  }

  //=======================10 · 포카드 CALL==============================
  List<Widget> _fourCall(
    double t, {
    MosiColorTheme mosiTheme = MosiColorTheme.base,
  }) {
    final (titleO, titleS) = _pop(t, 1.1, .5);
    return [
      _centered(
        top: .52,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _sevens(t, .4),
            const SizedBox(height: 10),
            _fx(
              opacity: titleO,
              scale: titleS,
              child: MosiText(
                _t('포카드 CALL!', 'Four-card CALL!', '四条 CALL！', '四條 CALL！'),
                style: _jua(40, _red, mosiTheme: mosiTheme),
              ),
            ),
          ],
        ),
      ),
      // 화면 양끝 자리의 추가 원형 테두리는 잘린 선처럼 보여 생략합니다.
      // 상대 팀 두 명을 밝히는 스포트라이트와 기본 팀 색 테두리는 유지합니다.
    ];
  }

  //=======================11 · 다른 사람이 먼저 CALL==============================
  List<Widget> _ignored(
    double t, {
    MosiColorTheme mosiTheme = MosiColorTheme.base,
  }) {
    final (callO, callS) = _pop(t, 1.4, .45);
    final (boxO, boxS) = _pop(t, 3.2, .45);
    final seat = _seatCenter(3);
    return [
      Positioned(
        left: seat.dx - 150,
        top: seat.dy - 60,
        width: 300,
        height: 120,
        child: Center(
          child: Transform.rotate(
            angle: _rad(-90),
            child: _fx(
              opacity: callO,
              scale: callS,
              child: MosiText(
                'CALL!',
                style: _jua(34, _red, mosiTheme: mosiTheme),
              ),
            ),
          ),
        ),
      ),
      _centered(
        top: .56,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 300,
              // 실제 IBM Plex Sans KR 18px 글자 높이와 상하 여백을 모두
              // 담아 iPad·16:9 태블릿에서도 글자 위아래가 잘리지 않게 합니다.
              height: 40,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  _popChip(
                    t,
                    .4,
                    2.4,
                    _chip(
                      'FOUR CARD!',
                      background: _gold,
                      color: _ink,
                      size: 18,
                      mosiTheme: mosiTheme,
                    ),
                  ),
                  _popChip(
                    t,
                    2.6,
                    null,
                    _chip(
                      _t('포카드 효과 없음', 'No four-card effect', '四条无效', '四條無效'),
                      background: _red,
                      size: 17,
                      mosiTheme: mosiTheme,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            _sevens(t, .2, plain: _at(t, 2.4, .4)),
            const SizedBox(height: 10),
            _fx(
              opacity: boxO,
              scale: boxS,
              child: _whiteBox(
                MosiText(
                  _t(
                    '7 × 4 = 28점',
                    '7 × 4 = 28 pts',
                    '7 × 4 = 28分',
                    '7 × 4 = 28分',
                  ),
                  style: finalCallPopText(
                    28,
                    color: _ink,
                    mosiTheme: mosiTheme,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ];
  }

  //=======================12 · 팀 탈락==============================
  List<Widget> _teamOut(
    double t, {
    MosiColorTheme mosiTheme = MosiColorTheme.base,
  }) {
    Widget face(String characterId, double breakAt) {
      final k = _at(t, breakAt, 1.0);
      final scale = k < .4 ? 1 + .4 * (k / .4) : 1.4 - .4 * ((k - .4) / .6);
      return _fx(
        opacity: k > 0 ? 1 - .75 * k : 1,
        scale: k > 0 ? scale : 1,
        child: FinalCallPopAvatar(
          characterId: characterId,
          color: _blue,
          size: 74,
          borderWidth: 5,
        ),
      );
    }

    final (textO, textDy) = _rise(t, 1.6, .4, 18);
    return [
      _centered(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                face('whale', .4),
                const SizedBox(width: 10),
                MosiText(
                  '+',
                  style: finalCallPopText(
                    30,
                    color: _ink,
                    mosiTheme: mosiTheme,
                  ),
                ),
                const SizedBox(width: 10),
                face('bee', 1.2),
              ],
            ),
            const SizedBox(height: 12),
            _fx(
              opacity: textO,
              offset: Offset(0, textDy),
              child: MosiText(
                _t(
                  '수박 하트 0개\n→ 파랑 팀 둘 다 탈락',
                  '수박 has 0 hearts\n→ the blue team is out',
                  '수박 爱心归零\n→ 蓝队两人都淘汰',
                  '수박 愛心歸零\n→ 藍隊兩人都淘汰',
                ),
                textAlign: TextAlign.center,
                style: finalCallPopText(
                  18,
                  color: _ink,
                  height: 1.4,
                  mosiTheme: mosiTheme,
                ),
              ),
            ),
          ],
        ),
      ),
    ];
  }

  //=======================13 · 승리==============================
  List<Widget> _win(
    double t, {
    MosiColorTheme mosiTheme = MosiColorTheme.base,
  }) {
    final (o, s) = _pop(t, 0, .45);
    return [
      _centered(
        child: _fx(
          opacity: o,
          scale: s,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              MosiText(
                _t('빨강 팀 승리!', 'Red team wins!', '红队获胜！', '紅隊獲勝！'),
                style: _jua(50, _red, mosiTheme: mosiTheme),
              ),
              const SizedBox(height: 4),
              MosiText(
                _t(
                  '마지막까지 남은 팀이 이겨요',
                  'The last team standing wins',
                  '坚持到最后的队伍获胜',
                  '堅持到最後的隊伍獲勝',
                ),
                style: finalCallPopText(16, color: _sub, mosiTheme: mosiTheme),
              ),
            ],
          ),
        ),
      ),
    ];
  }

  //=======================14 · 당부==============================
  List<Widget> _remember(
    double t, {
    MosiColorTheme mosiTheme = MosiColorTheme.base,
  }) => [
    _mid(
      _t(
        '내 점수 + 팀원 하트',
        'Your score + teammate hearts',
        '我的分数 + 队友爱心',
        '我的分數 + 隊友愛心',
      ),
      _red,
      t,
      .5,
      2.3,
      mosiTheme,
    ),
    _mid(
      _t(
        '팀원이 살아야 우리 팀 승리!',
        'Your teammate must survive!',
        '队友活下来才能赢！',
        '隊友活下來才能贏！',
      ),
      _red,
      t,
      2.5,
      null,
      mosiTheme,
    ),
  ];
}

//======================================================================
// 작은 그림들
//======================================================================
/// 시안 왕관입니다(46×34).
class _Crown extends StatelessWidget {
  const _Crown({required this.width});

  final double width;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size(width, width * 34 / 46),
    painter: _CrownPainter(mosiTheme: MosiColorTheme.of(context)),
  );
}

class _CrownPainter extends CustomPainter {
  final MosiColorTheme mosiTheme;

  const _CrownPainter({this.mosiTheme = MosiColorTheme.base});

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 46;
    final path = Path()
      ..moveTo(3 * s, 30 * s)
      ..lineTo(3 * s, 8 * s)
      ..lineTo(13 * s, 17 * s)
      ..lineTo(23 * s, 4 * s)
      ..lineTo(33 * s, 17 * s)
      ..lineTo(43 * s, 8 * s)
      ..lineTo(43 * s, 30 * s)
      ..close();
    canvas.drawPath(path, Paint()..color = mosiTheme.resolve(_gold));
    canvas.drawPath(
      path,
      Paint()
        ..color = mosiTheme.resolve(_ink)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3 * s
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant _CrownPainter oldDelegate) =>
      oldDelegate.mosiTheme != mosiTheme || (false);
}

/// 시안 탈락 표시입니다(붉은 ×).
class _Cross extends StatelessWidget {
  const _Cross({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(size),
    painter: _CrossPainter(mosiTheme: MosiColorTheme.of(context)),
  );
}

class _CrossPainter extends CustomPainter {
  final MosiColorTheme mosiTheme;

  const _CrossPainter({this.mosiTheme = MosiColorTheme.base});

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 24;
    final paint = Paint()
      ..color = mosiTheme.resolve(const Color(0xFFE0465A))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.4 * s
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(5 * s, 5 * s), Offset(19 * s, 19 * s), paint);
    canvas.drawLine(Offset(19 * s, 5 * s), Offset(5 * s, 19 * s), paint);
  }

  @override
  bool shouldRepaint(covariant _CrossPainter oldDelegate) =>
      oldDelegate.mosiTheme != mosiTheme || (false);
}

/// 시안 점선·실선 테두리입니다.
class _Dashed extends StatelessWidget {
  const _Dashed({
    required this.radius,
    required this.width,
    this.dashed = true,
  });

  final double radius;
  final double width;
  final bool dashed;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _DashedPainter(
      radius: radius,
      width: width,
      dashed: dashed,
      mosiTheme: MosiColorTheme.of(context),
    ),
    child: const SizedBox.expand(),
  );
}

class _DashedPainter extends CustomPainter {
  final MosiColorTheme mosiTheme;

  const _DashedPainter({
    required this.radius,
    required this.width,
    required this.dashed,
    this.mosiTheme = MosiColorTheme.base,
  });

  final double radius;
  final double width;
  final bool dashed;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    );
    final paint = Paint()
      ..color = mosiTheme.resolve(_violet)
      ..style = PaintingStyle.stroke
      ..strokeWidth = width;
    if (!dashed) {
      canvas.drawRRect(rect, paint);
      return;
    }
    final path = Path()..addRRect(rect);
    for (final metric in path.computeMetrics()) {
      var at = 0.0;
      while (at < metric.length) {
        final end = math.min(at + 9, metric.length);
        canvas.drawPath(metric.extractPath(at, end), paint);
        at += 16;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedPainter oldDelegate) =>
      oldDelegate.mosiTheme != mosiTheme ||
      (oldDelegate.radius != radius ||
          oldDelegate.width != width ||
          oldDelegate.dashed != dashed);
}

/// 시안 무대 조명입니다(두 자리만 남기고 덮습니다).
class _SpotlightPainter extends CustomPainter {
  final MosiColorTheme mosiTheme;

  const _SpotlightPainter({
    required this.holes,
    required this.radius,
    required this.feather,
    this.mosiTheme = MosiColorTheme.base,
  });

  final List<Offset> holes;
  final double radius;
  final double feather;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.saveLayer(Offset.zero & size, Paint());
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = mosiTheme.resolve(const Color(0xCC0E0928)),
    );
    final clear = Paint()..blendMode = BlendMode.dstOut;
    for (final hole in holes) {
      clear.shader = RadialGradient(
        colors: [
          mosiTheme.resolve(_white),
          mosiTheme.resolve(const Color(0x00FFFFFF)),
        ],
        stops: [radius / feather, 1],
      ).createShader(Rect.fromCircle(center: hole, radius: feather));
      canvas.drawCircle(hole, feather, clear);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _SpotlightPainter oldDelegate) =>
      oldDelegate.mosiTheme != mosiTheme ||
      (oldDelegate.radius != radius ||
          oldDelegate.feather != feather ||
          oldDelegate.holes.length != holes.length ||
          Iterable<int>.generate(
            holes.length,
          ).any((i) => oldDelegate.holes[i] != holes[i]));
}

//======================================================================
// 휴대폰
//======================================================================
class _FcPhone extends StatelessWidget {
  const _FcPhone({required this.view});

  final TutorialPhoneView view;

  /// 휴대폰에 손패와 조작판을 보여 주는 단계입니다.
  static const _uiSteps = {2, 3, 4, 5, 6, 9, 14};

  /// 시안 CAP입니다.
  static String _cap(int step) => switch (step) {
    0 => _t(
      '파이널콜, 1분이면 충분해요',
      'Final Call in one minute',
      '最终宣告，一分钟上手',
      '最終宣告，一分鐘上手',
    ),
    1 => _t('두 명씩 한 팀이 돼요', 'Two players per team', '每两人一队', '每兩人一隊'),
    2 => _t('카드를 4장씩 나눠 줘요', 'Everyone gets 4 cards', '每人发 4 张牌', '每人發 4 張牌'),
    3 => _t(
      '같은 색 또는 같은 숫자 두 장이 점수예요',
      'Two cards of a color or a number score',
      '同色或同数字两张牌计分',
      '同色或同數字兩張牌計分',
    ),
    4 => _t(
      '내 차례엔 한 장 가져올 수 있어요',
      'On your turn you may take one card',
      '轮到你时可以拿一张',
      '輪到你時可以拿一張',
    ),
    5 => _t('한 장 가져오고 한 장 버려요', 'Take one, discard one', '拿一张，丢一张', '拿一張，丟一張'),
    6 => _t(
      '점수가 마음에 들면 CALL!',
      'Happy with your score? CALL!',
      '分数满意就 CALL！',
      '分數滿意就 CALL！',
    ),
    7 => _t(
      'CALL 뒤에 나머지가 한 번씩 더 바꿔요',
      'After CALL everyone else swaps once',
      'CALL 之后其他人各换一次',
      'CALL 之後其他人各換一次',
    ),
    8 => _t(
      '점수가 가장 낮으면 하트를 하나 잃어요',
      'The lowest score loses a heart',
      '分数最低的人失去一颗爱心',
      '分數最低的人失去一顆愛心',
    ),
    9 => _t(
      '7 네 장을 모으면 포카드!',
      'Four 7s make a four-card!',
      '凑齐四张 7 就是四条！',
      '湊齊四張 7 就是四條！',
    ),
    10 => _t(
      '포카드로 CALL하면 상대 팀 전원이 하트를 잃어요',
      'Call with a four-card and the other team loses hearts',
      '用四条 CALL，对手全队失去爱心',
      '用四條 CALL，對手全隊失去愛心',
    ),
    11 => _t(
      '다른 사람이 먼저 CALL하면 포카드 효과는 사라져요',
      'If someone calls first, the four-card effect is gone',
      '别人先 CALL，四条效果就没了',
      '別人先 CALL，四條效果就沒了',
    ),
    12 => _t(
      '하트가 0개가 되면 팀이 함께 탈락해요',
      'At 0 hearts the whole team is out',
      '爱心归零，整队淘汰',
      '愛心歸零，整隊淘汰',
    ),
    13 => _t(
      '마지막까지 남은 팀이 이겨요',
      'The last team standing wins',
      '坚持到最后的队伍获胜',
      '堅持到最後的隊伍獲勝',
    ),
    _ => _t(
      '내 점수만큼 팀원 하트도 지켜 주세요',
      'Guard your score and your teammate',
      '守住分数，也守住队友',
      '守住分數，也守住隊友',
    ),
  };

  /// 시안 SEG입니다(언제 어디를 밝힐지).
  static const _segments = {
    2: [(0.0, 'hand')],
    3: [(0.0, 'hand'), (0.8, 'both')],
    4: [(0.0, 'panel')],
    5: [(0.0, 'panel'), (1.4, 'hand'), (2.0, 'panel'), (3.9, 'hand')],
    6: [(0.0, 'panel'), (3.0, 'both')],
    9: [(0.0, 'hand'), (1.6, 'panel')],
  };

  static const _cardW = 80.0;
  static const _cardTop = 89.0;
  static double _cx(int i) => 21 + i * 94;

  List<(String, int)> _hand(int step) => switch (step) {
    9 => const [('red', 7), ('blue', 7), ('green', 7), ('yellow', 7)],
    5 || 6 => const [('red', 7), ('red', 3), ('blue', 7), ('green', 7)],
    _ => const [('red', 7), ('red', 3), ('blue', 7), ('yellow', 2)],
  };

  int _score(int step) => switch (step) {
    9 => 28,
    5 || 6 => 21,
    _ => 14,
  };

  @override
  Widget build(BuildContext context) {
    final step = view.step;
    final ui = _uiSteps.contains(step);
    return _Scene(
      builder: (t) => Stack(
        clipBehavior: Clip.none,
        children: [
          if (!ui)
            Center(
              child: _LookAtTablet(
                title: _t(
                  '태블릿을 봐 주세요!',
                  'Look at the tablet!',
                  '请看平板！',
                  '請看平板！',
                ),
                body: _cap(step),
              ),
            )
          else ...[
            if (step != 14)
              _caption(step, mosiTheme: MosiColorTheme.of(context)),
            if (step == 14)
              ..._teamBlock(t, mosiTheme: MosiColorTheme.of(context))
            else
              ..._board(step, t, mosiTheme: MosiColorTheme.of(context)),
          ],
          Positioned(
            right: 14,
            top: 10,
            child: TutorialAutoSkipButton(
              on: view.skipOn,
              onPressed: view.toggleSkip,
              color: _lilac,
              onColor: _gold,
              textOnColor: _ink,
              radius: 12,
              width: 124,
              height: 38,
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }

  //=======================설명 문구==============================
  Widget _caption(int step, {MosiColorTheme mosiTheme = MosiColorTheme.base}) =>
      Positioned(
        left: 18,
        top: 6,
        width: 470,
        height: 58,
        child: Align(
          alignment: Alignment.centerLeft,
          child: MosiBalancedText(
            _cap(step),
            maxLines: 2,
            style: finalCallPopText(
              21,
              color: _lilac,
              height: 1.3,
              mosiTheme: mosiTheme,
            ),
          ),
        ),
      );

  //=======================손패와 조작판==============================
  List<Widget> _board(
    int step,
    double t, {
    MosiColorTheme mosiTheme = MosiColorTheme.base,
  }) {
    final focus = _focus(step, t);
    final hand = _hand(step);
    return [
      for (var i = 0; i < hand.length; i++)
        () {
          final (o, dy) = _rise(t, .1 + i * .08, .35, 24);
          // 5단계에서는 마지막 카드가 공개 카드로 바뀝니다.
          final swapping = step == 5 && i == 3;
          final k = swapping ? _at(t, 2.2, .5) : 0.0;
          return Positioned(
            left: _cx(i),
            top: _cardTop,
            child: _fx(
              opacity: o * (swapping && k > 0 && k < 1 ? .35 : 1),
              offset: Offset(
                0,
                dy - (swapping ? 18 * math.sin(k * math.pi) : 0),
              ),
              child: _card(hand[i].$1, hand[i].$2, _cardW),
            ),
          );
        }(),
      if (step == 3) _bracket(t, mosiTheme: mosiTheme),
      if (step == 9) _special(t, mosiTheme: mosiTheme),
      Positioned(
        left: 404,
        top: 58,
        width: 222,
        height: 218,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: _white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: _ink, width: 4),
            boxShadow: const [BoxShadow(color: _ink, offset: Offset(0, 6))],
          ),
          child: step == 4 || step == 5 || step == 6
              ? _turnPanel(step, t, mosiTheme: mosiTheme)
              : _scorePanel(step, mosiTheme: mosiTheme),
        ),
      ),
      // 밝힐 곳만 남기고 덮습니다.
      Positioned(
        left: 8,
        top: 56,
        width: 388,
        height: 230,
        child: _shade(focus == 'panel', t, 20),
      ),
      Positioned(
        left: 398,
        top: 52,
        width: 236,
        height: 236,
        child: _shade(focus == 'hand', t, 26),
      ),
    ];
  }

  /// 지금 밝힐 곳입니다.
  String _focus(int step, double t) {
    var focus = 'both';
    for (final (at, name) in _segments[step] ?? const <(double, String)>[]) {
      if (t >= at) focus = name;
    }
    return focus;
  }

  Widget _shade(bool on, double t, double radius) => IgnorePointer(
    child: AnimatedOpacity(
      opacity: on ? 1 : 0,
      duration: const Duration(milliseconds: 300),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: const Color(0xA30E0928),
          borderRadius: BorderRadius.circular(radius),
        ),
      ),
    ),
  );

  /// 시안 점수 꺾쇠입니다.
  Widget _bracket(double t, {MosiColorTheme mosiTheme = MosiColorTheme.base}) {
    final (o, dy) = _rise(t, .8, .4, 10);
    return Positioned(
      left: _cx(0),
      top: _cardTop + _cardH(_cardW) + 12,
      width: _cx(2) + _cardW - _cx(0),
      // 꺾쇠(10) + 간격(6) + 점수 칩이 넘치지 않는 높이입니다.
      height: 52,
      child: _fx(
        opacity: o,
        offset: Offset(0, dy),
        child: Column(
          children: [
            Container(
              height: 10,
              decoration: const BoxDecoration(
                border: Border(
                  left: BorderSide(color: _gold, width: 3),
                  right: BorderSide(color: _gold, width: 3),
                  bottom: BorderSide(color: _gold, width: 3),
                ),
              ),
            ),
            const SizedBox(height: 6),
            _chip(
              _t('7 + 7 = 14점', '7 + 7 = 14 pts', '7 + 7 = 14分', '7 + 7 = 14分'),
              background: _gold,
              color: _ink,
              size: 16,
              mosiTheme: mosiTheme,
            ),
          ],
        ),
      ),
    );
  }

  /// 시안 특별 규칙 배지입니다.
  Widget _special(double t, {MosiColorTheme mosiTheme = MosiColorTheme.base}) {
    final (o, s) = _pop(t, .2, .45);
    return Positioned(
      left: 44,
      top: 68,
      child: _fx(
        opacity: o,
        scale: s,
        child: _chip(
          _t(
            '★ 특별 규칙 · 포카드',
            '★ Special · four-card',
            '★ 特别规则 · 四条',
            '★ 特別規則 · 四條',
          ),
          background: _gold,
          color: _ink,
          size: 16,
          mosiTheme: mosiTheme,
        ),
      ),
    );
  }

  //=======================점수판==============================
  Widget _scorePanel(
    int step, {
    MosiColorTheme mosiTheme = MosiColorTheme.base,
  }) => Column(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      MosiText(
        _t('내 점수', 'Your score', '我的分数', '我的分數'),
        style: finalCallPopText(16, color: _muted, mosiTheme: mosiTheme),
      ),
      MosiText(
        '${_score(step)}',
        style: finalCallPopText(
          72,
          color: _violet,
          height: 1.15,
          shadows: finalCallPopRing(3, mosiTheme),
          mosiTheme: mosiTheme,
        ),
      ),
      MosiText(
        '택배',
        style: finalCallPopText(16, color: _ink, mosiTheme: mosiTheme),
      ),
    ],
  );

  //=======================내 차례 조작판==============================
  Widget _turnPanel(
    int step,
    double t, {
    MosiColorTheme mosiTheme = MosiColorTheme.base,
  }) {
    final pick = step >= 5 ? _at(t, .6, .3) : 0.0;
    // 시안 fcHold: CALL 단추를 꾹 누르는 모습입니다.
    final hold = step == 6
        ? 1 + .06 * math.sin((t % 1.4) / 1.4 * 2 * math.pi)
        : 1.0;
    return Column(
      children: [
        MosiText(
          _t('어디서 가져올까요?', 'Where from?', '从哪里拿？', '從哪裡拿？'),
          style: finalCallPopText(15, color: _muted, mosiTheme: mosiTheme),
        ),
        const SizedBox(height: 6),
        Expanded(
          child: Row(
            children: [
              Expanded(
                child: _src(
                  _t('덱', 'Deck', '牌堆', '牌堆'),
                  false,
                  mosiTheme: mosiTheme,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _src(
                  _t('공개 카드', 'Open', '明牌', '明牌'),
                  pick > .5,
                  mosiTheme: mosiTheme,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Transform.scale(
          scale: hold,
          child: Container(
            width: double.infinity,
            height: 58,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: step == 6 ? _red : _lilac,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: _ink, width: 4),
              boxShadow: const [BoxShadow(color: _ink, offset: Offset(0, 5))],
            ),
            child: MosiText(
              'CALL',
              style: finalCallPopText(
                28,
                color: step == 6 ? _white : _muted,
                mosiTheme: mosiTheme,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _src(
    String label,
    bool on, {
    MosiColorTheme mosiTheme = MosiColorTheme.base,
  }) => Container(
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: on ? _violet : _lilac,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(
        color: on ? _ink : _muted.withValues(alpha: .5),
        width: 3,
      ),
    ),
    child: MosiText(
      label,
      textAlign: TextAlign.center,
      style: finalCallPopText(
        17,
        color: on ? _white : _ink,
        mosiTheme: mosiTheme,
      ),
    ),
  );

  //=======================14 · 우리 팀==============================
  List<Widget> _teamBlock(
    double t, {
    MosiColorTheme mosiTheme = MosiColorTheme.base,
  }) {
    Widget mate(
      String name,
      String characterId,
      double delay, {
      MosiColorTheme mosiTheme = MosiColorTheme.base,
    }) {
      final (o, dy) = _rise(t, delay, .4, 16);
      return _fx(
        opacity: o,
        offset: Offset(0, dy),
        child: Column(
          children: [
            FinalCallPopAvatar(
              characterId: characterId,
              color: _red,
              size: 76,
              borderWidth: 5,
            ),
            const SizedBox(height: 6),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var k = 0; k < 3; k++)
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 1.5),
                    child: FinalCallPopHeart(color: _red, size: 18),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            MosiText(
              name,
              style: finalCallPopText(16, color: _lilac, mosiTheme: mosiTheme),
            ),
          ],
        ),
      );
    }

    return [
      Positioned(
        left: 0,
        right: 0,
        top: 54,
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                mate('택배', 'kindbear', .2, mosiTheme: mosiTheme),
                const SizedBox(width: 26),
                mate('후드', 'hedgehog', .35, mosiTheme: mosiTheme),
              ],
            ),
          ],
        ),
      ),
      Positioned(
        left: 40,
        right: 40,
        top: 184,
        child: MosiBalancedText(
          _cap(14),
          textAlign: TextAlign.center,
          maxLines: 2,
          style: finalCallPopText(
            30,
            color: _lilac,
            height: 1.25,
            mosiTheme: mosiTheme,
          ),
        ),
      ),
    ];
  }
}
