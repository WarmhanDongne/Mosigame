import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:game_kit/core/constants/room_character_skin.dart';
import 'package:project00/platform/theme/special_day_theme.dart';
import 'package:project00/platform/theme/seasonal_theme_art.dart';

typedef SpecialDayThemeRenderer =
    Widget Function(
      BuildContext context,
      SpecialDayThemeData theme,
      Widget child,
    );

/// 화면 구성이 크게 다른 특별일만 별도 파일에서 등록하는 확장 지점입니다.
/// `palette` 설정은 이 레지스트리를 거치지 않고 기존 화면을 그대로 씁니다.
abstract final class SpecialDayThemeRendererRegistry {
  static final Map<String, SpecialDayThemeRenderer> _builders = {};

  static void register(String id, SpecialDayThemeRenderer builder) {
    final key = id.trim();
    if (key.isEmpty || key == 'palette') return;
    _builders[key] = builder;
  }

  static Widget? build(
    BuildContext context,
    SpecialDayThemeData theme,
    Widget child,
  ) => _builders[theme.rendererId]?.call(context, theme, child);
}

/// 현재 특별일 설정을 앱 하위 화면에서 읽는 공용 경계입니다.
///
/// 활성 행사 ID를 방 캐릭터 스킨으로도 함께 내려보내므로, 서버 행사 일정으로 정해진
/// 테마가 바뀌면 로비의 캐릭터 그림도 같이 바뀝니다. 이 경계를 `none`으로 다시 두는
/// 화면(게임 등)에서는 기본 캐릭터 그림으로 돌아갑니다.
class SpecialDayThemeScope extends StatelessWidget {
  const SpecialDayThemeScope({
    super.key,
    required this.data,
    required this.child,
  });

  final SpecialDayThemeData data;
  final Widget child;

  static SpecialDayThemeData of(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<_SpecialDayThemeInherited>()
          ?.data ??
      SpecialDayThemeData.none;

  @override
  Widget build(BuildContext context) => _SpecialDayThemeInherited(
    data: data,
    child: RoomCharacterSkinScope(
      skin: data.enabled && data.id.isNotEmpty ? data.id : null,
      child: child,
    ),
  );
}

class _SpecialDayThemeInherited extends InheritedWidget {
  const _SpecialDayThemeInherited({required this.data, required super.child});

  final SpecialDayThemeData data;

  @override
  bool updateShouldNotify(_SpecialDayThemeInherited oldWidget) =>
      data != oldWidget.data;
}

/// Firestore에 이미지 URL이 설정된 경우에만 장식 레이어를 그립니다.
///
/// URL이 없으면 기존 화면과 동일한 위젯 트리를 반환하므로, 특별일 디자인을
/// 나중에 받아도 기존 화면의 레이아웃·입력·게임 흐름에는 영향이 없습니다.
class SpecialDayThemeOverlay extends StatelessWidget {
  const SpecialDayThemeOverlay({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = SpecialDayThemeScope.of(context);
    final renderer = SpecialDayThemeRendererRegistry.build(
      context,
      theme,
      child,
    );
    if (renderer != null) return renderer;
    if (!theme.hasDecoration) return child;
    return Stack(
      fit: StackFit.expand,
      children: [
        child,
        IgnorePointer(
          child: Image.network(
            theme.decorationImageUrl!,
            fit: BoxFit.cover,
            opacity: AlwaysStoppedAnimation(theme.decorationOpacity),
            errorBuilder: (context, error, stackTrace) =>
                const SizedBox.shrink(),
          ),
        ),
      ],
    );
  }
}

/// 시즌 시안의 원본 배경 사진을 플랫폼 화면 뒤에 배치합니다.
/// 게임 패키지의 화면에는 사용하지 않습니다.
class SeasonalScene extends StatelessWidget {
  const SeasonalScene({
    super.key,
    required this.scene,
    required this.child,
    this.phone = false,
  });

  final String scene;
  final Widget child;
  final bool phone;

