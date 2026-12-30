import 'package:project00/platform/theme/platform_ui_dimensions.dart';
import 'package:project00/platform/theme/platform_paints.dart';
// [startup_splash.dart] 는 앱을 열 때 처음 보이는 시작 화면을 그리는 파일이다.
//
// - [Platform] : 앱 시작
// - [Startup] : 시작 모션이 도는 동안 준비를 기다리고, 실패를 알림
//
// 즉, 준비가 끝날 때까지의 시간을 멈춘 화면 대신 태블릿과 휴대폰이 로고가 되는
// 모션으로 채우기 위해 필요한 파일이다. 장면은 startup_intro_painter.dart가 그린다.

// ========================[ import ]==========================
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:game_kit/localization/game_locale.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:game_kit/mosi_ui/mosi_text.dart';
import 'package:project00/platform/startup/startup_boot.dart';
import 'package:project00/platform/startup/startup_intro_painter.dart';
import 'package:project00/platform/theme/lobby_prototype_style.dart';
import 'package:project00/platform/theme/special_day_theme.dart';
import 'package:project00/platform/theme/startup_intro_tokens.dart';

// ============================================================

/// 네이티브 시작 화면의 바탕색입니다(`launchBackground`, iOS 시작 화면과 같은 보라).
const _iconViolet = PlatformPaints.startupBrand;

/// 눈·불꽃처럼 끊기지 않고 흘러야 하는 효과의 시계 주기(초)입니다.
const _clockSeconds = 1000;

/// 새해 불꽃이 처음 터지는 시각(초)과 간격, 한 번 터지는 동안의 수명(초)입니다.
const _burstStart = 1.8;
const _burstGap = 0.9;
const _burstLife = 2.2;

/// 시즌 테마별 바탕색입니다. 기본은 앱의 보라입니다.
const _christmasBackdrop = Color(0xFF0F4D36);
const _newYearBackdrop = Color(0xFF0E0A3D);

//=======================시작 화면==============================
/// 태블릿에 둘러앉은 휴대폰 네 대가 로고 막대로 맞물리는 시작 화면입니다.
///
/// 첫 프레임은 네이티브 시작 화면(보라 바탕만)과 같은 그림이라 엔진이 바뀌는
/// 순간이 보이지 않습니다. 첫 실행은 전체를, 그다음부터는 뒷부분만 보여 주고
/// ([loadSeen]), 화면을 누르면 끝으로 빨리 감습니다. [theme]이 크리스마스(`christmas`)나 새해(`new-year`)면
/// 그 날의 바탕과 효과를 씁니다. 테마를 아직 읽기 전이면 기본 화면을 씁니다.
class StartupSplash extends StatefulWidget {
  const StartupSplash({
    super.key,
    required this.failure,
    required this.onRetry,
    required this.exiting,
    required this.onExitDone,
    this.showPendingRetry = true,
    this.theme = SpecialDayThemeData.none,
    this.loadSeen,
  });

  /// 시작하지 못한 까닭입니다. null이면 준비 중입니다.
  final StartupFailure? failure;

  /// 다시 시도를 눌렀을 때입니다.
  final VoidCallback onRetry;

  /// 준비가 끝나 화면을 걷어낼 때입니다.
  final bool exiting;

  /// 걷어내는 움직임이 끝났을 때입니다.
  final VoidCallback onExitDone;

  /// 앱 본체가 준비된 뒤 방 생성 같은 화면 준비를 기다릴 때는 부트 재시도를 숨깁니다.
  final bool showPendingRetry;

  /// Firestore 시즌 설정입니다. 읽기 전이거나 비활성이면 기본 화면입니다.
  final SpecialDayThemeData theme;

  /// 시작 모션을 본 적이 있는지 읽습니다. true면 짧게 시작합니다. 없으면 전체입니다.
  final Future<bool> Function()? loadSeen;

  @override
  State<StartupSplash> createState() => _StartupSplashState();
}

