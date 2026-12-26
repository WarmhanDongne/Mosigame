// [show_stage.dart] 는 러시안 룰렛 태블릿의 새 무대를 그리는 파일이다.
//
// - [Package] : 러시안 룰렛
// - [Widget] : 캐릭터 색으로 나눈 바닥, 자리마다 묶인 캐릭터, 가운데 총, 이름표·선택 표시,
//              시작 연출의 어둠, 승리 장면
//
// 규칙과 단계는 모르고 [RouletteStageModel]만 그립니다. 좌석 방향·단계별 값은 기존
// 판과 같은 모델에서 받으므로 서버 단계·소리·진행 예약은 바뀌지 않습니다.
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:game_kit/characters/character_top_art.dart';
import 'package:game_kit/tablet/settled_picture.dart';
import 'package:game_russian_roulette/src/show_tokens.dart';
import 'package:game_russian_roulette/src/stage.dart';
import 'package:game_russian_roulette/src/theme.dart';
import 'package:game_russian_roulette/src/widgets.dart';

const _gunAsset =
    'packages/game_russian_roulette/assets/games/russian_roulette/images/gun_top.webp';
const _baseAsset =
    'packages/game_russian_roulette/assets/games/russian_roulette/images/gun_base.webp';

/// 무대 좌표를 화면 비율에 맞춰 돌려줍니다. 높이는 항상 834로 봅니다.
class RouletteShowLayout {
  RouletteShowLayout(Size size)
    : scale = size.height / RouletteShowSpec.height,
      width = size.width / size.height * RouletteShowSpec.height;

  final double scale;
  final double width;

  static const unit = RouletteShowSpec.unit;
  double get height => RouletteShowSpec.height;
  Offset get center => Offset(width / 2, height / 2);
  double get _ringX =>
      RouletteShowSpec.ringX *
      unit *
      (width / RouletteShowSpec.width).clamp(.82, 1.25);

  Offset seat(double theta) =>
      center +
      Offset(
        math.cos(theta) * _ringX,
        math.sin(theta) * RouletteShowSpec.ringY * unit,
      );

  /// 가운데에서 자리로 향하는 방향(라디안)입니다.
  double direction(double theta) => (seat(theta) - center).direction;

  /// 이름표 자리입니다. 네 귀퉁이로 앉으면 화면 귀퉁이, 아니면 가장 가까운 변입니다.
  Offset tag(double theta) {
    final d = Offset.fromDirection(direction(theta));
    final hx = width / 2 - RouletteShowSpec.tagInset;
    final hy = height / 2 - RouletteShowSpec.tagInset;
    if (isCorner(theta)) return center + Offset(hx * d.dx.sign, hy * d.dy.sign);
    final k = math.min(
      d.dx.abs() < 1e-6 ? double.infinity : hx / d.dx.abs(),
      d.dy.abs() < 1e-6 ? double.infinity : hy / d.dy.abs(),
    );
    return center + d * k;
  }

  /// 방패를 그릴 각도입니다. 캐릭터 머리가 바깥을 보므로 방패 윗면도 바깥,
  /// 뾰족한 끝은 가운데를 향합니다.
  double shieldTurn(double theta) => direction(theta) + math.pi / 2;

  static bool isCorner(double theta) =>
      (math.cos(theta).abs() - math.sqrt1_2).abs() < .12;

  /// 그 자리에 앉은 사람이 똑바로 읽는 글자 각도입니다.
  static double readable(double theta) {
    final x = math.cos(theta), y = math.sin(theta);
    if (isCorner(theta)) {
      return math.atan2(y.sign, x.sign) - math.pi / 2;
    }
    if (x.abs() < .45) return y > 0 ? 0 : math.pi;
    return x > 0 ? -math.pi / 2 : math.pi / 2;
  }
}

/// 새 무대입니다. [names]는 자리 key(uid)별 닉네임입니다.
class RouletteShowStage extends StatefulWidget {
  const RouletteShowStage({
    super.key,
    required this.model,
    required this.names,
    this.roundText,
    this.aliveText,
    this.banner,
    this.bannerTone = RouletteBannerTone.normal,
    this.introMs,
    this.introLightStart = 0,
    this.introLightStep = 0,
    this.winnerKey,
    this.winMs = 0,
    this.actions,
  });

  final RouletteStageModel model;
  final Map<String, String> names;
  final String? roundText;
  final String? aliveText;
  final String? banner;
  final RouletteBannerTone bannerTone;

  /// 시작 연출에서 지난 시간(ms)입니다. null이면 연출이 아닙니다.
  final int? introMs;
  final int introLightStart;
  final int introLightStep;

  /// 우승자 자리입니다. 있으면 승리 장면을 그립니다.
  final String? winnerKey;
  final int winMs;

  /// 승리 장면 아래에 놓을 버튼들입니다.
  final Widget? actions;

  @override
  State<RouletteShowStage> createState() => _RouletteShowStageState();
}

enum RouletteBannerTone { normal, alarm, saved, hurt }