  @override
  Widget build(BuildContext context) {
    final theme = SpecialDayThemeScope.of(context);
    final asset = theme.enabled
        ? SeasonalThemeArt.asset(theme.id, scene)
        : null;
    if (asset == null) return child;
    return LayoutBuilder(
      builder: (context, constraints) => Stack(
        fit: StackFit.expand,
        children: [
          ColoredBox(color: SeasonalThemeArt.baseColors[theme.id]!),
          if (scene == 'lobby' && theme.id == 'halloween')
            Positioned(
              top: 0,
              left: (phone ? -40 / 844 : -76 / 800) * constraints.maxHeight,
              width: (phone ? 1511 / 844 : 1432 / 800) * constraints.maxHeight,
              height: constraints.maxHeight,
              child: Image.asset(asset, fit: BoxFit.fill),
            )
          else if (scene == 'lobby' && phone)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: constraints.maxHeight * .64,
              child: ShaderMask(
                shaderCallback: (bounds) => const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.transparent, Colors.black, Colors.black],
                  stops: [0, .34, 1],
                ).createShader(bounds),
                blendMode: BlendMode.dstIn,
                child: Image.asset(
                  asset,
                  fit: BoxFit.cover,
                  alignment: theme.id == 'new-year'
                      ? const Alignment(.48, 1)
                      : Alignment.bottomCenter,
                ),
              ),
            )
          else
            Positioned.fill(child: Image.asset(asset, fit: BoxFit.cover)),
          if (scene == 'seat')
            Positioned.fill(
              child: ColoredBox(
                color: Colors.black.withValues(
                  alpha: SeasonalThemeArt.seatScrimOpacity,
                ),
              ),
            ),
          Positioned.fill(child: _SeasonalMotion(themeId: theme.id)),
          child,
          if (scene == 'lobby' || scene == 'detail' || scene == 'waiting')
            Positioned.fill(
              child: SeasonalStringLights.production(themeId: theme.id),
            ),
        ],
      ),
    );
  }
}

/// 계절 배경 상단 전구의 모션 방식입니다.
///
/// [current]는 운영 화면의 기존 움직임을 보존하고, 나머지 세 값은 사용자가
/// 운영안을 선택하기 전에 같은 실제 전구 페인터로 비교하는 프로토타입입니다.
enum SeasonalLightMotion { current, gentlePulse, travelingWave, festiveSparkle }

/// [SeasonalScene]이 실제로 사용하는 상단 전구 레이어입니다.
///
/// Preview도 이 위젯을 그대로 사용하므로 전구 수·색·선·reduced motion 처리가
/// 운영 로비와 달라지지 않습니다.
class SeasonalStringLights extends StatelessWidget {
  const SeasonalStringLights({
    super.key,
    required this.themeId,
    this.motion = SeasonalLightMotion.current,
  });

  /// 실제 시즌 화면은 크리스마스에서 사용자가 선택한 3안 스파클을 사용하고,
  /// 다른 시즌은 기존 움직임을 유지합니다.
  const SeasonalStringLights.production({super.key, required this.themeId})
    : motion = themeId == 'christmas'
          ? SeasonalLightMotion.festiveSparkle
          : SeasonalLightMotion.current;

  final String themeId;
  final SeasonalLightMotion motion;

  @override
  Widget build(BuildContext context) => _SeasonalMotion(
    themeId: themeId,
    showLights: true,
    onlyLights: true,
    lightMotion: motion,
  );
}

/// 상점 시안에 포함된 매대 자체를 배경으로 사용합니다. 할로윈·새해의
/// 불이 켜지는 구간은 공용 상점 타임라인의 5~45%를 따릅니다.
class SeasonalStoreCanvas extends StatelessWidget {
  const SeasonalStoreCanvas({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final aspect = constraints.maxWidth / constraints.maxHeight;
      return ClipRect(
        child: FittedBox(
          fit: aspect < SeasonalThemeArt.storeNarrowAspectRatio
              ? BoxFit.contain
              : BoxFit.cover,
          child: SizedBox.fromSize(
            size: SeasonalThemeArt.storeCanvasSize,
            child: child,
          ),
        ),
      );
    },
  );
}

class SeasonalStoreBackdrop extends StatefulWidget {
  const SeasonalStoreBackdrop({super.key});

  @override
  State<SeasonalStoreBackdrop> createState() => _SeasonalStoreBackdropState();
}