class _StartupSplashState extends State<StartupSplash>
    with TickerProviderStateMixin {
  late final AnimationController _intro = AnimationController(
    vsync: this,
    duration: StartupIntroSpec.duration,
  );

  /// 준비가 늦어질 때 90도씩 이어 도는 움직임입니다.
  late final AnimationController _spin = AnimationController(
    vsync: this,
    duration: StartupIntroSpec.spin,
  );

  /// 눈과 불꽃을 끊기지 않게 흘리는 시계입니다.
  late final AnimationController _clock = AnimationController(
    vsync: this,
    duration: const Duration(seconds: _clockSeconds),
  )..repeat();

  late final AnimationController _exit = AnimationController(
    vsync: this,
    duration: StartupIntroSpec.exit,
  );

  Timer? _waitingTimer;
  Timer? _retryTimer;
  bool _waitingShown = false;
  bool _retryShown = false;
  bool _started = false;
  bool _short = false;

  double get _seconds => _intro.value * StartupIntroSpec.end;

  @override
  void initState() {
    super.initState();
    _intro.addStatusListener(_onIntroDone);
    _exit.addStatusListener(_onExitDone);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _intro.value = 1;
      return;
    }
    if (widget.failure != null) {
      _skipToEnd();
      return;
    }
    final loadSeen = widget.loadSeen;
    if (loadSeen == null) {
      _intro.forward();
    } else {
      unawaited(_startAfter(loadSeen));
    }
  }

  /// 기록을 읽는 동안은 네이티브 시작 화면과 같은 바탕으로 기다립니다.
  Future<void> _startAfter(Future<bool> Function() loadSeen) async {
    final seen = await loadSeen();
    if (!mounted || _intro.value > 0) return;
    if (seen) {
      setState(() => _short = true);
      _intro.value = StartupIntroSpec.shortStart / StartupIntroSpec.end;
    }
    _intro.forward();
  }

  /// 완성된 로고까지 빨리 감습니다.
  void _skipToEnd() {
    if (_intro.isCompleted) return;
    _intro.animateTo(1, duration: StartupIntroSpec.skip);
  }

  /// 모션이 끝난 뒤에도 준비가 남았으면 안내와 다시 시도를 차례로 붙입니다.
  void _startWaiting() {
    _waitingTimer ??= Timer(StartupIntroSpec.waitingAfter, () {
      if (mounted) setState(() => _waitingShown = true);
    });
    _retryTimer ??= Timer(StartupIntroSpec.retryAfter, () {
      if (mounted) setState(() => _retryShown = true);
    });
  }

  /// 걷어내기는 인트로가 끝난 뒤에 시작합니다.
  ///
  /// 준비가 아주 빨리 끝나도 로고가 맞춰지다 만 채로 사라지지 않게 합니다.
  void _startExit() {
    if (_exit.isAnimating || _exit.isCompleted) return;
    if (!_intro.isCompleted) return;
    _exit.forward();
  }

  @override
  void didUpdateWidget(covariant StartupSplash oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.exiting && !oldWidget.exiting) _startExit();
    // 실패 화면에서는 돌리지 않습니다. 멈춘 상태라는 것을 보여 줍니다.
    if (widget.failure != null && oldWidget.failure == null) {
      _spin.reset();
      _skipToEnd();
    }
    if (widget.failure == null &&
        oldWidget.failure != null &&
        _intro.isCompleted &&
        !widget.exiting) {
      _startWaiting();
      _spin.repeat();
    }
  }

  void _onIntroDone(AnimationStatus status) {
    if (status != AnimationStatus.completed) return;
    if (widget.exiting) {
      _startExit();
      return;
    }
    if (widget.failure != null) return;
    _startWaiting();
    _spin.repeat();
  }

  void _onExitDone(AnimationStatus status) {
    if (status == AnimationStatus.completed) widget.onExitDone();
  }

  @override
  void dispose() {
    _waitingTimer?.cancel();
    _retryTimer?.cancel();
    _intro.dispose();
    _spin.dispose();
    _clock.dispose();
    _exit.dispose();
    super.dispose();
  }

  /// 지금 적용할 시즌 화면입니다. `christmas`, `new-year` 외의 값은 기본입니다.
  String get _look {
    if (!widget.theme.enabled) return 'base';
    return switch (widget.theme.id) {
      'christmas' => 'christmas',
      'new-year' => 'new-year',
      _ => 'base',
    };
  }

  Color _backdropFor(String look, MosiColorTheme theme) => switch (look) {
    'christmas' =>
      theme.enabled
          ? Color.lerp(theme.primary, theme.text, .35)!
          : _christmasBackdrop,
    'new-year' =>
      theme.enabled
          ? Color.lerp(theme.primary, theme.text, .35)!
          : _newYearBackdrop,
    _ => theme.enabled ? theme.primary : _iconViolet,
  };

  @override
  Widget build(BuildContext context) {
    final theme = MosiColorTheme.of(context);
    final target = PlatformPaints.resolve(theme, _backdropFor(_look, theme));
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _skipToEnd,
      child: TweenAnimationBuilder<Color?>(
        // 시즌 설정은 모션 도중에 읽히므로 바탕색을 천천히 옮깁니다.
        tween: ColorTween(end: target),
        duration: StartupIntroSpec.recolor,
        builder: (context, color, _) => LayoutBuilder(
          builder: (context, constraints) => AnimatedBuilder(
            animation: Listenable.merge([_intro, _spin, _clock, _exit]),
            builder: (context, _) => Opacity(
              opacity: 1 - Curves.easeIn.transform(_exit.value),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  _scene(theme, color ?? target),
                  _effects(theme, color ?? target),
                  _below(constraints.biggest, color ?? target),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _scene(MosiColorTheme theme, Color keyColor) => Semantics(
    label: _text(ko: '모시겜', en: 'MosiGame'),
    image: true,
    child: CustomPaint(
      painter: StartupIntroPainter(
        seconds: _seconds,
        keyColor: keyColor,
        white: PlatformPaints.resolve(theme, MosiColors.white),
        shadow: Color.lerp(
          keyColor,
          MosiColors.ink,
          StartupIntroSpec.shadowTint,
        )!,
        latinStyle: LobbyProtoStyle.title(StartupIntroSpec.mark),
        korean: _locale.languageCode == 'ko',
        shortened: _short,
        spinDegrees:
            const Cubic(0.45, 0.05, 0.3, 1).transform(_spin.value) * 90,
        hat: _look == 'christmas' ? _hatFor(theme) : null,
      ),
    ),
  );

  /// 로고 위로 흐르는 시즌 효과입니다. 눈(크리스마스)과 불꽃(새해)입니다.
  Widget _effects(MosiColorTheme theme, Color keyColor) => IgnorePointer(
    child: CustomPaint(
      painter: _SeasonFxPainter(
        look: _look,
        seconds: _clock.value * _clockSeconds,
        elapsed: _seconds * 1000,
        snow: Color.lerp(
          theme.surface.withValues(alpha: .9),
          keyColor.withValues(alpha: .24),
          StartupIntroPainter.floodAt(_seconds),
        )!,
        mosiTheme: theme,
      ),
    ),
  );

  /// 로고 아래 칸입니다. 한 줄 설명·안내·실패 문구가 여기 들어갑니다.
  Widget _below(Size size, Color keyColor) {
    final failure = widget.failure;
    final shown = Curves.easeOut.transform(
      ((_seconds - StartupIntroSpec.tagAt) / StartupIntroSpec.tagTime).clamp(
        0.0,
        1.0,
      ),
    );
    return Positioned(
      left: 0,
      right: 0,
      top: StartupIntroSpec.belowTop(size),
      bottom: 0,
      child: IgnorePointer(
        ignoring: shown < 1,
        child: Opacity(
          opacity: shown,
          child: Transform.translate(
            offset: Offset(0, StartupIntroSpec.tagRise * (1 - shown)),
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(28, 0, 28, 24),
                  child: failure != null
                      ? _failureBlock(failure, keyColor)
                      : _introBlock(size, keyColor),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _introBlock(Size size, Color keyColor) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      MosiText(
        _text(
          ko: '태블릿 하나로, 다 같이 한 판',
          en: 'One tablet, everyone plays',
          zhHans: '一台平板，大家一起玩',
          zhHant: '一台平板，大家一起玩',
        ),
        textAlign: TextAlign.center,
        style: LobbyProtoStyle.text(
          StartupIntroSpec.tagFont(size),
          color: keyColor,
          weight: FontWeight.w700,
          locale: _locale,
        ),
      ),
      const SizedBox(height: 24),
      // 모션이 끝났는데도 준비가 남았으면 그때 한 줄만 붙입니다.
      AnimatedOpacity(
        opacity: _waitingShown ? 1 : 0,
        duration: MosiMotion.fade,
        child: MosiText(
          _text(
            ko: '서버에 연결하는 중…',
            en: 'Connecting to the server…',
            zhHans: '正在连接服务器…',
            zhHant: '正在連線伺服器…',
          ),
          textAlign: TextAlign.center,
          style: LobbyProtoStyle.text(
            PlatformUiDimensions.text15,
            color: LobbyProtoStyle.textBody,
            locale: _locale,
          ),
        ),
      ),
      const SizedBox(height: 20),
      // 더 늦어지면 기다리는 것 말고 할 수 있는 일을 줍니다.
      if (_retryShown && widget.showPendingRetry) _retryButton(keyColor),
    ],
  );

  Widget _retryButton(Color keyColor) => MosiButton(
    label: _text(ko: '다시 시도', en: 'Try again', zhHans: '重试', zhHant: '重試'),
    background: keyColor,
    foreground: MosiColors.white,
    borderColor: keyColor,
    shadowColor: PlatformPaints.lobbyPrimaryDeep,
    expand: true,
    onPressed: widget.onRetry,
  );

  Widget _failureBlock(StartupFailure failure, Color keyColor) {
    final (title, message) = switch (failure) {
      StartupFailure.network => (
        _text(
          ko: '인터넷에 연결할 수 없어요',
          en: 'No internet connection',
          zhHans: '无法连接到网络',
          zhHant: '無法連線到網路',
        ),
        _text(
          ko: 'Wi-Fi나 데이터가 켜져 있는지 확인한 뒤 다시 시도해 주세요.',
          en: 'Check your Wi-Fi or mobile data, then try again.',
          zhHans: '请确认已开启 Wi-Fi 或移动数据后重试。',
          zhHant: '請確認已開啟 Wi-Fi 或行動數據後重試。',
        ),
      ),
      StartupFailure.server => (
        _text(
          ko: '지금은 서버에 연결할 수 없어요',
          en: 'Can’t reach the server right now',
          zhHans: '目前无法连接服务器',
          zhHant: '目前無法連線伺服器',
        ),
        _text(
          ko: '잠시 뒤에 다시 시도해 주세요. 점검 중일 수 있어요.',
          en: 'Please try again shortly. It may be under maintenance.',
          zhHans: '请稍后再试，可能正在维护。',
          zhHant: '請稍後再試，可能正在維護。',
        ),
      ),
    };
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        MosiBalancedText(
          title,
          textAlign: TextAlign.center,
          maxLines: 2,
          style: LobbyProtoStyle.title(
            PlatformUiDimensions.text26,
            height: 1.25,
            locale: _locale,
          ),
        ),
        const SizedBox(height: 12),
        MosiBalancedText(
          message,
          textAlign: TextAlign.center,
          maxLines: 3,
          style: LobbyProtoStyle.text(
            PlatformUiDimensions.text15,
            color: LobbyProtoStyle.textBody,
            height: 1.55,
            locale: _locale,
          ),
        ),
        const SizedBox(height: 28),
        _retryButton(keyColor),
      ],
    );
  }

  /// 아직 사용자가 고른 언어를 읽기 전이라 기기 언어를 씁니다.
  Locale get _locale => WidgetsBinding.instance.platformDispatcher.locale;

  String _text({
    required String ko,
    required String en,
    String? zhHans,
    String? zhHant,
  }) {
    return GameLocale.selectFor(
      _locale,
      ko: ko,
      en: en,
      zhHans: zhHans ?? en,
      zhHant: zhHant ?? zhHans ?? en,
    );
  }
}

//=======================이징과 난수==============================
double _unit(double x) => x < 0 ? 0 : (x > 1 ? 1 : x);

double _easeOut3(double t) => 1 - math.pow(1 - t, 3).toDouble();

/// 같은 입력이면 항상 같은 0–1 값을 주는 간단한 해시입니다. 불꽃 위치를 고정하는 데 씁니다.
double _hash(double x) {
  final v = math.sin(x * 12.9898 + 78.233) * 43758.5453;
  return v - v.floorToDouble();
}

//=======================산타 모자==============================
/// 크리스마스에 심벌 오른쪽 위로 떨어져 얹히는 모자입니다(140 기준).
void Function(Canvas, double) _hatFor(MosiColorTheme theme) =>
    (canvas, seconds) {
      final since = seconds - StartupIntroSpec.lockAt;
      final alpha = _unit(since / .2);
      if (alpha <= 0) return;
      canvas.save();
      canvas.scale(StartupIntroSpec.mark / 140);
      canvas.translate(125, -4 - 60 * (1 - _easeOut3(_unit(since / .5))));
      canvas.rotate(20 * math.pi / 180);
      final red = Paint()..color = theme.danger.withValues(alpha: alpha);
      final trim = Paint()
        ..color = Color.lerp(
          theme.surface,
          theme.danger,
          .16,
        )!.withValues(alpha: alpha);
      final cone = Path()
        ..moveTo(-20, -2)
        ..cubicTo(-8, -10, -2, -30, 10, -56)
        ..lineTo(22, -62)
        ..cubicTo(20, -40, 18, -20, 20, -2)
        ..close();
      canvas.drawPath(cone, red);
      canvas.drawCircle(const Offset(22, -62), 8, trim);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(-26, -6, 52, 14),
          const Radius.circular(7),
        ),
        trim,
      );
      canvas.restore();
    };

//=======================시즌 효과==============================
/// 눈과 불꽃을 화면 전체에 그립니다. 시즌이 아니면 아무것도 그리지 않습니다.
class _SeasonFxPainter extends CustomPainter {
  const _SeasonFxPainter({
    required this.look,
    required this.seconds,
    required this.elapsed,
    required this.snow,
    this.mosiTheme = MosiColorTheme.base,
  });

  final String look;
  final double seconds;
  final double elapsed;

  /// 눈송이 색입니다. 흰 바탕에서는 키컬러로 바뀝니다.
  final Color snow;
  final MosiColorTheme mosiTheme;

  static final List<_Flake> _flakes = () {
    final rnd = math.Random(7);
    return List.generate(
      70,
      (_) => _Flake(
        rnd.nextDouble(),
        rnd.nextDouble(),
        1 + rnd.nextDouble() * 2.6,
        0.04 + rnd.nextDouble() * 0.07,
        rnd.nextDouble() * math.pi * 2,
      ),
    );
  }();

  @override
  void paint(Canvas canvas, Size size) {
    if (look == 'christmas') _snow(canvas, size);
    if (look == 'new-year') _fireworks(canvas, size);
  }

  void _snow(Canvas canvas, Size size) {
    final fade = _unit(elapsed / 600);
    if (fade <= 0) return;
    final paint = Paint()..color = snow.withValues(alpha: snow.a * fade);
    for (final f in _flakes) {
      final sway = math.sin(seconds * 0.8 + f.dr) * 14;
      final x =
          (((f.x * size.width + sway) % size.width) + size.width) % size.width;
      final y =
          (((f.y * size.height + f.v * size.height * seconds) % size.height) +
              size.height) %
          size.height;
      canvas.drawCircle(Offset(x, y), f.r, paint);
    }
  }

  void _fireworks(Canvas canvas, Size size) {
    if (seconds < _burstStart) return;
    final latest = ((seconds - _burstStart) / _burstGap).floor();
    for (var b = math.max(0, latest - 3); b <= latest; b++) {
      final age = seconds - (_burstStart + b * _burstGap);
      if (age < 0 || age > _burstLife) continue;
      final cx = size.width * (0.2 + 0.6 * _hash(b * 3.1));
      final cy = size.height * (0.16 + 0.3 * _hash(b * 5.7 + 1));
      final spread = (1 - math.exp(-1.6 * age)) / 1.6;
      final alpha = _unit(1 - age / _burstLife);
      for (var i = 0; i < 36; i++) {
        final angle = i * math.pi * 2 / 36 + _hash(b * 11.0 + i) * 0.25;
        final reach =
            size.shortestSide * (0.3 + 0.2 * _hash(b * 13.0 + i * 1.7));
        final x = cx + math.cos(angle) * reach * spread;
        final y = cy + math.sin(angle) * reach * spread + 70 * age * age;
        final colors = <Color>[
          mosiTheme.warning,
          mosiTheme.surface,
          mosiTheme.danger,
          mosiTheme.primarySoft,
        ];
        final color = colors[(i + b) % colors.length];
        canvas.drawCircle(
          Offset(x, y),
          2.4,
          Paint()..color = color.withValues(alpha: alpha),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _SeasonFxPainter oldDelegate) =>
      oldDelegate.look != look ||
      oldDelegate.seconds != seconds ||
      oldDelegate.elapsed != elapsed ||
      oldDelegate.snow != snow ||
      oldDelegate.mosiTheme != mosiTheme;
}

/// 눈송이 하나입니다. 좌표와 속도는 화면 크기에 대한 비율입니다.
class _Flake {
  const _Flake(this.x, this.y, this.r, this.v, this.dr);

  final double x;
  final double y;
  final double r;
  final double v;
  final double dr;
}
