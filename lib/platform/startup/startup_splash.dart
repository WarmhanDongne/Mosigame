import 'package:project00/platform/theme/platform_ui_dimensions.dart';
import 'package:project00/platform/theme/platform_paints.dart';
// [startup_splash.dart] 는 앱을 열 때 처음 보이는 시작 화면을 그리는 파일이다.
//
// - [Platform] : 앱 시작
// - [Startup] : 로고가 맞춰지고 도는 동안 준비를 기다리고, 실패를 알림
//
// 즉, 준비가 끝날 때까지의 시간을 멈춘 화면 대신 로고 움직임으로 채우기 위해
// 필요한 파일이다.

// ========================[ import ]==========================
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:game_kit/localization/game_locale.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:project00/platform/startup/startup_boot.dart';
import 'package:project00/platform/theme/special_day_theme.dart';

// ============================================================

/// 네이티브 시작 화면의 바탕색입니다(`launchBackground`, iOS 시작 화면과 같은 보라).
const _iconViolet = PlatformPaints.startupBrand;

/// 막대 하나가 들어오기 시작하는 간격(ms)입니다. 위 → 오른쪽 → 아래 → 왼쪽 순서입니다.
const _staggerMs = 150;

/// 막대 하나가 제자리로 들어오는 시간(ms)입니다.
const _enterMs = 1400;

/// 로고가 90도 돌기 시작하는 시각과 다 도는 시각입니다.
const _spinStart = 1900;
const _spinEnd = 2700;

/// 워드마크와 한 줄 설명이 나타나는 시각과 인트로가 끝나는 시각입니다.
const _wordEnd = 3000;
const _introEnd = 3200;

/// 눈·불꽃처럼 끊기지 않고 흘러야 하는 효과의 시계 주기(초)입니다.
const _clockSeconds = 1000;

/// 새해 불꽃이 처음 터지는 시각(초)과 간격, 한 번 터지는 동안의 수명(초)입니다.
const _burstStart = 1.8;
const _burstGap = 0.9;
const _burstLife = 2.2;

/// 준비가 늦어질 때 안내가 붙는 시각입니다.
const Duration _waitingAt = Duration(milliseconds: 3600);
const Duration _retryAt = Duration(seconds: 8);

/// 시즌 테마별 바탕색입니다. 기본은 앱의 보라입니다.
const _christmasBackdrop = Color(0xFF0F4D36);
const _newYearBackdrop = Color(0xFF0E0A3D);

//=======================시작 화면==============================
/// 흰색 막대 네 개가 긴 방향으로 들어와 모여 로고가 되고, 90도씩 도는 시작 화면입니다.
///
/// 첫 프레임은 네이티브 시작 화면(보라 바탕만)과 같은 그림이라 엔진이 바뀌는
/// 순간이 보이지 않습니다. [theme]이 크리스마스(`christmas`)나 새해(`new-year`)면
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

  @override
  State<StartupSplash> createState() => _StartupSplashState();
}