class _SeasonalStoreBackdropState extends State<SeasonalStoreBackdrop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: SeasonalThemeArt.storeIntroDuration,
  )..forward();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final id = SpecialDayThemeScope.of(context).id;
    final layout = SeasonalThemeArt.storeLayouts[id];
    final onImage = SeasonalThemeArt.asset(id, 'store');
    if (onImage == null || layout == null) return const SizedBox.expand();
    final offImage = SeasonalThemeArt.storeOffImages[id];
    return LayoutBuilder(
      builder: (context, _) {
        Widget stage(String path) => Stack(
          fit: StackFit.expand,
          children: [
            ImageFiltered(
              imageFilter: ui.ImageFilter.blur(
                sigmaX: SeasonalThemeArt.storeNarrowBackdropBlur,
                sigmaY: SeasonalThemeArt.storeNarrowBackdropBlur,
              ),
              child: Image.asset(path, fit: BoxFit.cover),
            ),
            SeasonalStoreCanvas(
              child: ShaderMask(
                blendMode: BlendMode.dstIn,
                shaderCallback: (bounds) => const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    Colors.white,
                    Colors.white,
                    Colors.transparent,
                  ],
                  stops: [
                    0,
                    SeasonalThemeArt.storeEdgeFadeFraction,
                    1 - SeasonalThemeArt.storeEdgeFadeFraction,
                    1,
                  ],
                ).createShader(bounds),
                child: Stack(
                  children: [
                    Positioned.fromRect(
                      rect: layout.backgroundRect,
                      child: Image.asset(path, fit: BoxFit.fill),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
        final background =
            offImage == null || MediaQuery.disableAnimationsOf(context)
            ? stage(onImage)
            : AnimatedBuilder(
                animation: _controller,
                builder: (context, _) {
                  final visible = const Interval(
                    SeasonalThemeArt.storeImageFadeStart,
                    SeasonalThemeArt.storeImageFadeEnd,
                    curve: Curves.easeInOut,
                  ).transform(_controller.value);
                  return Stack(
                    fit: StackFit.expand,
                    children: [
                      stage(offImage),
                      Opacity(opacity: visible, child: stage(onImage)),
                    ],
                  );
                },
              );
        return Stack(
          fit: StackFit.expand,
          children: [
            background,
            if (id == 'christmas' || id == 'halloween')
              Positioned.fill(
                child: _SeasonalMotion(
                  key: const ValueKey('seasonal-store-motion'),
                  themeId: id,
                ),
              ),
          ],
        );
      },
    );
  }
}

/// 상품·버튼은 매대가 켜지는 동안 35~85% 구간에 빠르게 나타납니다.
class SeasonalStoreReveal extends StatefulWidget {
  const SeasonalStoreReveal({super.key, required this.child});

  final Widget child;

  @override
  State<SeasonalStoreReveal> createState() => _SeasonalStoreRevealState();
}

class _SeasonalStoreRevealState extends State<SeasonalStoreReveal>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: SeasonalThemeArt.storeIntroDuration,
  )..forward();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return widget.child;
    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (context, child) => IgnorePointer(
        ignoring: _controller.value < SeasonalThemeArt.storeUiFadeEnd,
        child: Opacity(
          opacity: const Interval(
            SeasonalThemeArt.storeUiFadeStart,
            SeasonalThemeArt.storeUiFadeEnd,
            curve: Curves.easeInOut,
          ).transform(_controller.value),
          child: child,
        ),
      ),
    );
  }
}

/// 원본 시안의 눈·박쥐·불꽃 움직임을 배경과 분리한 입력 무시 레이어입니다.
class _SeasonalMotion extends StatefulWidget {
  const _SeasonalMotion({
    super.key,
    required this.themeId,
    this.showLights = false,
    this.onlyLights = false,
    this.lightMotion = SeasonalLightMotion.current,
  });
  final String themeId;
  final bool showLights;
  final bool onlyLights;
  final SeasonalLightMotion lightMotion;

  @override
  State<_SeasonalMotion> createState() => _SeasonalMotionState();
}

class _SeasonalMotionState extends State<_SeasonalMotion>
    with SingleTickerProviderStateMixin {
  final math.Random _random = math.Random();
  late _BatFlight _batFlight = _BatFlight.random(_random);
  double _previousProgress = 0;

  Duration get _duration => widget.themeId == 'halloween' && !widget.onlyLights
      ? SeasonalThemeArt.batFlockFlightDuration
      : SeasonalThemeArt.lightMotionDuration;

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: _duration,
  )..addListener(_onTick);

  void _onTick() {
    final current = _controller.value;
    if (widget.themeId == 'halloween' &&
        !widget.onlyLights &&
        current < _previousProgress) {
      _batFlight = _BatFlight.random(_random);
    }
    _previousProgress = current;
  }

  @override
  void didUpdateWidget(covariant _SeasonalMotion oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.themeId == widget.themeId &&
        oldWidget.onlyLights == widget.onlyLights) {
      return;
    }
    final wasAnimating = _controller.isAnimating;
    _controller.stop();
    _controller.duration = _duration;
    _controller.reset();
    _previousProgress = 0;
    _batFlight = _BatFlight.random(_random);
    if (wasAnimating) _controller.repeat();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: AnimatedBuilder(
      animation: _controller,
      builder: (context, _) => RepaintBoundary(
        child: CustomPaint(
          painter: _SeasonalMotionPainter(
            widget.themeId,
            _controller.value,
            widget.showLights,
            widget.onlyLights,
            widget.lightMotion,
            _batFlight,
          ),
        ),
      ),
    ),
  );
}