class _RouletteShowStageState extends State<RouletteShowStage>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker((elapsed) {
    _clock.value = elapsed.inMicroseconds / 1e6;
  });
  final _clock = ValueNotifier<double>(0);
  late final _repaint = Listenable.merge([_clock, CharacterTopArt.instance]);
  final _backdrop = SettledPicture();

  /// 앱을 나갔다 오면 화면에 남겨 둔 그림이 사라질 수 있어 새로 만듭니다.
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _backdrop.clear);
    CharacterTopArt.instance
      ..image(_gunAsset)
      ..image(_baseAsset)
      ..preload([for (final s in widget.model.seats) s.characterId]);
    _ticker.start();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _ticker.dispose();
    _clock.dispose();
    _backdrop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final density = MediaQuery.maybeDevicePixelRatioOf(context) ?? 1;
    return LayoutBuilder(
      builder: (context, constraints) {
        final layout = RouletteShowLayout(constraints.biggest);
        return ClipRect(
          child: FittedBox(
            child: SizedBox(
              width: layout.width,
              height: layout.height,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  // 매 프레임 바뀌는 무대와 가만히 있는 이름표·글자를 나눕니다.
                  Positioned.fill(
                    child: RepaintBoundary(
                      child: CustomPaint(
                        painter: _ShowPainter(
                          widget,
                          layout,
                          _repaint,
                          _clock,
                          still,
                          _backdrop,
                          layout.scale * density,
                        ),
                      ),
                    ),
                  ),
                  if (widget.introMs == null && widget.winnerKey == null) ...[
                    for (final seat in widget.model.seats)
                      _SeatTag(
                        key: ValueKey('tag-${seat.key}'),
                        seat: seat,
                        layout: layout,
                        name: widget.names[seat.key] ?? '',
                      ),
                    ..._hud(layout),
                  ],
                  if (widget.introMs != null && widget.model.banner != null)
                    _IntroTitle(
                      text: widget.model.banner!,
                      progress: widget.model.bannerProgress,
                    ),
                  if (widget.winnerKey != null) ..._win(layout),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  /// 위아래에 앉은 사람이 없으면 가운데 위, 있으면 왼쪽 위·오른쪽 아래에 둡니다.
  List<Widget> _hud(RouletteShowLayout layout) {
    final free = widget.model.seats.every(
      (s) => math.cos(s.theta).abs() > .3 || math.sin(s.theta) > 0,
    );
    final round = widget.roundText;
    final banner = widget.banner;
    final (Color back, Color fore) = switch (widget.bannerTone) {
      RouletteBannerTone.normal => (
        RouletteShowColors.pill,
        RouletteShowColors.cream,
      ),
      RouletteBannerTone.alarm => (
        RouletteShowColors.cream,
        RouletteShowColors.red,
      ),
      RouletteBannerTone.saved => (
        RouletteShowColors.cream,
        RouletteShowColors.ink,
      ),
      RouletteBannerTone.hurt => (
        RouletteShowColors.ink,
        RouletteShowColors.hurt,
      ),
    };
    return [
      if (round != null)
        Positioned(
          left: free ? 0 : 28,
          right: free ? 0 : null,
          top: free ? 18 : 24,
          child: Center(
            child: Container(
              height: 46,
              padding: const EdgeInsets.symmetric(horizontal: 18),
              decoration: const ShapeDecoration(
                color: RouletteShowColors.hud,
                shape: StadiumBorder(),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    round,
                    style: RouletteType.display(22, RouletteShowColors.cream),
                  ),
                  if (widget.aliveText != null) ...[
                    Container(
                      width: 1,
                      height: 18,
                      margin: const EdgeInsets.symmetric(horizontal: 12),
                      color: RouletteShowColors.cream.withValues(alpha: .35),
                    ),
                    Text(
                      widget.aliveText!,
                      style: RouletteType.body(
                        17,
                        RouletteShowColors.cream,
                        weight: FontWeight.w700,
                        height: 1.2,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      if (banner != null && banner.isNotEmpty)
        Positioned(
          left: free ? 0 : null,
          right: free ? 0 : 26,
          top: free ? 74 : 22,
          child: Center(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              padding: const EdgeInsets.fromLTRB(26, 9, 26, 10),
              decoration: BoxDecoration(
                color: back,
                borderRadius: BorderRadius.circular(18),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x4D000000),
                    blurRadius: 26,
                    offset: Offset(0, 10),
                  ),
                ],
              ),
              child: Text(
                banner,
                style: RouletteType.display(28, fore, height: 1.2),
              ),
            ),
          ),
        ),
    ];
  }

  List<Widget> _win(RouletteShowLayout layout) {
    double at(Duration start, int length) =>
        ((widget.winMs - start.inMilliseconds) / length).clamp(0.0, 1.0);
    final title = at(RouletteShowSpec.winTitleAt, 420);
    final buttons = at(RouletteShowSpec.winButtonsAt, 420);
    return [
      Positioned(
        left: 0,
        right: 0,
        bottom: 0,
        height: 380,
        child: Opacity(
          opacity: at(Duration.zero, 500),
          child: const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: [0, .62, 1],
                colors: [
                  Color(0x000E0B0B),
                  RouletteShowColors.winFade,
                  RouletteShowColors.winFade,
                ],
              ),
            ),
          ),
        ),
      ),
      Positioned(
        left: 0,
        right: 0,
        bottom: 128,
        child: Opacity(
          opacity: math.min(1, title * 3),
          child: Transform.scale(
            scale: 1.6 - .6 * Curves.easeOutBack.transform(title),
            child: Text(
              rouletteText('승리!', 'Winner!', '胜利！', '勝利！'),
              textAlign: TextAlign.center,
              style: RouletteType.display(
                124,
                RouletteShowColors.gold,
                height: 1.15,
              ),
            ),
          ),
        ),
      ),
      if (widget.actions != null)
        Positioned(
          left: 0,
          right: 0,
          bottom: 34 - 18 * (1 - Curves.easeOutCubic.transform(buttons)),
          child: IgnorePointer(
            ignoring: buttons < .5,
            child: Opacity(opacity: buttons, child: widget.actions),
          ),
        ),
    ];
  }
}

/// 이름표와 그 위에 뜨는 선택 표시입니다. 앉은 사람 쪽에서 똑바로 보입니다.
class _SeatTag extends StatelessWidget {
  const _SeatTag({
    super.key,
    required this.seat,
    required this.layout,
    required this.name,
  });

  final RouletteSeatModel seat;
  final RouletteShowLayout layout;
  final String name;

  @override
  Widget build(BuildContext context) {
    final p = layout.tag(seat.theta);
    final out =
        seat.state == RouletteSeatState.out ||
        seat.state == RouletteSeatState.dead;
    final choice = switch (seat.state) {
      RouletteSeatState.spin => (
        Icons.refresh_rounded,
        rouletteText('돌리기', 'Spin', '转动', '轉動'),
        RouletteShowColors.red,
        Colors.white,
      ),
      RouletteSeatState.shield || RouletteSeatState.blocked => (
        Icons.shield_outlined,
        rouletteText('방패', 'Shield', '护盾', '護盾'),
        RouletteShowColors.cream,
        RouletteShowColors.ink,
      ),
      RouletteSeatState.none => (
        Icons.do_not_disturb_on_outlined,
        rouletteText('안 하기', 'Nothing', '不行动', '不行動'),
        RouletteShowColors.choiceNone,
        Colors.white,
      ),
      _ => null,
    };
    return Positioned(
      left: p.dx - 150,
      top: p.dy - 150,
      width: 300,
      height: 300,
      child: IgnorePointer(
        child: Transform.rotate(
          angle: RouletteShowLayout.readable(seat.theta),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Opacity(
                opacity: out ? .5 : 1,
                child: Container(
                  height: 34,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: const ShapeDecoration(
                    color: RouletteShowColors.pill,
                    shape: StadiumBorder(),
                  ),
                  child: Center(
                    widthFactor: 1,
                    child: Text(
                      name,
                      maxLines: 1,
                      style: RouletteType.body(
                        18,
                        Colors.white,
                        weight: FontWeight.w700,
                        height: 1.2,
                      ),
                    ),
                  ),
                ),
              ),
              if (choice != null)
                Transform.translate(
                  offset: const Offset(0, -RouletteShowSpec.chipGap),
                  child: Transform.scale(
                    scale: Curves.easeOutBack.transform(
                      seat.flip.clamp(0.0, 1.0),
                    ),
                    child: Container(
                      height: 46,
                      padding: const EdgeInsets.fromLTRB(12, 0, 16, 0),
                      decoration: ShapeDecoration(
                        color: choice.$3,
                        shape: const StadiumBorder(),
                        shadows: const [
                          BoxShadow(
                            color: Color(0x59000000),
                            blurRadius: 20,
                            offset: Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(choice.$1, size: 24, color: choice.$4),
                          const SizedBox(width: 7),
                          Text(
                            choice.$2,
                            style: RouletteType.body(
                              19,
                              choice.$4,
                              weight: FontWeight.w700,
                              height: 1.2,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _IntroTitle extends StatelessWidget {
  const _IntroTitle({required this.text, required this.progress});
  final String text;
  final double progress;

  @override
  Widget build(BuildContext context) => Positioned.fill(
    child: Center(
      child: Opacity(
        opacity: math.min(1, progress * 3),
        child: Transform.scale(
          scale: 1.5 - .5 * rouletteSlam(progress),
          child: DecoratedBox(
            decoration: const ShapeDecoration(
              color: RouletteShowColors.pill,
              shape: StadiumBorder(),
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(44, 12, 44, 14),
              child: Text(
                text,
                style: RouletteType.display(64, RouletteShowColors.cream),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _ShowPainter extends CustomPainter {
  _ShowPainter(
    this.w,
    this.layout,
    Listenable repaint,
    this.clock,
    this.still,
    this.backdrop,
    this.pixelRatio,
  ) : super(repaint: repaint);

  final RouletteShowStage w;
  final RouletteShowLayout layout;
  final ValueNotifier<double> clock;
  final bool still;
  final SettledPicture backdrop;
  final double pixelRatio;

  static const _u = RouletteShowSpec.unit;
  RouletteStageModel get m => w.model;
  double get t => still ? 0 : clock.value;

  /// 승리 장면의 카메라가 다가간 정도입니다.
  double get _winZoom {
    if (w.winnerKey == null) return 0;
    if (still) return 1;
    final p =
        ((w.winMs - RouletteShowSpec.winDelay.inMilliseconds) /
                RouletteShowSpec.winMove.inMilliseconds)
            .clamp(0.0, 1.0);
    return Curves.easeInOutCubic.transform(p);
  }

  double get _aim => w.introMs == null ? m.gunAim : _introAim();

  /// 시작 연출의 총구입니다. 세 바퀴를 돌며 느려지다가 불이 켜지는 자리를 따라갑니다.
  double _introAim() {
    final lit = [...m.seats.where((s) => s.state != RouletteSeatState.out)];
    if (lit.length < 2 || w.introLightStep <= 0) return m.gunAim;
    final p = (w.introMs! - w.introLightStart) / w.introLightStep;
    final last = lit.length - 1;
    final target = lit.indexWhere((s) => s.state == RouletteSeatState.target);
    final end = m.gunAim;
    if (target >= 0 || p >= last) return end;
    // 마지막 자리(총구 대상)에서 거꾸로 세어 지금 비추는 자리를 구합니다.
    final step = math.pi * 2 / lit.length;
    if (p >= 0) {
      return end -
          (last - Curves.easeInOut.transform(p % 1) - p.floorToDouble()) * step;
    }
    final q = (w.introMs! / math.max(1, w.introLightStart)).clamp(0.0, 1.0);
    return end - last * step - math.pi * 4 * math.pow(1 - q, 2);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final zoom = _winZoom;
    final winner = m.seats.where((s) => s.key == w.winnerKey).firstOrNull;
    canvas
      ..save()
      ..clipRect(Offset.zero & size)
      ..translate(m.shake.dx, m.shake.dy);
    if (winner != null && zoom > 0) {
      // 승자 자리로 다가갑니다. 승자는 화면 가운데 조금 위에 똑바로 섭니다.
      final focus = layout.seat(winner.theta);
      final scale = 1 + 1.35 * zoom;
      final to = Offset(layout.width / 2, layout.height * .44);
      final at = Offset.lerp(layout.center, to, zoom)!;
      final from = Offset.lerp(layout.center, focus, zoom)!;
      canvas
        ..translate(at.dx, at.dy)
        ..scale(scale)
        ..translate(-from.dx, -from.dy);
    }
    // 화면이 흔들리면 바탕의 바깥쪽이 드러나고, 승리 장면은 바탕을 확대합니다.
    // 둘 다 화면 크기로 남긴 그림으로는 모자라므로 직접 그립니다.
    if (winner == null && m.shake == Offset.zero) {
      backdrop.paint(
        canvas,
        bounds: Offset.zero & size,
        pixelRatio: pixelRatio,
        look: _boardLook(),
        draw: _board,
      );
    } else {
      if (winner != null) backdrop.clear();
      _board(canvas, winner: winner, zoom: zoom);
    }
    for (final s in m.seats) {
      if (s.key != w.winnerKey) _character(canvas, s);
    }
    _gun(canvas, 1 - zoom);
    for (final s in m.seats) {
      if (s.shield > 0) _shield(canvas, s);
      if (s.hitMs != null) _hit(canvas, s);
    }
    if (winner != null) _winner(canvas, winner, zoom);
    canvas.restore();
    if (winner != null) _confetti(canvas, size);
    if (w.introMs != null) _veil(canvas, size);
    final flash = m.flash;
    if (flash != null) {
      canvas.drawRect(
        Offset.zero & size,
        Paint()
          ..color = RouletteShowColors.flash.withValues(
            alpha: .85 * math.pow(1 - flash, 3).toDouble(),
          ),
      );
    }
  }

  //=======================바탕==============================
  /// 캐릭터와 총 아래에 깔리는 판입니다. 그리는 데 쓰는 값은 모두 [_boardLook]에
  /// 넣어야 합니다. 빠뜨리면 값이 바뀌어도 앞서 남긴 그림이 그대로 보입니다.
  void _board(Canvas canvas, {RouletteSeatModel? winner, double zoom = 0}) {
    _floor(canvas);
    if (winner != null) _rays(canvas, layout.seat(winner.theta), zoom);
    _beam(canvas);
    _disc(canvas);
    for (final s in m.seats) {
      if (s.key != w.winnerKey) _pad(canvas, s);
    }
  }

  List<Object?> _boardLook() {
    final beam = (_beamAlpha * 255).round();
    return [
      beam,
      if (beam > 0) _aim,
      m.showCylinder,
      m.discBump,
      for (final s in m.seats)
        (
          s.theta,
          s.characterId,
          s.state == RouletteSeatState.out,
          s.state == RouletteSeatState.dead ? s.hitMs?.clamp(0, 900) : -1,
          _aimed(s),
        ),
    ];
  }

  void _floor(Canvas canvas) {
    final c = layout.center;
    final seats = [...m.seats]
      ..sort((a, b) => _norm(a.theta).compareTo(_norm(b.theta)));
    final far = layout.width * 2;
    if (seats.length < 2) {
      canvas.drawColor(
        seats.isEmpty
            ? RouletteShowColors.zoneOut
            : characterZoneColor(seats.first.characterId),
        BlendMode.src,
      );
      return;
    }
    final edges = <double>[];
    for (var i = 0; i < seats.length; i++) {
      final a = layout.direction(seats[i].theta);
      var b = layout.direction(seats[(i + 1) % seats.length].theta);
      while (b <= a) {
        b += math.pi * 2;
      }
      edges.add((a + b) / 2);
    }
    for (var i = 0; i < seats.length; i++) {
      var from = edges[(i + seats.length - 1) % seats.length];
      final to = edges[i];
      while (from > to) {
        from -= math.pi * 2;
      }
      final path = Path()..moveTo(c.dx, c.dy);
      for (var k = 0; k <= 12; k++) {
        final p = c + Offset.fromDirection(from + (to - from) * k / 12, far);
        path.lineTo(p.dx, p.dy);
      }
      path.close();
      final s = seats[i];
      final out = s.state == RouletteSeatState.out;
      final dying = s.state == RouletteSeatState.dead
          ? ((s.hitMs ?? 900) / 900).clamp(0.0, 1.0)
          : 0.0;
      canvas.drawPath(
        path,
        Paint()
          ..color = out
              ? RouletteShowColors.zoneOut
              : Color.lerp(
                  characterZoneColor(s.characterId),
                  RouletteShowColors.zoneOut,
                  dying,
                )!,
      );
    }
    final line = Paint()
      ..color = RouletteShowColors.cream
      ..strokeWidth = RouletteShowSpec.divider;
    for (final a in edges) {
      canvas.drawLine(c, c + Offset.fromDirection(a, far), line);
    }
  }

  static double _norm(double a) => (a % (math.pi * 2));

  double get _beamAlpha {
    final power = w.winnerKey != null || w.introMs != null
        ? 0.0
        : m.wedgeOpacity.clamp(0.0, 1.0);
    return power <= .01 ? 0 : .42 * power;
  }

  void _beam(Canvas canvas) {
    final alpha = _beamAlpha;
    if (alpha <= 0) return;
    const s = RouletteShowSpec.beamStart * _u,
        e = RouletteShowSpec.beamEnd * _u;
    const a = RouletteShowSpec.beamStartHalf * _u;
    const b = RouletteShowSpec.beamEndHalf * _u;
    canvas
      ..save()
      ..translate(layout.center.dx, layout.center.dy)
      ..rotate(_aim)
      ..drawPath(
        Path()..addPolygon(const [
          Offset(s, -a),
          Offset(e, -b),
          Offset(e, b),
          Offset(s, a),
        ], true),
        Paint()..color = RouletteShowColors.beam.withValues(alpha: alpha),
      )
      ..restore();
  }

  void _disc(Canvas canvas) {
    if (!m.showCylinder && w.winnerKey == null) return;
    final c = layout.center;
    final k = m.discBump;
    canvas
      ..drawCircle(
        c + const Offset(10, 8),
        RouletteShowSpec.discOuter * _u * k,
        Paint()
          ..color = const Color(0x4D000000)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
      )
      ..drawCircle(
        c,
        RouletteShowSpec.discOuter * _u * k,
        Paint()..color = RouletteShowColors.ink,
      )
      ..drawCircle(
        c,
        RouletteShowSpec.discInner * _u * k,
        Paint()..color = RouletteShowColors.discFace,
      )
      ..drawCircle(
        c,
        RouletteShowSpec.discLine * _u * k,
        Paint()
          ..color = RouletteShowColors.ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3,
      );
    final tick = Paint()
      ..color = RouletteShowColors.ink
      ..strokeWidth = 2.2;
    for (var i = 0; i < 48; i++) {
      final d = Offset.fromDirection(i / 48 * math.pi * 2);
      final half = (i % 4 == 0 ? .1 : .05) * _u;
      final at = RouletteShowSpec.tick * _u * k;
      canvas.drawLine(c + d * (at - half), c + d * (at + half), tick);
    }
  }

  //=======================총==============================
  void _gun(Canvas canvas, double show) {
    final gun = CharacterTopArt.instance.image(_gunAsset);
    final base = CharacterTopArt.instance.image(_baseAsset);
    if (gun == null || base == null || show <= 0) return;
    final flash = m.flash;
    final kick = flash == null ? 0.0 : math.exp(-flash * 4);
    final breathe = w.introMs == null ? math.sin(t * 1.4) * .004 : 0.0;
    final paint = Paint()..filterQuality = FilterQuality.medium;
    canvas
      ..save()
      ..translate(layout.center.dx, layout.center.dy)
      ..scale(show);
    const b = RouletteShowSpec.baseImageUnits * _u * RouletteShowSpec.baseScale;
    canvas.drawImageRect(
      base,
      Offset.zero & Size(base.width.toDouble(), base.height.toDouble()),
      Rect.fromCenter(center: Offset.zero, width: b, height: b),
      paint,
    );
    const len = RouletteShowSpec.gunImageUnits * _u * RouletteShowSpec.gunScale;
    final g = Rect.fromCenter(
      center: Offset(-kick * .5 * _u, 0),
      width: len * (1 + breathe),
      height: len / 2 * (1 + breathe),
    );
    final src = Offset.zero & Size(gun.width.toDouble(), gun.height.toDouble());
    // 빛은 항상 왼쪽 위에서 오므로 그림자는 총을 돌려도 같은 쪽으로 집니다.
    canvas
      ..save()
      ..translate(26, 20)
      ..rotate(_aim)
      ..drawImageRect(
        gun,
        src,
        g,
        Paint()
          ..colorFilter = const ColorFilter.mode(
            Color(0x2E3A1E10),
            BlendMode.srcIn,
          ),
      )
      ..restore()
      ..rotate(_aim)
      ..drawImageRect(gun, src, g, paint);
    if (flash != null && flash < .5) {
      final k = flash / .5;
      const at = Offset(RouletteShowSpec.muzzle * _u * 1.06, 0);
      final r = (1.2 + 1.7 * k) * _u * .5;
      canvas.drawCircle(
        at,
        r,
        Paint()
          ..shader = RadialGradient(
            colors: [
              Colors.white.withValues(alpha: 1 - k),
              RouletteShowColors.flame.withValues(alpha: .85 * (1 - k)),
              RouletteShowColors.flame.withValues(alpha: 0),
            ],
            stops: const [0, .4, 1],
          ).createShader(Rect.fromCircle(center: at, radius: r)),
      );
    }
    canvas.restore();
  }

  //=======================자리==============================
  double _phase(String key) => (key.hashCode % 1000) / 1000 * math.pi * 2;

  bool _blink(String key) {
    final s = _phase(key);
    final cycle = 2.6 + (s % 1.7);
    return (t + s) % cycle < .13;
  }

  bool _aimed(RouletteSeatModel s) =>
      s.state != RouletteSeatState.dead &&
      s.state != RouletteSeatState.out &&
      w.introMs == null &&
      w.winnerKey == null &&
      m.wedgeOpacity > .4 &&
      _near(_aim, layout.direction(s.theta));

  /// 총에 맞아 쓰러지는 정도(0 → 1)입니다.
  double _knocked(RouletteSeatModel s) => s.state == RouletteSeatState.dead
      ? ((s.hitMs ?? 0) / 520).clamp(0.0, 1.0)
      : 1;

  double _fall(RouletteSeatModel s) =>
      s.state == RouletteSeatState.dead || s.state == RouletteSeatState.out
      ? Curves.easeOutCubic.transform(_knocked(s))
      : 0;

  Offset _foot(RouletteSeatModel s) =>
      layout.seat(s.theta) +
      Offset.fromDirection(layout.direction(s.theta)) *
          ((_fall(s) * .55 - RouletteShowSpec.footInset) * _u);

  /// 자리 원판과 캐릭터 그림자입니다.
  void _pad(Canvas canvas, RouletteSeatModel s) {
    final at = layout.seat(s.theta);
    final dir = layout.direction(s.theta);
    final aimed = _aimed(s);
    canvas
      ..drawCircle(
        at,
        RouletteShowSpec.pad * _u,
        Paint()..color = RouletteShowColors.ink.withValues(alpha: .92),
      )
      ..drawCircle(
        at,
        (RouletteShowSpec.padRingIn + RouletteShowSpec.padRingOut) / 2 * _u,
        Paint()
          ..color = aimed
              ? RouletteShowColors.targetRing
              : RouletteShowColors.cream.withValues(
                  alpha: s.state == RouletteSeatState.out ? .3 : .9,
                )
          ..style = PaintingStyle.stroke
          ..strokeWidth = aimed
              ? 6
              : (RouletteShowSpec.padRingOut - RouletteShowSpec.padRingIn) * _u,
      );
    _shadow(canvas, _foot(s) + Offset.fromDirection(dir, 1.05 * _u), dir);
  }

  void _character(Canvas canvas, RouletteSeatModel s) {
    final dir = layout.direction(s.theta);
    final dead = s.state == RouletteSeatState.dead;
    final gone = s.state == RouletteSeatState.out;
    final aimed = _aimed(s);
    final knocked = _knocked(s);
    final fall = _fall(s);
    final foot = _foot(s);
    final swing = _phase(s.key);
    final fear = aimed ? math.sin(t * 34) * .018 : 0.0;
    final flinch = dead && knocked < 1
        ? math.sin(knocked * math.pi) * .16
        : 0.0;
    CharacterTopArt.instance.paint(
      canvas,
      characterId: s.characterId,
      foot: foot,
      unit: _u,
      up: dir,
      lean:
          fear +
          (fall > 0
              ? fall * (swing > math.pi ? .5 : -.5)
              : math.sin(t * 1.5 + swing) * .035),
      stretch:
          -flinch +
          (fall > 0 ? 0 : math.sin(t * 2.4 + swing) * .012) -
          (aimed ? .05 : 0),
      tied: !dead && !gone,
      blink: dead || gone || _blink(s.key),
      gray: gone ? 1 : (dead ? knocked : 0),
      scale: .96,
    );
    if (dead || gone) {
      _stars(canvas, foot + Offset.fromDirection(dir, 2.1 * _u), swing);
    }
  }

  static bool _near(double a, double b) {
    final d = (a - b) % (math.pi * 2);
    return math.min(d, math.pi * 2 - d) < .16;
  }

  void _shadow(Canvas canvas, Offset at, double dir) {
    canvas
      ..save()
      ..translate(at.dx + .34 * _u, at.dy + .26 * _u)
      ..rotate(dir)
      ..drawOval(
        Rect.fromCenter(center: Offset.zero, width: 2.3 * _u, height: 1.5 * _u),
        Paint()
          ..color = const Color(0x38100A1E)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9),
      )
      ..restore();
  }

  /// 탈락한 캐릭터 머리 위를 도는 별입니다.
  void _stars(Canvas canvas, Offset at, double seed) {
    final paint = Paint()..color = RouletteShowColors.targetRing;
    for (var i = 0; i < 4; i++) {
      final a = t * 2.2 + seed + i * math.pi / 2;
      final p = at + Offset(math.cos(a) * .62 * _u, math.sin(a) * .34 * _u);
      canvas.drawPath(_star(p, .15 * _u, a), paint);
    }
  }

  static Path _star(Offset c, double r, double turn) => Path()
    ..addPolygon([
      for (var i = 0; i < 10; i++)
        c + Offset.fromDirection(turn + i * math.pi / 5, i.isOdd ? r * .5 : r),
    ], true);

  //=======================방패·피격==============================
  void _shield(Canvas canvas, RouletteSeatModel s) {
    final dir = layout.direction(s.theta);
    final hit = s.shieldHit ? ((s.hitMs ?? 0) / 420).clamp(0.0, 1.0) : 1.0;
    final push = s.shieldHit ? math.sin(hit * math.pi) * .3 : 0.0;
    final at =
        layout.seat(s.theta) -
        Offset.fromDirection(dir) *
            ((RouletteShowSpec.shieldInset - push) * _u);
    final k = Curves.easeOutBack.transform(s.shield.clamp(0.0, 1.0)) * .92 * _u;
    if (k <= 0) return;
    final turn = layout.shieldTurn(s.theta);
    Path crest(double q) {
      final p = Path()
        ..moveTo(0, 1.12)
        ..cubicTo(-.8, .66, -1.0, .1, -.98, -.78)
        ..quadraticBezierTo(-.45, -.8, 0, -1.04)
        ..quadraticBezierTo(.45, -.8, .98, -.78)
        ..cubicTo(1.0, .1, .8, .66, 0, 1.12)
        ..close();
      return p.transform((Matrix4.diagonal3Values(q, q, 1)).storage);
    }

    void place(Offset shift) => canvas
      ..save()
      ..translate(at.dx + shift.dx * k, at.dy + shift.dy * k)
      ..rotate(turn)
      ..scale(k, k * .78);

    // 빛은 항상 왼쪽 위에서 오므로 그림자는 자리와 상관없이 같은 쪽으로 집니다.
    place(const Offset(.1, .11));
    canvas
      ..drawPath(crest(1.02), Paint()..color = const Color(0x4D000000))
      ..restore();
    place(Offset.zero);
    canvas
      ..drawPath(crest(1), Paint()..color = RouletteShowColors.cream)
      ..drawPath(crest(.84), Paint()..color = RouletteShowColors.ink)
      ..drawPath(
        _star(const Offset(0, -.06), .44, -math.pi / 2),
        Paint()..color = RouletteShowColors.shieldGold,
      )
      ..restore();
  }

  void _hit(Canvas canvas, RouletteSeatModel s) {
    final ms = s.hitMs!;
    final p = ms / 1500;
    if (p >= 1) return;
    final dir = layout.direction(s.theta);
    final out = Offset.fromDirection(dir);
    final blocked = s.shieldHit;
    final at = layout.seat(s.theta) - out * ((blocked ? 1.6 : .6) * _u);
    final rnd = math.Random(s.key.hashCode);
    double r(double a, double b) => a + rnd.nextDouble() * (b - a);
    final sec = ms / 1000;
    if (!blocked) {
      for (var i = 0; i < 9; i++) {
        final v = Offset(r(-1, 1), r(-1, 1)) + out * r(.5, 2);
        final life = r(.5, 1.0);
        final q = sec / life;
        if (q >= 1) continue;
        canvas.drawCircle(
          at + v * (sec * _u),
          (.25 + r(.45, .95) * q) * _u,
          Paint()
            ..color = RouletteShowColors.puff.withValues(alpha: .5 * (1 - q))
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
        );
      }
      // 끊어진 밧줄 조각입니다.
      for (var i = 0; i < 14; i++) {
        final a = i / 14 * math.pi * 2;
        final v = Offset(math.cos(a), math.sin(a)) * r(1.5, 3.6);
        final life = r(1.1, 1.5);
        final q = sec / life;
        final spin = r(-9, 9), len = r(.12, .3);
        if (q >= 1) continue;
        final c = at + v * (sec * _u);
        final d = Offset.fromDirection(a + spin * sec, len * _u);
        canvas.drawLine(
          c - d,
          c + d,
          Paint()
            ..color =
                (i % 3 == 0
                        ? RouletteShowColors.ropeDark
                        : RouletteShowColors.rope)
                    .withValues(alpha: 1 - q * q)
            ..strokeWidth = 6
            ..strokeCap = StrokeCap.round,
        );
      }
    }
    for (var i = 0; i < (blocked ? 30 : 14); i++) {
      final v = blocked
          ? out * -r(1, 6) + Offset(r(-3.4, 3.4), r(-3.4, 3.4))
          : out * r(-1, 4) + Offset(r(-3, 3), r(-3, 3));
      final life = r(.35, .85);
      final q = sec / life;
      final size = r(.03, .08);
      if (q >= 1) continue;
      canvas.drawCircle(
        at + v * (sec * _u),
        size * _u * (1 - .6 * q),
        Paint()
          ..color =
              (blocked && i % 3 != 0
                      ? RouletteShowColors.targetRing
                      : Colors.white)
                  .withValues(alpha: 1 - q),
      );
    }
  }

  //=======================승리==============================
  void _rays(Canvas canvas, Offset at, double show) {
    if (show <= 0) return;
    const r = 7.5 * _u;
    final rect = Rect.fromCircle(center: at, radius: r);
    final path = Path();
    for (var i = 0; i < 14; i++) {
      path
        ..moveTo(at.dx, at.dy)
        ..arcTo(rect, t * .16 + i / 14 * math.pi * 2, math.pi / 14, false)
        ..close();
    }
    canvas.drawPath(
      path,
      Paint()
        ..shader = RadialGradient(
          colors: [
            RouletteShowColors.gold.withValues(alpha: .6 * show),
            RouletteShowColors.gold.withValues(alpha: .38 * show),
            RouletteShowColors.gold.withValues(alpha: 0),
          ],
          stops: const [0, .45, 1],
        ).createShader(rect),
    );
  }

  void _winner(Canvas canvas, RouletteSeatModel s, double zoom) {
    final at = layout.seat(s.theta);
    final dir = layout.direction(s.theta);
    canvas.drawCircle(
      at,
      RouletteShowSpec.pad * _u,
      Paint()..color = RouletteShowColors.ink.withValues(alpha: .6),
    );
    // 자리 방향으로 누워 있던 캐릭터가 화면을 보고 똑바로 섭니다.
    var turn = -math.pi / 2 - dir;
    if (turn < -math.pi) turn += math.pi * 2;
    final up = dir + turn * zoom;
    final out = Offset.fromDirection(up);
    final beat = math.max(0.0, w.winMs / 1000 - .2) % 1.05 / .62;
    final air = still || beat >= 1 ? 0.0 : 4 * beat * (1 - beat);
    final land = beat > 1 && beat < 1.35
        ? math.sin((beat - 1) / .35 * math.pi)
        : 0.0;
    final foot = at - out * (.8 * _u);
    _shadow(canvas, foot + const Offset(-.3, -.1) * _u, 0);
    CharacterTopArt.instance.paint(
      canvas,
      characterId: s.characterId,
      foot: foot + out * (air * .45 * _u),
      unit: _u,
      up: up,
      lean: math.sin(t * 2.4) * .04,
      stretch: air * .05 - land * .1,
      blink: _blink(s.key),
    );
  }

  void _confetti(Canvas canvas, Size size) {
    if (w.winMs < 250) return;
    final rnd = math.Random(7);
    final sec = w.winMs / 1000;
    for (var i = 0; i < 90; i++) {
      final x = rnd.nextDouble(), p = rnd.nextDouble();
      final v = .16 + rnd.nextDouble() * .12, a = rnd.nextDouble() * 6;
      final turn = 2 + rnd.nextDouble() * 4;
      final q = still ? p : (sec * v + p) % 1;
      if (!still && sec * v < 1 - p && q >= p) {
        if (sec * v < .02) continue;
      }
      canvas
        ..save()
        ..translate(
          x * size.width + math.sin(sec * 1.3 + a) * 18,
          q * (size.height + 60) - 30,
        )
        ..rotate(sec * turn + a)
        ..scale(1, math.cos(sec * turn * .7 + a).abs() * .8 + .2)
        ..drawRect(
          const Rect.fromLTWH(-6, -9, 12, 18),
          Paint()
            ..color = RouletteShowColors
                .confetti[i % RouletteShowColors.confetti.length],
        )
        ..restore();
    }
  }

  //=======================시작 연출의 어둠==============================
  void _veil(Canvas canvas, Size size) {
    final ms = w.introMs!;
    final lifted = m.banner == null ? 0.0 : m.bannerProgress.clamp(0.0, 1.0);
    final dark = .975 * (1 - lifted);
    if (dark <= .01) return;
    canvas
      ..saveLayer(Offset.zero & size, Paint())
      ..drawRect(
        Offset.zero & size,
        Paint()..color = RouletteShowColors.veil.withValues(alpha: dark),
      );
    void hole(Offset c, double r, double a) {
      if (a <= 0) return;
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..blendMode = BlendMode.dstOut
          ..shader = RadialGradient(
            colors: [
              Colors.black.withValues(alpha: a),
              Colors.black.withValues(alpha: a * .82),
              Colors.black.withValues(alpha: 0),
            ],
            stops: const [0, .55, 1],
          ).createShader(Rect.fromCircle(center: c, radius: r)),
      );
    }

    final c = layout.center;
    final on = ((ms - 250) / 500).clamp(0.0, 1.0);
    final buzz = ms > 620 && ms < 950 && math.sin(ms * .07) > .2 ? .45 : 1.0;
    hole(c, 3.7 * _u, on * buzz);
    final beam = ((ms - w.introLightStart + 300) / 500).clamp(0.0, 1.0);
    if (beam > 0) {
      final r = 9.5 * _u;
      canvas
        ..save()
        ..clipPath(
          Path()
            ..moveTo(c.dx, c.dy)
            ..arcTo(Rect.fromCircle(center: c, radius: r), _aim - .2, .4, false)
            ..close(),
        );
      hole(c, r, beam * .9);
      canvas.restore();
    }
    for (final s in m.seats) {
      if (s.dim || s.state == RouletteSeatState.out) continue;
      final p =
          layout.seat(s.theta) +
          Offset.fromDirection(layout.direction(s.theta), .5 * _u);
      hole(p, 2.3 * _u, .9 * s.glow.clamp(0.0, 1.0));
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ShowPainter old) => true;
}