class _StartupSplashState extends State<StartupSplash>
    with TickerProviderStateMixin {
  late final AnimationController _intro = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: _introEnd),
  )..forward();

  /// 준비가 늦어질 때 90도씩 이어 도는 움직임입니다.
  late final AnimationController _spin = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 950),
  );

  /// 눈과 불꽃을 끊기지 않게 흘리는 시계입니다.
  late final AnimationController _clock = AnimationController(
    vsync: this,
    duration: const Duration(seconds: _clockSeconds),
  )..repeat();

  late final AnimationController _exit = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 350),
  );

  Timer? _waitingTimer;
  Timer? _retryTimer;
  bool _waitingShown = false;
  bool _retryShown = false;

  @override
  void initState() {
    super.initState();
    _intro.addStatusListener(_onIntroDone);
    _exit.addStatusListener(_onExitDone);
    _waitingTimer = Timer(_waitingAt, () {
      if (mounted) setState(() => _waitingShown = true);
    });
    _retryTimer = Timer(_retryAt, () {
      if (mounted) setState(() => _retryShown = true);
    });
    if (widget.exiting) _startExit();
  }

  /// 걷어내기는 인트로가 끝난 뒤에 시작합니다.
  ///
  /// 준비가 아주 빨리 끝나도 로고가 맞춰지다 만 채로 사라지지 않게 합니다.
  /// 도는 중이면 멈추지 않고 돌면서 사라집니다.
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
    if (widget.failure != null && _spin.isAnimating) _spin.stop();
    if (widget.failure == null &&
        oldWidget.failure != null &&
        _intro.isCompleted) {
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
    _ => theme.enabled ? theme.primary : MosiColors.violet,
  };

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final width = constraints.maxWidth;
      final height = constraints.maxHeight;
      final unit = math.min(width, height);
      final logo = (unit * 0.36).clamp(120.0, 220.0);
      return AnimatedBuilder(
        animation: Listenable.merge([_intro, _spin, _clock, _exit]),
        builder: (context, _) {
          final exit = Curves.easeIn.transform(_exit.value);
          return Opacity(
            opacity: 1 - exit,
            child: Stack(
              children: [
                // 첫 프레임은 네이티브 시작 화면과 같은 보라 바탕입니다.
                _background(),
                _effects(),
                _logo(logo, exit),
                _below(logo, height, exit),
              ],
            ),
          );
        },
      );
    },
  );

  /// 시작 화면 바탕입니다. 보라에서 오늘의 바탕색으로 천천히 옮겨 갑니다.
  Widget _background() {
    final t = Curves.easeInOutCubic.transform(
      (_intro.value * _introEnd / _spinEnd).clamp(0.0, 1.0),
    );
    final theme = MosiColorTheme.of(context);
    return Positioned.fill(
      child: ColoredBox(
        color: Color.lerp(
          PlatformPaints.resolve(theme, _iconViolet),
          PlatformPaints.resolve(theme, _backdropFor(_look, theme)),
          t,
        )!,
      ),
    );
  }

  /// 로고 뒤에 깔리는 시즌 효과입니다. 눈(크리스마스)과 불꽃(새해)입니다.
  Widget _effects() => Positioned.fill(
    child: IgnorePointer(
      child: CustomPaint(
        painter: _SeasonFxPainter(
          look: _look,
          seconds: _clock.value * _clockSeconds,
          elapsed: _intro.value * _introEnd,
          mosiTheme: MosiColorTheme.of(context),
        ),
      ),
    ),
  );

  /// 로고 막대 넷입니다. 긴 방향으로 들어와 맞물리고, 그다음 90도씩 돕니다.
  Widget _logo(double logo, double exit) {
    final elapsed = _intro.value * _introEnd;
    final loopT = const Cubic(0.45, 0.05, 0.3, 1).transform(_spin.value);
    return Center(
      child: Transform.translate(
        offset: Offset(0, -24 * exit),
        child: Transform.scale(
          scale: 1 - 0.06 * exit,
          child: CustomPaint(
            size: Size.square(logo),
            painter: _LogoBarsPainter(
              elapsed: elapsed,
              rotationDegrees:
                  _introRotation(elapsed) + (widget.exiting ? 0 : loopT * 90),
              spinValue: _spin.value,
              look: _look,
              mosiTheme: MosiColorTheme.of(context),
            ),
          ),
        ),
      ),
    );
  }

  /// 로고가 맞춰진 뒤 한 바퀴 돌아 제자리에 맞습니다. 90도 대칭이라 끝 모습은 처음과 같습니다.
  double _introRotation(double elapsed) {
    if (elapsed <= _spinStart) return 0;
    final t = _easeInOut3(
      ((elapsed - _spinStart) / (_spinEnd - _spinStart)).clamp(0.0, 1.0),
    );
    return 90 * t;
  }

  /// 로고 아래 칸입니다. 워드마크·한 줄 설명·안내·실패 문구가 여기 들어갑니다.
  Widget _below(double logo, double height, double exit) {
    final elapsed = _intro.value * _introEnd;
    final failure = widget.failure;
    return Positioned(
      left: 0,
      right: 0,
      top: height / 2 + logo / 2 + logo * 0.24,
      bottom: 0,
      child: Transform.translate(
        offset: Offset(0, -24 * exit),
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(28, 0, 28, 24),
              child: failure != null
                  ? _failureBlock(failure)
                  : _introBlock(elapsed, logo),
            ),
          ),
        ),
      ),
    );
  }

  Widget _introBlock(double elapsed, double logo) {
    final wordT = Curves.easeOut.transform(
      ((elapsed - _spinEnd) / (_wordEnd - _spinEnd)).clamp(0.0, 1.0),
    );
    final tagT = Curves.easeOut.transform(
      ((elapsed - _wordEnd) / (_introEnd - _wordEnd)).clamp(0.0, 1.0),
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Opacity(
          opacity: wordT,
          child: Transform.translate(
            offset: Offset(0, 18 * (1 - wordT)),
            child: SvgPicture.asset(
              'assets/images/logo/mosigame_wordmark_dark.svg',
              width: logo * 1.2,
              semanticsLabel: '모시겜',
            ),
          ),
        ),
        const SizedBox(height: 14),
        Opacity(
          opacity: tagT * 0.82,
          child: Transform.translate(
            offset: Offset(0, 12 * (1 - tagT)),
            child: Text(
              _text(
                ko: '태블릿과 휴대폰으로 함께',
                en: 'Tablet and phones, together',
                zhHans: '平板和手机，一起玩',
                zhHant: '平板和手機，一起玩',
              ),
              textAlign: TextAlign.center,
              style: TextStyle(
                color: PlatformPaints.resolve(
                  MosiColorTheme.of(context),
                  MosiColors.white,
                ),
                fontSize: PlatformUiDimensions.text15,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ),
        const SizedBox(height: 28),
        // 2.5초가 지나도 준비가 안 끝나면 그때 한 줄만 붙입니다.
        AnimatedOpacity(
          opacity: _waitingShown ? 1 : 0,
          duration: MosiMotion.fade,
          child: Text(
            _text(
              ko: '서버에 연결하는 중…',
              en: 'Connecting to the server…',
              zhHans: '正在连接服务器…',
              zhHant: '正在連線伺服器…',
            ),
            textAlign: TextAlign.center,
            style: TextStyle(
              color: PlatformPaints.resolve(
                MosiColorTheme.of(context),
                MosiColors.white,
              ).withValues(alpha: 0.72),
              fontSize: PlatformUiDimensions.text15,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        const SizedBox(height: 20),
        // 8초가 지나면 기다리는 것 말고 할 수 있는 일을 줍니다.
        if (_retryShown && widget.showPendingRetry)
          MosiButton(
            label: _text(
              ko: '다시 시도',
              en: 'Try again',
              zhHans: '重试',
              zhHant: '重試',
            ),
            expand: true,
            onPressed: widget.onRetry,
          ),
      ],
    );
  }

  Widget _failureBlock(StartupFailure failure) {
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
          style: TextStyle(
            fontFamily: 'packages/${MosiFonts.package}/${MosiFonts.logo}',
            color: PlatformPaints.resolve(
              MosiColorTheme.of(context),
              MosiColors.white,
            ),
            fontSize: PlatformUiDimensions.text26,
            height: 1.25,
          ),
        ),
        const SizedBox(height: 12),
        MosiBalancedText(
          message,
          textAlign: TextAlign.center,
          maxLines: 3,
          style: TextStyle(
            color: PlatformPaints.resolve(
              MosiColorTheme.of(context),
              MosiColors.white,
            ).withValues(alpha: 0.84),
            fontSize: PlatformUiDimensions.text15,
            fontWeight: FontWeight.w700,
            height: 1.55,
          ),
        ),
        const SizedBox(height: 28),
        MosiButton(
          label: _text(
            ko: '다시 시도',
            en: 'Try again',
            zhHans: '重试',
            zhHant: '重試',
          ),
          expand: true,
          onPressed: widget.onRetry,
        ),
      ],
    );
  }

  /// 아직 사용자가 고른 언어를 읽기 전이라 기기 언어를 씁니다.
  String _text({
    required String ko,
    required String en,
    String? zhHans,
    String? zhHant,
  }) {
    final locale = WidgetsBinding.instance.platformDispatcher.locale;
    return GameLocale.selectFor(
      locale,
      ko: ko,
      en: en,
      zhHans: zhHans ?? en,
      zhHant: zhHant ?? zhHans ?? en,
    );
  }
}

//=======================이징과 난수==============================
double _unit(double x) => x < 0 ? 0 : (x > 1 ? 1 : x);

double _easeInOut3(double t) =>
    t < 0.5 ? 4 * t * t * t : 1 - math.pow(-2 * t + 2, 3).toDouble() / 2;

double _easeOut3(double t) => 1 - math.pow(1 - t, 3).toDouble();

/// 같은 입력이면 항상 같은 0–1 값을 주는 간단한 해시입니다. 불꽃 위치를 고정하는 데 씁니다.
double _hash(double x) {
  final v = math.sin(x * 12.9898 + 78.233) * 43758.5453;
  return v - v.floorToDouble();
}

//=======================로고 막대==============================
/// 모시겜 로고의 둥근 막대 넷입니다(140×140 기준).
///
/// 막대는 긴 방향으로 들어옵니다. 위·아래는 가로로 길어 왼쪽·오른쪽에서,
/// 오른쪽·왼쪽은 세로로 길어 위·아래에서 들어옵니다. 들어오는 동안 목표를 넘지
/// 않고 한 방향으로만 움직여 서로 겹치지 않습니다.
class _LogoBarsPainter extends CustomPainter {
  const _LogoBarsPainter({
    required this.elapsed,
    required this.rotationDegrees,
    required this.spinValue,
    required this.look,
    this.mosiTheme = MosiColorTheme.base,
  });

  final double elapsed;
  final double rotationDegrees;
  final double spinValue;
  final String look;
  final MosiColorTheme mosiTheme;

  static const _bars = [
    Rect.fromLTWH(0, 0, 100, 33.3333),
    Rect.fromLTWH(106.6667, 0, 33.3333, 100),
    Rect.fromLTWH(40, 106.6667, 100, 33.3333),
    Rect.fromLTWH(0, 40, 33.3333, 100),
  ];

  /// 막대별로 들어오는 방향(바깥쪽)입니다. 긴 방향과 같습니다.
  static const _entry = [
    Offset(-1, 0),
    Offset(0, -1),
    Offset(1, 0),
    Offset(0, 1),
  ];

  /// 들어오기 시작하는 거리(140 기준)입니다.
  static const _distance = 170.0;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 140);
    canvas.save();
    canvas.translate(70, 70);
    canvas.rotate(rotationDegrees * math.pi / 180);
    canvas.translate(-70, -70);

    final white = PlatformPaints.resolve(mosiTheme, MosiColors.white);
    for (var i = 0; i < _bars.length; i++) {
      final start = i * _staggerMs;
      final opacity = _unit((elapsed - start) / 300);
      if (opacity <= 0) continue;
      final p = _easeInOut3(_unit((elapsed - start) / _enterMs));
      final offset = _distance * (1 - p);
      final rect = _bars[i].shift(
        Offset(_entry[i].dx * offset, _entry[i].dy * offset),
      );
      final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(10));
      canvas.drawRRect(
        rrect.shift(const Offset(2.6, 2.6)),
        Paint()..color = Color.fromRGBO(17, 17, 17, 0.5 * opacity),
      );
      canvas.drawRRect(
        rrect,
        Paint()..color = white.withValues(alpha: opacity),
      );
    }
    canvas.restore();

    if (look == 'christmas') _paintHat(canvas);
  }

  /// 크리스마스의 산타 모자입니다. 로고가 모이면 떨어지고, 돌 때마다 잠깐 들렸다 내려앉습니다.
  void _paintHat(Canvas canvas) {
    final alpha = _unit((elapsed - _spinStart) / 200);
    if (alpha <= 0) return;
    final drop = -60 * (1 - _easeOut3(_unit((elapsed - _spinStart) / 500)));
    final lift = spinValue > 0
        ? 14 * math.sin(math.pi * _unit(spinValue / 0.7))
        : 0.0;
    canvas.save();
    canvas.translate(125, -4 + drop - lift);
    canvas.rotate(20 * math.pi / 180);
    final red = Paint()..color = mosiTheme.danger.withValues(alpha: alpha);
    final white = Paint()..color = mosiTheme.surface.withValues(alpha: alpha);
    final cone = Path()
      ..moveTo(-20, -2)
      ..cubicTo(-8, -10, -2, -30, 10, -56)
      ..lineTo(22, -62)
      ..cubicTo(20, -40, 18, -20, 20, -2)
      ..close();
    canvas.drawPath(cone, red);
    canvas.drawCircle(const Offset(22, -62), 8, white);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-26, -6, 52, 14),
        const Radius.circular(7),
      ),
      white,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _LogoBarsPainter oldDelegate) =>
      oldDelegate.mosiTheme != mosiTheme ||
      oldDelegate.look != look ||
      oldDelegate.elapsed != elapsed ||
      oldDelegate.rotationDegrees != rotationDegrees ||
      oldDelegate.spinValue != spinValue;
}

//=======================시즌 효과==============================
/// 눈과 불꽃을 화면 전체에 그립니다. 시즌이 아니면 아무것도 그리지 않습니다.
class _SeasonFxPainter extends CustomPainter {
  const _SeasonFxPainter({
    required this.look,
    required this.seconds,
    required this.elapsed,
    this.mosiTheme = MosiColorTheme.base,
  });

  final String look;
  final double seconds;
  final double elapsed;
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
    final paint = Paint()
      ..color = mosiTheme.surface.withValues(alpha: 0.9 * fade);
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