class _BatFlight {
  const _BatFlight(this.movingRight, this.startHeight, this.endHeight);

  factory _BatFlight.random(math.Random random) => _BatFlight(
    random.nextBool(),
    SeasonalThemeArt.batFlockStartHeightMin +
        random.nextDouble() * SeasonalThemeArt.batFlockStartHeightRange,
    SeasonalThemeArt.batFlockEndHeightMin +
        random.nextDouble() * SeasonalThemeArt.batFlockEndHeightRange,
  );

  final bool movingRight;
  final double startHeight;
  final double endHeight;
}

class _SeasonalMotionPainter extends CustomPainter {
  const _SeasonalMotionPainter(
    this.themeId,
    this.progress,
    this.showLights,
    this.onlyLights,
    this.lightMotion,
    this.batFlight,
  );
  final String themeId;
  final double progress;
  final bool showLights;
  final bool onlyLights;
  final SeasonalLightMotion lightMotion;
  final _BatFlight batFlight;

  @override
  void paint(Canvas canvas, Size size) {
    if (!onlyLights) {
      if (themeId == 'christmas') _snow(canvas, size);
      if (themeId == 'halloween') _bats(canvas, size);
      if (themeId == 'new-year') _fireworks(canvas, size);
    }
    if (showLights) _lights(canvas, size);
  }

  void _lights(Canvas canvas, Size size) {
    final colors = SeasonalThemeArt.lightColors[themeId]!;
    final density = size.width < 600
        ? SeasonalThemeArt.lightBulbDensityPhone
        : SeasonalThemeArt.lightBulbDensityTablet;
    final count = (size.width / density).floor().clamp(
      SeasonalThemeArt.lightBulbMinCount,
      SeasonalThemeArt.lightBulbMaxCount,
    );
    final cable = Paint()
      ..color = SeasonalThemeArt.lightCableColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = SeasonalThemeArt.lightCableWidth;
    final line = Path()..moveTo(0, SeasonalThemeArt.lightCableTop);
    for (var index = 0; index <= count; index++) {
      final x = size.width * index / count;
      final y =
          SeasonalThemeArt.lightCableTop +
          math.sin(index * math.pi / count) * SeasonalThemeArt.lightCableSag;
      line.lineTo(x, y);
    }
    canvas.drawPath(line, cable);
    for (var index = 0; index < count; index++) {
      final x = size.width * (index + .5) / count;
      final y =
          SeasonalThemeArt.lightCableTop +
          1 +
          math.sin((index + .5) * math.pi / count) *
              SeasonalThemeArt.lightCableSag;
      final color = colors[index % colors.length];
      final flicker = _lightIntensity(index, count);
      canvas.drawCircle(
        Offset(x, y + 6),
        lightMotion == SeasonalLightMotion.current
            ? SeasonalThemeArt.lightGlowRadius
            : SeasonalThemeArt.lightGlowRadius * (.8 + flicker * .4),
        Paint()
          ..color = color.withValues(
            alpha: SeasonalThemeArt.lightGlowAlpha * flicker,
          ),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(x, y + 5),
            width: SeasonalThemeArt.lightBulbWidth,
            height: SeasonalThemeArt.lightBulbHeight,
          ),
          const Radius.circular(SeasonalThemeArt.lightBulbRadius),
        ),
        Paint()..color = color.withValues(alpha: flicker),
      );
    }
  }

  double _lightIntensity(int index, int count) {
    switch (lightMotion) {
      case SeasonalLightMotion.current:
        return .75 + .25 * math.sin(progress * math.pi * 6 + index);
      case SeasonalLightMotion.gentlePulse:
        final pulse = math.sin(progress * math.pi * 8 + index * math.pi / 9);
        return .7 + .3 * (.5 + .5 * pulse);
      case SeasonalLightMotion.travelingWave:
        final bulb = index / count;
        final wave = .5 + .5 * math.cos((bulb - progress * 2) * math.pi * 2);
        return .42 + .58 * math.pow(wave, 4).toDouble();
      case SeasonalLightMotion.festiveSparkle:
        final seededPhase = ((index * 37) % 17) / 17;
        final sparkle =
            .5 + .5 * math.sin((progress * 10 + seededPhase) * math.pi * 2);
        final glint = math.pow(sparkle, 8).toDouble();
        return .5 + .5 * glint;
    }
  }

  void _snow(Canvas canvas, Size size) {
    for (var index = 0; index < 42; index++) {
      final start = ((index * 73) % 101) / 101;
      final speed = 8 + ((index * 17) % 80) / 10;
      final phase = ((progress * 16 / speed) + ((index * 31) % 97) / 97) % 1;
      final x =
          size.width * start +
          math.sin(phase * math.pi * 2 + index) * (8 + index % 19);
      final y = (phase * 1.18 - .09) * size.height;
      final radius = 1.5 + index % 4;
      final alpha = .45 + (index % 6) * .085;
      canvas.drawCircle(
        Offset(x, y),
        radius,
        Paint()..color = SeasonalThemeArt.snowColor.withValues(alpha: alpha),
      );
    }
  }

  void _bats(Canvas canvas, Size size) {
    final paint = Paint()..color = SeasonalThemeArt.batColor;
    final leftToRightX =
        (SeasonalThemeArt.batFlockEntryFraction +
            progress * SeasonalThemeArt.batFlockTravelFraction) *
        size.width;
    final leaderX = batFlight.movingRight
        ? leftToRightX
        : size.width - leftToRightX;
    final leaderY =
        ui.lerpDouble(batFlight.startHeight, batFlight.endHeight, progress)! *
        size.height;
    for (
      var index = 0;
      index < SeasonalThemeArt.batFlockFormation.length;
      index++
    ) {
      final position = SeasonalThemeArt.batFlockFormation[index];
      final x = leaderX + position.dx * size.shortestSide;
      final y = leaderY + position.dy * size.shortestSide;
      final scale =
          size.shortestSide /
          390 *
          (SeasonalThemeArt.batFlockScaleBase +
              index % 3 * SeasonalThemeArt.batFlockScaleStep);
      final flap =
          .55 +
          .45 *
              math.cos(
                progress * math.pi * 2 * SeasonalThemeArt.batWingFlapCycles +
                    index,
              );
      canvas.save();
      canvas.translate(x, y);
      canvas.scale(scale, scale * flap);
      final path = Path()
        ..moveTo(0, 0)
        ..cubicTo(-6, -10, -20, -14, -34, -8)
        ..cubicTo(-28, -6, -26, 0, -24, 6)
        ..cubicTo(-18, -2, -10, -2, -6, 6)
        ..lineTo(0, 8)
        ..lineTo(6, 6)
        ..cubicTo(10, -2, 18, -2, 24, 6)
        ..cubicTo(26, 0, 28, -6, 34, -8)
        ..cubicTo(20, -14, 6, -10, 0, 0)
        ..close();
      canvas.drawPath(path, paint);
      canvas.drawOval(const Rect.fromLTWH(-5, -7, 10, 14), paint);
      canvas.restore();
    }
  }

  void _fireworks(Canvas canvas, Size size) {
    for (var burst = 0; burst < 4; burst++) {
      final phase = (progress * 1.9 + burst * .27) % 1;
      if (phase < .14 || phase > .92) continue;
      final growth = ((phase - .14) / .7).clamp(0.0, 1.0);
      final opacity = (1 - growth).clamp(0.0, 1.0);
      final center = Offset(
        size.width * (.18 + burst * .22),
        size.height * (.18 + (burst % 2) * .13),
      );
      final color = SeasonalThemeArt
          .fireworkColors[burst % SeasonalThemeArt.fireworkColors.length]
          .withValues(alpha: opacity);
      final radius = size.shortestSide * (.02 + growth * .18);
      final paint = Paint()
        ..color = color
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round;
      for (var ray = 0; ray < 12; ray++) {
        final angle = ray * math.pi / 6;
        final direction = Offset(math.cos(angle), math.sin(angle));
        canvas.drawLine(
          center + direction * radius * .65,
          center + direction * radius,
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _SeasonalMotionPainter oldDelegate) =>
      oldDelegate.themeId != themeId ||
      oldDelegate.progress != progress ||
      oldDelegate.showLights != showLights ||
      oldDelegate.onlyLights != onlyLights ||
      oldDelegate.lightMotion != lightMotion ||
      oldDelegate.batFlight != batFlight;
}
