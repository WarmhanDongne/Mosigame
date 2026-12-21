import 'game_presentation.dart';
// [game_cinematic.dart] 는 로비 게임 상세에서 규칙을 1인칭 연출로 보여 주는 파일이다.
//
// - [Platform] : 태블릿 로비 · 게임 상세
// - [Widget] : 휴대폰을 들었다 내리며 바닥의 태블릿을 보는 1인칭 장면 + 속마음 자막
//
// 파이널콜·러시안 룰렛의 휴대폰·태블릿 화면은 실제 게임 위젯을 테스트에서 돌려
// 찍은 프레임(game_cinematic_frames.dart)을 재생합니다. 라이어스는 실제 카드·버튼
// 위젯을 그대로 써서 그립니다. ELEVEN은 휴대폰만 찍은 정지 화면이고, 태블릿은
// 패키지의 연출 보드(ElevenCinematicTablet)를 시간에 맞춰 그립니다.
// 연출 시안(로비 1인칭 연출)과 같은 수치입니다.
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:game_eleven/ui.dart' as eleven;
import 'package:game_kit/localization/game_locale.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:game_liars_poker/phone/widgets/my_profile_plate.dart';
import 'package:game_liars_poker/shared/widgets/card_face_view.dart';
import 'package:game_liars_poker/shared/widgets/pressable_button.dart';
import 'package:game_liars_poker/shared/widgets/wood_table_background.dart';
import 'package:project00/platform/home/tablet/widgets/detail/game_cinematic_frames.dart';

Color _cinematicTheme(
  Color color, {
  MosiColorTheme mosiTheme = MosiColorTheme.base,
}) => mosiTheme.pick(MosiColorRole.darkSurface, color);

abstract final class GameCinematicBuilders {
  static Widget liars() => const _LiarsCinematic();
  static Widget finalCall() => _FrameCinematic(script: _finalCallScript());
  static Widget roulette() => _FrameCinematic(script: _rouletteScript());
  static Widget eleven() => _FrameCinematic(script: _elevenScript());
}

/// 연출이 있는 게임이면 1인칭 규칙 연출을, 아니면 null을 돌려줍니다.
Widget? buildGameCinematic(String gameId) {
  final scene = GamePresentationCatalog.find(gameId)?.cinematic?.call();
  if (scene == null) return null;
  // 휴대폰이 화면 가장자리로 오르내리며 일부러 잘리는 장면이 있으므로
  // 글자 잘림 검사(test/lobby_text_fit_test.dart)는 이 키 아래를 건너뜁니다.
  return KeyedSubtree(key: gameCinematicKey, child: scene);
}

/// 1인칭 연출 전체를 감싸는 키입니다.
const gameCinematicKey = ValueKey('game-cinematic');

/// 기기 비율에 맞춰 실제로 표시되는 연출 프레임의 키입니다.
const gameCinematicFrameKey = ValueKey('game-cinematic-frame');

/// 실제 연출 프레임 전체를 덮는 비네트의 키입니다.
const gameCinematicVignetteKey = ValueKey('game-cinematic-vignette');

/// 프레임 전체 높이에서 자연스럽게 이어지는 바닥 음영의 키입니다.
const gameCinematicFloorKey = ValueKey('game-cinematic-floor');

/// 별도 검은 배경 띠 없이 글자만 표시하는 자막 영역의 키입니다.
const gameCinematicSubtitlesKey = ValueKey('game-cinematic-subtitles');

/// 라이어스 연출에서 손에 든 휴대폰 전체 외곽입니다.
const liarsCinematicPhoneKey = ValueKey('liars-cinematic-phone');

//=======================공통 무대==============================
/// 시안의 무대(1인칭 화면) 논리 크기입니다. 상자에 맞춰 통째로 줄입니다.
const _povSize = Size(726, 480);

String _t(String ko, String en, String zhHans, String zhHant) =>
    GameLocale.select(ko: ko, en: en, zhHans: zhHans, zhHant: zhHant);

/// 0초부터 [duration]까지 반복하는 시계를 넘겨줍니다.
class _LoopClock extends StatefulWidget {
  const _LoopClock({required this.duration, required this.builder});

  final double duration;
  final Widget Function(BuildContext context, double t) builder;

  @override
  State<_LoopClock> createState() => _LoopClockState();
}

class _LoopClockState extends State<_LoopClock>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker((elapsed) {
    setState(() => _t = (elapsed.inMicroseconds / 1e6) % widget.duration);
  });
  double _t = 0;

  @override
  void initState() {
    super.initState();
    _ticker.start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _t);
}

/// 무대 바탕 색(위 → 아래)과 바닥 색입니다.
class _Palette {
  const _Palette(this.sky, this.floor);
  final List<Color> sky;
  final List<Color> floor;
}

/// 무대를 상자 크기에 맞춰 줄이고, 남는 곳은 바탕색으로 채웁니다.
class _PovFrame extends StatelessWidget {
  const _PovFrame({required this.palette, required this.child});

  final _Palette palette;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ClipRect(
      key: gameCinematicFrameKey,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: const Alignment(0, -.84),
            radius: 1.3,
            colors: palette.sky
                .map(
                  (color) => MosiColorTheme.of(
                    context,
                  ).pick(MosiColorRole.darkSurface, color),
                )
                .toList(growable: false),
            stops: const [0, .5, 1],
          ),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            // 하단 고정 높이에서 음영을 시작하면 넓은 화면에서 시작점이
            // 가로선처럼 보입니다. 프레임 전체 높이에서 투명하게 이어
            // 바닥과 레터박스가 하나의 장면처럼 자연스럽게 연결됩니다.
            Positioned.fill(
              child: DecoratedBox(
                key: gameCinematicFloorKey,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      _cinematicTheme(
                        palette.floor.first,
                        mosiTheme: MosiColorTheme.of(context),
                      ).withValues(alpha: 0),
                      _cinematicTheme(
                        palette.floor.first,
                        mosiTheme: MosiColorTheme.of(context),
                      ).withValues(alpha: 0),
                      _cinematicTheme(
                        palette.floor.first,
                        mosiTheme: MosiColorTheme.of(context),
                      ).withValues(alpha: .42),
                      _cinematicTheme(
                        palette.floor[1],
                        mosiTheme: MosiColorTheme.of(context),
                      ).withValues(alpha: .78),
                      _cinematicTheme(
                        palette.floor.last,
                        mosiTheme: MosiColorTheme.of(context),
                      ),
                    ],
                    stops: const [0, .34, .56, .78, 1],
                  ),
                ),
              ),
            ),
            FittedBox(
              fit: BoxFit.contain,
              child: SizedBox.fromSize(size: _povSize, child: child),
            ),
            // 고정 726×480 무대 안이 아니라 실제 미리보기 프레임 전체를
            // 덮습니다. 비율이 다른 태블릿의 레터박스도 함께 어두워집니다.
            const Positioned.fill(
              child: _Vignette(key: gameCinematicVignetteKey),
            ),
          ],
        ),
      ),
    );
  }
}

/// 바닥에 놓인 태블릿입니다. 시안처럼 위에서 내려다본 만큼 세로로 눌립니다.
class _Tablet extends StatelessWidget {
  const _Tablet({required this.tilt, required this.screen, this.overlay});

  /// 기울어진 각도(도)입니다.
  final double tilt;
  final Widget screen;
  final Widget? overlay;

  @override
  Widget build(BuildContext context) {
    return Transform(
      alignment: Alignment.center,
      transform: Matrix4.diagonal3Values(1, math.cos(tilt * math.pi / 180), 1),
      child: Container(
        width: 660,
        height: 461,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFF0C0A14),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.black, width: 3),
          boxShadow: const [
            BoxShadow(
              color: Color(0xCC000000),
              offset: Offset(0, 60),
              blurRadius: 70,
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: Stack(fit: StackFit.expand, children: [screen, ?overlay]),
        ),
      ),
    );
  }
}

/// 손에 든 휴대폰입니다.
class _Phone extends StatelessWidget {
  const _Phone({
    super.key,
    required this.size,
    required this.radius,
    required this.screen,
  });

  final Size size;
  final double radius;
  final Widget screen;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size.width,
      height: size.height,
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: const Color(0xFF07050B),
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: Colors.black, width: 3),
        boxShadow: const [
          BoxShadow(
            color: Color(0xD9000000),
            offset: Offset(0, -16),
            blurRadius: 60,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius - 7),
        child: ColoredBox(color: Colors.black, child: screen),
      ),
    );
  }
}

/// 가장자리를 어둡게 하는 비네트입니다.
class _Vignette extends StatelessWidget {
  const _Vignette({super.key});

  @override
  Widget build(BuildContext context) => const IgnorePointer(
    child: DecoratedBox(
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: Alignment(0, -.24),
          radius: .9,
          colors: [Color(0x00000000), Color(0x00000000), Color(0xBF000000)],
          stops: [0, .42, 1],
        ),
      ),
    ),
  );
}

/// 속마음 자막 한 줄입니다(시작, 끝, 문구).
typedef _Sub = (double, double, String);

/// 전체 프레임 비네트 위에 흰 글자로 속마음을 띄웁니다.
class _Subtitles extends StatelessWidget {
  const _Subtitles({required this.t, required this.lines, this.fade = .25});

  final double t;
  final List<_Sub> lines;
  final double fade;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Align(
        alignment: Alignment.bottomCenter,
        child: SizedBox(
          key: gameCinematicSubtitlesKey,
          // 오른쪽 아래 '게임 설명 전체 보기' 버튼과 겹치지 않게 조금 띄웁니다.
          height: 150,
          child: Stack(
            children: [
              for (final (start, end, text) in lines)
                if (t > start && t < end)
                  Positioned(
                    left: 16,
                    right: 16,
                    bottom: 60,
                    child: Builder(
                      builder: (context) {
                        final a = math.min(
                          1.0,
                          math.min((t - start) / fade, (end - t) / fade),
                        );
                        return Opacity(
                          opacity: a.clamp(0.0, 1.0),
                          child: Transform.translate(
                            offset: Offset(0, (1 - a) * 8),
                            child: Text(
                              text,
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              softWrap: false,
                              overflow: TextOverflow.visible,
                              style:
                                  MosiFonts.sans(
                                    size: 21,
                                    weight: FontWeight.w700,
                                    color: Colors.white,
                                  ).copyWith(
                                    decoration: TextDecoration.none,
                                    shadows: const [
                                      // 검은 도형을 깔지 않고 글자 모양을 따라
                                      // 가까운 음영부터 넓은 안개처럼 퍼집니다.
                                      Shadow(
                                        color: Color(0xF2000000),
                                        offset: Offset(0, 1),
                                        blurRadius: 4,
                                      ),
                                      Shadow(
                                        color: Color(0xD6000000),
                                        blurRadius: 13,
                                      ),
                                      Shadow(
                                        color: Color(0x94000000),
                                        blurRadius: 26,
                                      ),
                                    ],
                                  ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 손가락이 닿는 자리의 동그라미입니다.
class _TouchMark extends StatelessWidget {
  const _TouchMark({
    required this.ring,
    required this.ringScale,
    required this.finger,
    required this.size,
  });

  final double ring;
  final double ringScale;
  final double finger;
  final double size;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: SizedBox(
        width: size,
        height: size,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Opacity(
              opacity: ring.clamp(0.0, 1.0),
              child: Transform.scale(
                scale: ringScale,
                child: Container(
                  width: size,
                  height: size,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 4),
                    boxShadow: const [
                      BoxShadow(color: Color(0x99FFFFFF), blurRadius: 18),
                    ],
                  ),
                ),
              ),
            ),
            Opacity(
              opacity: finger.clamp(0.0, 1.0),
              child: Container(
                width: size * .46,
                height: size * .46,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0x8CFFFFFF),
                  border: Border.all(color: const Color(0xE6FFFFFF), width: 2),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

//=======================프레임 재생 연출(파이널콜 · 러시안 룰렛)==============================
/// 화면 한 칸에 어느 프레임을 보일지입니다.
sealed class _Shot {
  const _Shot(this.at);
  final double at;
}

/// [at]초부터 정지 화면 한 장을 보입니다.
class _Still extends _Shot {
  const _Still(super.at, this.asset);
  final String asset;
}

/// [at]초부터 연속 프레임을 [speed]배속으로 재생합니다.
class _Clip extends _Shot {
  const _Clip(super.at, this.frames, {this.speed = 1, this.fromMs = 0});
  final List<(int, String)> frames;
  final double speed;
  final int fromMs;
}

/// 손가락 표시 종류입니다.
enum _TouchKind { tap, hold, hover }

typedef _Touch = (double, double, double, _TouchKind);

class _Script {
  const _Script({
    required this.duration,
    required this.landscape,
    required this.palette,
    required this.camera,
    required this.phone,
    required this.tablet,
    required this.touches,
    required this.subs,
    this.tabletLive,
  });

  final double duration;
  final bool landscape;
  final _Palette palette;

  /// 태블릿 화면을 프레임 대신 위젯으로 그릴 때 씁니다(초 → 화면).
  /// 있으면 [tablet] 목록은 쓰지 않습니다.
  final Widget Function(double t)? tabletLive;

  /// (초, 휴대폰을 들었는지 1/0)입니다. 0.6초 동안 부드럽게 오갑니다.
  final List<(double, int)> camera;
  final List<_Shot> phone;
  final List<_Shot> tablet;
  final List<_Touch> touches;
  final List<_Sub> subs;
}

double _easeInOutCubic(double t) =>
    t < .5 ? 4 * t * t * t : 1 - math.pow(-2 * t + 2, 3) / 2;

class _FrameCinematic extends StatefulWidget {
  const _FrameCinematic({required this.script});

  final _Script script;

  @override
  State<_FrameCinematic> createState() => _FrameCinematicState();
}

class _FrameCinematicState extends State<_FrameCinematic> {
  final _requested = <String>{};

  /// 곧 보일 프레임을 미리 풀어 둡니다. 한 번 요청한 그림은 다시 요청하지 않습니다.
  void _warm(BuildContext context, Iterable<String> assets) {
    for (final asset in assets) {
      if (_requested.add(asset)) {
        precacheImage(AssetImage(asset), context);
      }
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // 정지 화면과 각 연속 프레임의 앞부분은 처음에 미리 풀어 둡니다.
    for (final shot in [...widget.script.phone, ...widget.script.tablet]) {
      switch (shot) {
        case _Still(:final asset):
          _warm(context, [asset]);
        case _Clip(:final frames):
          _warm(context, frames.take(4).map((f) => f.$2));
      }
    }
  }

  double _phoneUp(double t) {
    final cam = widget.script.camera;
    var up = cam.first.$2.toDouble();
    var prev = up;
    var at = -9.0;
    for (final (time, value) in cam) {
      if (time <= t) {
        prev = up;
        up = value.toDouble();
        at = time;
      }
    }
    final p = ((t - at) / .6).clamp(0.0, 1.0);
    return prev + (up - prev) * _easeInOutCubic(p);
  }

  Widget _screen(BuildContext context, List<_Shot> track, double t) {
    var shot = track.first;
    for (final s in track) {
      if (s.at <= t) shot = s;
    }
    switch (shot) {
      case _Still(:final asset):
        return _image(asset);
      case _Clip(:final at, :final frames, :final speed, :final fromMs):
        final ms = fromMs + (t - at) * 1000 * speed;
        var i = 0;
        for (var j = 0; j < frames.length; j++) {
          if (frames[j].$1 <= ms) i = j;
        }
        _warm(context, frames.skip(i + 1).take(5).map((f) => f.$2));
        final base = frames[i].$2;
        if (i + 1 >= frames.length) return _image(base);
        final next = frames[i + 1];
        final span = next.$1 - frames[i].$1;
        final frac = span <= 0
            ? 0.0
            : ((ms - frames[i].$1) / span).clamp(0.0, 1.0);
        // 찍은 간격의 끝부분만 다음 장을 겹쳐 부드럽게 넘어갑니다. 내내 겹치면
        // 돌아가는 총처럼 움직이는 물체가 두 개로 겹쳐 보입니다.
        final blend = ((frac - .55) / .45).clamp(0.0, 1.0);
        if (next.$2 == base || blend <= 0) return _image(base);
        return Stack(
          fit: StackFit.expand,
          children: [
            _image(base),
            Opacity(opacity: blend, child: _image(next.$2)),
          ],
        );
    }
  }

  Widget _image(String asset) => Image.asset(
    asset,
    fit: BoxFit.fill,
    gaplessPlayback: true,
    filterQuality: FilterQuality.medium,
  );

  @override
  Widget build(BuildContext context) {
    final script = widget.script;
    final land = script.landscape;
    final phoneSize = land ? const Size(576, 274) : const Size(214, 462);
    return _PovFrame(
      palette: script.palette,
      child: _LoopClock(
        duration: script.duration,
        builder: (context, t) {
          final u = _phoneUp(t);
          // 휴대폰: 들면 아래쪽 가운데, 내리면 아래로 빠집니다.
          final upY = land ? -18.0 : -6.0;
          final downY = land ? 330.0 : 520.0;
          final phoneY = downY + (upY - downY) * u;
          final tabletScale = .97 - .2 * u;
          final tabletY = -2 - 26 * u;

          // 손가락 표시
          var ring = 0.0, ringScale = 1.0, finger = 0.0;
          var tx = 0.0, ty = 0.0;
          for (final (at, x, y, kind) in script.touches) {
            final d = t - at;
            final len = switch (kind) {
              _TouchKind.hold => .95,
              _TouchKind.hover => .9,
              _TouchKind.tap => .45,
            };
            if (d >= -.25 && d < len) {
              tx = x;
              ty = y;
              finger = d < 0
                  ? (d + .25) / .25
                  : (d > len - .15 ? (len - d) / .15 : 1);
              if (kind == _TouchKind.hover) finger *= .7;
              if (d >= 0) {
                switch (kind) {
                  case _TouchKind.tap:
                    ring = 1 - d / len;
                    ringScale = .6 + d / len * .9;
                  case _TouchKind.hold:
                    ring = .9;
                    ringScale = .55 + math.min(1, d / .65) * .6;
                  case _TouchKind.hover:
                    ring = .55 * (1 - (d - .45).abs() / .45);
                    ringScale = 1 + .08 * math.sin(d * 12);
                }
              }
            }
          }
          final screenW = phoneSize.width - 22;
          final screenH = phoneSize.height - 22;

          return Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                left: (_povSize.width - 660) / 2,
                top: _povSize.height * -.04 + tabletY,
                child: Transform.scale(
                  scale: tabletScale,
                  child: _Tablet(
                    tilt: 44,
                    screen: switch (script.tabletLive) {
                      // 실제 태블릿 논리 크기 그대로 그린 뒤 화면 칸을 채우게
                      // 줄입니다. 남는 세로는 위아래로 똑같이 잘립니다.
                      final live? => FittedBox(
                        fit: BoxFit.cover,
                        clipBehavior: Clip.hardEdge,
                        child: live(t),
                      ),
                      null => _screen(context, script.tablet, t),
                    },
                  ),
                ),
              ),
              // 내려 둔 휴대폰은 화면 밖이라 그리지 않습니다.
              if (_povSize.height - phoneSize.height + phoneY < _povSize.height)
                Positioned(
                  left: (_povSize.width - phoneSize.width) / 2,
                  top: _povSize.height - phoneSize.height + phoneY,
                  child: Transform.rotate(
                    angle: (1 - u) * -5 * math.pi / 180,
                    child: _Phone(
                      size: phoneSize,
                      radius: 30,
                      screen: Stack(
                        fit: StackFit.expand,
                        children: [
                          _screen(context, script.phone, t),
                          if (finger > 0 || ring > 0)
                            Positioned(
                              left: tx * screenW - 37,
                              top: ty * screenH - 37,
                              child: _TouchMark(
                                ring: ring,
                                ringScale: ringScale,
                                finger: finger,
                                size: 74,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              Positioned.fill(
                child: _Subtitles(t: t, lines: script.subs),
              ),
            ],
          );
        },
      ),
    );
  }
}

//=======================파이널콜 대본==============================
_Script _finalCallScript() => _Script(
  duration: 31,
  landscape: true,
  palette: const _Palette(
    [Color(0xFF3B2C86), Color(0xFF22185A), Color(0xFF120C33)],
    [Color(0xFF34277A), Color(0xFF1F1752), Color(0xFF120C33)],
  ),
  camera: const [(0, 1), (7.2, 0), (10.6, 1), (13.0, 0)],
  phone: const [
    _Still(0, fcPhoneTurn),
    _Still(2.55, fcPhonePick),
    _Still(4.45, fcPhoneSwap),
    _Still(6.35, fcPhoneWait),
    _Still(10.6, fcPhoneCall),
    _Still(11.9, fcPhoneCallHold150),
    _Still(12.08, fcPhoneCallHold300),
    _Still(12.24, fcPhoneCallHold450),
    _Still(12.4, fcPhoneCallHold580),
    _Still(12.75, fcPhoneCalled),
  ],
  tablet: const [
    _Still(0, fcTabletTurn),
    _Still(6.8, fcTabletOthers),
    _Clip(13.1, fcCallFrames, fromMs: 200),
    _Still(15.6, fcTabletCalled),
    _Clip(17.0, fcRevealFrames, speed: 2, fromMs: 1000),
  ],
  touches: const [
    (2.2, .853, .38, _TouchKind.tap),
    (4.1, .29, .52, _TouchKind.tap),
    (6.0, .796, .64, _TouchKind.tap),
    (11.7, .796, .78, _TouchKind.hold),
  ],
  subs: [
    (
      .2,
      2.1,
      _t(
        '내 패는 7·3·7·2… 지금 14점.',
        'My hand: 7·3·7·2… 14 points.',
        '我的手牌 7·3·7·2…现在14分。',
        '我的手牌 7·3·7·2…現在14分。',
      ),
    ),
    (
      2.6,
      4.1,
      _t(
        '공개 카드에 7이 있네? 가져오자.',
        'A 7 on the open card? Take it.',
        '公开牌是7？拿过来。',
        '公開牌是7？拿過來。',
      ),
    ),
    (
      4.5,
      6.1,
      _t(
        '빨강 3이랑 바꾸면… 14 → 21!',
        'Swap the red 3… 14 → 21!',
        '换掉红3…14 → 21！',
        '換掉紅3…14 → 21！',
      ),
    ),
    (
      6.4,
      7.4,
      _t('7이 세 장, 21점.', 'Three 7s, 21 points.', '三张7，21分。', '三張7，21分。'),
    ),
    (
      7.6,
      10.4,
      _t(
        '다들 바꾸는 중… 21점이면 해볼 만하지.',
        'Everyone is swapping… 21 is worth a shot.',
        '大家都在换牌…21分值得一搏。',
        '大家都在換牌…21分值得一搏。',
      ),
    ),
    (
      10.8,
      12.6,
      _t(
        '내 차례. 꾹 눌러서 — CALL!',
        'My turn. Hold it — CALL!',
        '轮到我了。长按——CALL！',
        '輪到我了。長按——CALL！',
      ),
    ),
    (
      13.2,
      16.6,
      _t(
        'CALL! 다른 사람은 마지막으로 한 번씩만 바꿀 수 있어.',
        'CALL! Everyone else gets one last swap.',
        'CALL！其他人只能最后换一次。',
        'CALL！其他人只能最後換一次。',
      ),
    ),
    (
      17.2,
      19.6,
      _t(
        '이제 모두 공개! 점수 비교.',
        'Now reveal everything! Compare scores.',
        '全部公开！比较分数。',
        '全部公開！比較分數。',
      ),
    ),
    (
      19.8,
      22.0,
      _t(
        '헬멧 17점… 우유팩 9점.',
        'Helmet 17… Milk 9.',
        '头盔17分…牛奶盒9分。',
        '頭盔17分…牛奶盒9分。',
      ),
    ),
    (
      22.2,
      25.4,
      _t(
        '나 21점, 팝콘 12점.',
        'Me 21, Popcorn 12.',
        '我21分，爆米花12分。',
        '我21分，爆米花12分。',
      ),
    ),
    (
      25.6,
      29.4,
      _t(
        '가장 낮은 우유팩이 하트를 잃었어!',
        'Lowest score, Milk, loses a heart!',
        '分数最低的牛奶盒失去一颗爱心！',
        '分數最低的牛奶盒失去一顆愛心！',
      ),
    ),
    (
      29.5,
      30.9,
      _t(
        '우리 팀 생존. 다음 라운드!',
        'Our team survives. Next round!',
        '我们队存活。下一轮！',
        '我們隊存活。下一輪！',
      ),
    ),
  ],
);

//=======================러시안 룰렛 대본==============================
_Script _rouletteScript() => _Script(
  duration: 29,
  landscape: false,
  palette: const _Palette(
    [Color(0xFF3A1414), Color(0xFF1E0C0C), Color(0xFF0C0606)],
    [Color(0xFF3A1A16), Color(0xFF22100D), Color(0xFF0C0606)],
  ),
  camera: const [(0, 0), (2.6, 1), (9.0, 0), (17.6, 1), (20.2, 0), (24.4, 1)],
  phone: const [
    _Still(0, rrPhoneSelect),
    _Still(7.75, rrPhoneChosen),
    _Clip(17.0, rrPhoneFireFrames),
    _Still(24.0, rrPhoneOutcome),
  ],
  tablet: const [
    _Still(0, rrTabletSelect),
    _Still(9.0, rrTabletChosen),
    _Clip(9.6, rrRevealFrames),
    _Clip(14.1, rrRotateFrames),
    _Clip(17.3, rrFireFrames),
    _Clip(20.2, rrOutcomeFrames),
  ],
  touches: const [
    (4.6, .28, .70, _TouchKind.hover),
    (5.7, .73, .70, _TouchKind.hover),
    (6.8, .28, .70, _TouchKind.hover),
    (7.5, .73, .70, _TouchKind.tap),
  ],
  subs: [
    (
      .3,
      2.5,
      _t(
        '총구는 헬멧을 겨누고 있네.',
        'The gun is aimed at Helmet.',
        '枪口对着头盔。',
        '槍口對著頭盔。',
      ),
    ),
    (
      2.8,
      4.4,
      _t(
        '근데 두 명이 돌리면… 두 칸, 딱 나잖아?',
        'But if two people spin… two seats — that\'s me.',
        '可要是两个人转…两格，正好是我？',
        '可要是兩個人轉…兩格，正好是我？',
      ),
    ),
    (
      4.5,
      7.3,
      _t(
        '돌려서 넘길까… 방패를 세울까?',
        'Spin it away… or raise my shield?',
        '转走它…还是举起护盾？',
        '轉走它…還是舉起護盾？',
      ),
    ),
    (7.6, 8.9, _t('방패!', 'Shield!', '护盾！', '護盾！')),
    (
      9.2,
      11.6,
      _t(
        '헬멧 돌리기… 우유팩도 돌리기.',
        'Helmet spins… Milk spins too.',
        '头盔转动…牛奶盒也转动。',
        '頭盔轉動…牛奶盒也轉動。',
      ),
    ),
    (
      11.8,
      14.0,
      _t(
        '역시, 돌리기 두 개 나올 줄 알았어.',
        'Knew it — two spins.',
        '果然，我就知道会有两个转动。',
        '果然，我就知道會有兩個轉動。',
      ),
    ),
    (
      14.2,
      17.3,
      _t(
        '한 칸… 두 칸… 예상대로 내 자리.',
        'One… two… right to me, as planned.',
        '一格…两格…果然停在我这。',
        '一格…兩格…果然停在我這。',
      ),
    ),
    (
      17.8,
      20.0,
      _t(
        '와 봐. 방패 세워 뒀으니까.',
        'Bring it. My shield is up.',
        '来吧，我已经举好护盾了。',
        '來吧，我已經舉好護盾了。',
      ),
    ),
    (
      20.3,
      23.4,
      _t(
        '탕! — 방패 들길 잘했네.',
        'Bang! — Good thing I raised it.',
        '砰！——幸好举了护盾。',
        '砰！——幸好舉了護盾。',
      ),
    ),
    (
      24.6,
      28.8,
      _t(
        '다음 턴엔 방패를 못 쓰니까, 또 수를 읽어야지.',
        'No shield next turn — time to think ahead again.',
        '下回合不能用护盾，得再算一步。',
        '下回合不能用護盾，得再算一步。',
      ),
    ),
  ],
);

//=======================ELEVEN 대본==============================
// 시안 "ELEVEN 로비 1인칭 연출 · 프로토타입 (32초 반복)". 나는 A(아래쪽).
// 휴대폰 정지 화면은 packages/game_eleven/test/lobby_shots_test.dart 로 찍습니다.
const _elevenPhoneDraw = 'assets/lobby_cinematic/eleven/phone_1_g1.webp';
const _elevenPhoneFirst = 'assets/lobby_cinematic/eleven/phone_2_g4.webp';
const _elevenPhonePick = 'assets/lobby_cinematic/eleven/phone_3_p02.webp';
const _elevenPhoneSubmitted = 'assets/lobby_cinematic/eleven/phone_4_p04.webp';
const _elevenPhoneWinner = 'assets/lobby_cinematic/eleven/phone_5_p08.webp';

/// ELEVEN 연출에 쓰는 휴대폰 정지 화면 목록입니다(테스트가 등록 여부를 확인).
@visibleForTesting
const elevenCinematicPhoneAssets = [
  _elevenPhoneDraw,
  _elevenPhoneFirst,
  _elevenPhonePick,
  _elevenPhoneSubmitted,
  _elevenPhoneWinner,
];

_Script _elevenScript() => _Script(
  duration: eleven.elevenCinematicLoop,
  landscape: true,
  palette: const _Palette(
    [Color(0xFF4A3A30), Color(0xFF2A211C), Color(0xFF120E0C)],
    [Color(0xFF1A1411), Color(0xFF120E0C), Color(0xFF0C0A09)],
  ),
  camera: const [(0, 1), (2.6, 0), (5.6, 1), (10.4, 0), (28.4, 1)],
  phone: const [
    _Still(0, _elevenPhoneDraw),
    _Still(5.6, _elevenPhoneFirst),
    _Still(7.4, _elevenPhonePick),
    _Still(10.0, _elevenPhoneSubmitted),
    _Still(28.4, _elevenPhoneWinner),
  ],
  tablet: const [],
  tabletLive: (t) => eleven.ElevenCinematicTablet(t: t),
  // 흑 6 탭, 제출 탭(시안 손가락 위치를 화면 비율로 옮김).
  touches: const [
    (8.0, .377, .421, _TouchKind.tap),
    (9.6, .820, .762, _TouchKind.tap),
  ],
  subs: [
    (
      .2,
      2.4,
      _t(
        '선공 뽑기. 태블릿의 카드 11장 중 하나를 골라야 해.',
        'Draw for first. Pick one of the 11 cards on the tablet.',
        '抽先手。从平板上的11张牌中选一张。',
        '抽先手。從平板上的11張牌中選一張。',
      ),
    ),
    (
      2.8,
      5.4,
      _t(
        '나 한 장, 상대 한 장…',
        'One for me, one for them…',
        '我一张，对手一张…',
        '我一張，對手一張…',
      ),
    ),
    (
      5.8,
      7.3,
      _t(
        '7 대 3! 큰 수를 뽑은 내가 선공.',
        '7 vs 3! Higher draw — I go first.',
        '7 比 3！抽到大数的我先手。',
        '7 比 3！抽到大數的我先手。',
      ),
    ),
    (7.6, 9.4, _t('흑 6을 낸다.', 'I play a black 6.', '我出黑色6。', '我出黑色6。')),
    (
      9.8,
      12.4,
      _t(
        '상대에겐 ‘검정’이라는 색만 보여.',
        'They only see that it\'s black.',
        '对手只能看到“黑色”。',
        '對手只能看到「黑色」。',
      ),
    ),
    (
      12.8,
      15.0,
      _t(
        '합이 10 이상이면 작은 수, 10 미만이면 큰 수가 이겨.',
        'Sum 10+: lower wins. Under 10: higher wins.',
        '和≥10小数赢，和<10大数赢。',
        '和≥10小數贏，和<10大數贏。',
      ),
    ),
    (
      15.1,
      16.4,
      _t(
        '이겼다! 상대 숫자는 끝까지 비밀.',
        'I win! Their number stays secret.',
        '赢了！对手的数字始终保密。',
        '贏了！對手的數字始終保密。',
      ),
    ),
    (
      16.6,
      19.2,
      _t(
        '이긴 사람이 다음 라운드 선공.',
        'The winner leads the next round.',
        '赢家下一回合先手。',
        '贏家下一回合先手。',
      ),
    ),
    (
      19.6,
      22.4,
      _t(
        '같은 숫자끼리 만나면 동점. 둘 다 점수 없음.',
        'Same number is a tie. No points.',
        '数字相同为平局，双方不得分。',
        '數字相同為平局，雙方不得分。',
      ),
    ),
    (
      22.8,
      25.4,
      _t(
        '점수는 각자 휴대폰에서만 확인해. 11라운드 끝까지!',
        'Scores stay on your phone. All 11 rounds!',
        '分数只在各自手机上查看。打满11回合！',
        '分數只在各自手機上查看。打滿11回合！',
      ),
    ),
    (
      25.6,
      28.2,
      _t(
        '더 많이 이긴 내가 최종 승리.',
        'More wins — I take the game.',
        '赢得更多的我最终获胜。',
        '贏得更多的我最終獲勝。',
      ),
    ),
    (
      28.8,
      31.8,
      _t(
        '타일 11장, 11라운드. 색만 보고 읽어라 — ELEVEN.',
        '11 tiles, 11 rounds. Read the color — ELEVEN.',
        '11张牌，11回合。只看颜色 — ELEVEN。',
        '11張牌，11回合。只看顏色 — ELEVEN。',
      ),
    ),
  ],
);

//=======================라이어스==============================
// 20초 반복: 앞사람이 카드 2장 제출 → 휴대폰을 들어 LIAR → 태블릿에서 공개(진실)
// → 벌칙 룰렛 → 살아남음 → 다음 라운드. 카드 던지기 540ms·엇박 55ms,
// 뒤집기는 게임(card_play_animation)과 같은 수치입니다.
const _liarsTablet = 'assets/lobby_cinematic/liars/tablet.webp';
const _liarsLoop = 20.0;

/// CSS 키프레임처럼 (퍼센트, 값) 사이를 [curve]로 잇습니다.
double _key(
  double p,
  List<(double, double)> stops, [
  Curve curve = Curves.easeInOut,
]) {
  if (p <= stops.first.$1) return stops.first.$2;
  for (var i = 1; i < stops.length; i++) {
    final (p1, v1) = stops[i];
    if (p <= p1) {
      final (p0, v0) = stops[i - 1];
      if (p1 == p0) return v1;
      return v0 + (v1 - v0) * curve.transform((p - p0) / (p1 - p0));
    }
  }
  return stops.last.$2;
}

class _LiarsCinematic extends StatefulWidget {
  const _LiarsCinematic();

  @override
  State<_LiarsCinematic> createState() => _LiarsCinematicState();
}

class _LiarsCinematicState extends State<_LiarsCinematic> {
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    precacheImage(const AssetImage(_liarsTablet), context);
  }

  static const _camCurve = Cubic(.4, .1, .25, 1);
  static const _phoneCurve = Cubic(.3, .85, .3, 1);
  static const _flyCurve = Cubic(.16, .84, .3, 1);
  static const _phoneSize = Size(214, 462);

  @override
  Widget build(BuildContext context) {
    final subs = <_Sub>[
      (
        .02,
        .15,
        _t('앞사람이 두 장 냈네…', 'They played two cards…', '上家出了两张…', '上家出了兩張…'),
      ),
      (
        .20,
        .37,
        _t(
          '거짓말 같은데? LIAR!',
          'Sounds like a lie? LIAR!',
          '像是在说谎？LIAR！',
          '像是在說謊？LIAR！',
        ),
      ),
      (
        .47,
        .59,
        _t('아… 진실이었네.', 'Oh… it was the truth.', '啊…原来是真的。', '啊…原來是真的。'),
      ),
      (
        .61,
        .75,
        _t('그럼 내가 돌려야지.', 'So I have to spin.', '那只能我来转了。', '那只能我來轉了。'),
      ),
      (.81, .90, _t('휴, 살았다.', 'Phew, I survived.', '呼，活下来了。', '呼，活下來了。')),
      (.91, 1.0, _t('다음 라운드 시작!', 'Next round!', '下一轮开始！', '下一輪開始！')),
    ];
    return _PovFrame(
      palette: const _Palette(
        [Color(0xFF3A1A0B), Color(0xFF230E06), Color(0xFF120704)],
        [Color(0xFF4A2410), Color(0xFF351707), Color(0xFF20100A)],
      ),
      child: _LoopClock(
        duration: _liarsLoop,
        builder: (context, t) {
          final p = t / _liarsLoop;
          final tabletY = _key(p, const [
            (0, 0),
            (.14, 0),
            (.19, -26),
            (.36, -26),
            (.41, 2),
            (.58, 2),
            (.62, 0),
            (1, 0),
          ], _camCurve);
          final tabletScale = _key(p, const [
            (0, .9),
            (.14, .9),
            (.19, .74),
            (.36, .74),
            (.41, .94),
            (.58, .94),
            (.62, .9),
            (.88, .9),
            (.92, .88),
            (1, .88),
          ], _camCurve);
          final phoneY = _key(p, const [
            (0, 520),
            (.14, 520),
            (.19, -6),
            (.36, -6),
            (.41, 520),
            (1, 520),
          ], _phoneCurve);
          final phoneRot = _key(p, const [
            (0, -6),
            (.14, -6),
            (.19, 0),
            (.36, 0),
            (.41, -6),
            (1, -6),
          ], _phoneCurve);
          final pressed = p >= .30 && p < .34;
          final ring = _key(p, const [
            (0, 0),
            (.27, 0),
            (.30, .9),
            (.36, 0),
            (1, 0),
          ], Curves.easeOut);
          final ringScale = _key(p, const [
            (0, .6),
            (.27, .6),
            (.30, 1),
            (.36, 1.5),
            (1, 1.5),
          ], Curves.easeOut);

          return Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                left: (_povSize.width - 660) / 2,
                top: _povSize.height * -.03 + tabletY,
                child: Transform.scale(
                  scale: tabletScale,
                  child: _Tablet(
                    tilt: 46,
                    screen: Image.asset(
                      _liarsTablet,
                      fit: BoxFit.fill,
                      gaplessPlayback: true,
                    ),
                    overlay: _LiarsTabletOverlay(t: t),
                  ),
                ),
              ),
              // 내려 둔 휴대폰은 화면 밖이라 그리지 않습니다.
              if (_povSize.height - _phoneSize.height + phoneY <
                  _povSize.height)
                Positioned(
                  left: (_povSize.width - _phoneSize.width) / 2,
                  top: _povSize.height - _phoneSize.height + phoneY,
                  child: Transform.rotate(
                    angle: phoneRot * math.pi / 180,
                    child: _Phone(
                      key: liarsCinematicPhoneKey,
                      size: _phoneSize,
                      radius: 30,
                      screen: FittedBox(
                        fit: BoxFit.contain,
                        alignment: Alignment.topCenter,
                        child: SizedBox(
                          width: 390,
                          height: 844,
                          child: _LiarsPhoneScreen(
                            pressed: pressed,
                            ring: ring,
                            ringScale: ringScale,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              Positioned.fill(
                child: _Subtitles(t: p, lines: subs, fade: .03),
              ),
            ],
          );
        },
      ),
    );
  }

  /// 제출 카드 한 장의 위치·각도·크기·투명도입니다(card_play_animation 수치).
  static (Offset, double, double, double) cardPose(double p, double ci) {
    final tx = -2.7 * ci, ty = 8.7 * ci, rx = -5 * ci, ry = 14.5 * ci;
    final rot = 135 + ci * 3.15, rot2 = 135 + ci * 2;
    double k(List<(double, double)> s) => _key(p, s, _flyCurve);
    final x = k([
      (0, -172),
      (.02, -172),
      (.047, tx),
      (.44, tx),
      (.47, rx),
      (.50, rx),
      (1, rx),
    ]);
    final y = k([
      (0, -120),
      (.02, -120),
      (.047, ty),
      (.44, ty),
      (.47, ry - 11),
      (.50, ry),
      (1, ry),
    ]);
    final r = k([
      (0, 135),
      (.02, 135),
      (.047, rot),
      (.44, rot),
      (.47, rot2),
      (1, rot2),
    ]);
    final s = k([
      (0, .82),
      (.02, .82),
      (.047, 1),
      (.44, 1),
      (.47, 1.07),
      (.50, 1),
      (1, 1),
    ]);
    final o = _key(p, const [
      (0, 0),
      (.02, 0),
      (.024, 1),
      (.88, 1),
      (.92, 0),
      (1, 0),
    ], Curves.linear);
    return (Offset(x, y), r, s, o);
  }
}

/// 라이어스 휴대폰 화면: 실제 위젯(월넛 바탕·내 프로필·손패·Liar 버튼)입니다.
class _LiarsPhoneScreen extends StatelessWidget {
  const _LiarsPhoneScreen({
    required this.pressed,
    required this.ring,
    required this.ringScale,
  });

  final bool pressed;
  final double ring;
  final double ringScale;

  @override
  Widget build(BuildContext context) {
    const w = 390.0, pad = 20.0;
    return Stack(
      children: [
        const Positioned.fill(child: LiarsPokerWoodTableBackground()),
        const Positioned(
          top: 50,
          left: pad,
          right: pad,
          child: LiarsPokerMyProfilePlate(nickname: '양동이', characterId: 'bear'),
        ),
        for (var i = 0; i < 5; i++)
          Positioned(
            top: 250 + (i - 2) * 35,
            left: w / 2 - 169 / 2 + (i - 2) * 35,
            child: LiarsPokerCardView(
              face: i.isEven ? LiarsCardFace.truth : LiarsCardFace.lie,
              width: 169,
              rounded: true,
            ),
          ),
        Positioned(
          bottom: 38,
          left: 0,
          right: 0,
          child: Center(
            child: LiarsPokerArcadeButtonSurface(
              label: 'Liar',
              width: 289.5,
              height: 193,
              pressed: pressed,
            ),
          ),
        ),
        // Liar 버튼을 누르는 손가락 표시
        Positioned(
          left: w / 2 - 116,
          bottom: 38 + 193 / 2 - 116,
          child: Opacity(
            opacity: ring.clamp(0.0, 1.0),
            child: Transform.scale(
              scale: ringScale,
              child: Container(
                width: 232,
                height: 232,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 6),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// 태블릿 위에 얹는 카드 제출·공개, LIAR 안내, 벌칙 룰렛, 다음 라운드입니다.
/// 좌표는 태블릿 화면(632×434) 기준입니다.
class _LiarsTabletOverlay extends StatelessWidget {
  const _LiarsTabletOverlay({required this.t});

  final double t;

  @override
  Widget build(BuildContext context) {
    final p = t / _liarsLoop;
    double loopP(double delay) => (((t - delay) / _liarsLoop) % 1 + 1) % 1;

    final liar = p >= .37 && p < .43;
    final wheelO = _key(p, const [
      (0, 0),
      (.58, 0),
      (.62, 1),
      (.86, 1),
      (.90, 0),
      (1, 0),
    ]);
    final wheelS = _key(p, const [
      (0, .4),
      (.58, .4),
      (.62, 1.05),
      (.64, 1),
      (.86, 1),
      (.90, .9),
      (1, .9),
    ], const Cubic(.2, .9, .25, 1));
    final spin = _key(p, const [
      (0, 0),
      (.62, 0),
      (.80, 1030),
      (1, 1030),
    ], const Cubic(.15, .85, .2, 1));
    final safeO = _key(p, const [
      (0, 0),
      (.79, 0),
      (.82, 1),
      (.88, 1),
      (.91, 0),
      (1, 0),
    ], Curves.easeOut);
    final safeS = _key(p, const [
      (0, .4),
      (.79, .4),
      (.82, 1.15),
      (.84, 1),
      (1, 1),
    ], Curves.easeOut);
    final nextRound = p >= .91 && p < .99;

    return LayoutBuilder(
      builder: (context, c) {
        final k = c.maxWidth / 632;
        final center = Offset(c.maxWidth / 2, c.maxHeight / 2);
        return Stack(
          clipBehavior: Clip.hardEdge,
          children: [
            // 제출된 카드 2장(엇박 55ms) → 공개 뒤집기(장당 0.25초 차이)
            for (final (i, ci) in const [(0, -.5), (1, .5)])
              Builder(
                builder: (context) {
                  final (pos, rot, scale, opacity) =
                      _LiarsCinematicState.cardPose(loopP(i * .055), ci);
                  final fp = loopP(i * .25);
                  final flip = _key(fp, const [
                    (0, 0),
                    (.45, 0),
                    (.495, 180),
                    (1, 180),
                  ]);
                  final showFront = flip > 90;
                  return Positioned(
                    left: center.dx + pos.dx * k - 38.5 * k,
                    top: center.dy + pos.dy * k - 61.5 * k,
                    child: Opacity(
                      opacity: opacity.clamp(0.0, 1.0),
                      child: Transform.rotate(
                        angle: rot * math.pi / 180,
                        child: Transform.scale(
                          scale: scale,
                          child: Transform(
                            alignment: Alignment.center,
                            transform: Matrix4.identity()
                              ..setEntry(3, 2, 1 / 700)
                              ..rotateY(flip * math.pi / 180),
                            child: Transform(
                              alignment: Alignment.center,
                              transform: showFront
                                  ? Matrix4.rotationY(math.pi)
                                  : Matrix4.identity(),
                              child: LiarsPokerCardView(
                                face: showFront
                                    ? LiarsCardFace.truth
                                    : LiarsCardFace.back,
                                width: 77 * k,
                                height: 123 * k,
                                rounded: true,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            if (liar)
              Positioned.fill(
                child: ColoredBox(
                  color: const Color(0x800A0503),
                  child: Center(
                    child: Text(
                      'LIAR!',
                      style: TextStyle(
                        fontFamily: 'BodoniModa',
                        fontWeight: FontWeight.w900,
                        fontSize: 62 * k,
                        letterSpacing: 4,
                        color: const Color(0xFFF2EADB),
                        decoration: TextDecoration.none,
                        shadows: const [
                          Shadow(color: Color(0xBFE0243A), blurRadius: 26),
                          Shadow(
                            color: Color(0xFF5A0A14),
                            offset: Offset(0, 5),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            if (wheelO > 0)
              Positioned.fill(
                child: Opacity(
                  opacity: wheelO.clamp(0.0, 1.0),
                  child: DecoratedBox(
                    decoration: const BoxDecoration(
                      gradient: RadialGradient(
                        radius: .6,
                        colors: [Color(0x8C0D0912), Color(0xE00D0912)],
                      ),
                    ),
                    child: Center(
                      child: Transform.scale(
                        scale: wheelS,
                        child: SizedBox(
                          width: 250 * k,
                          height: 250 * k,
                          child: CustomPaint(
                            painter: _LiarWheelPainter(
                              spin: spin * math.pi / 180,
                              labelOn: p < .80,
                              safe: safeO,
                              safeScale: safeS,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            if (nextRound)
              Positioned.fill(
                child: ColoredBox(
                  color: const Color(0x590A0503),
                  child: Stack(
                    children: [
                      Center(
                        child: Text(
                          'ROUND 2',
                          style: TextStyle(
                            fontFamily: 'BodoniModa',
                            fontSize: 40 * k,
                            letterSpacing: 6,
                            color: const Color(0xFFE2C27E),
                            decoration: TextDecoration.none,
                            shadows: const [
                              Shadow(
                                color: Color(0xFF5A3F14),
                                offset: Offset(0, 3),
                              ),
                            ],
                          ),
                        ),
                      ),
                      for (final (i, to) in const [
                        Offset(-150, -96),
                        Offset(150, -96),
                        Offset(150, 96),
                        Offset(-150, 96),
                      ].indexed)
                        Builder(
                          builder: (context) {
                            final dp = loopP(i * .12);
                            final d = _key(dp, const [
                              (0, 0),
                              (.92, 0),
                              (.97, 1),
                              (1, 1),
                            ], const Cubic(.2, .9, .3, 1));
                            final o = dp >= .93 ? 1.0 : 0.0;
                            return Positioned(
                              left: center.dx + to.dx * d * k - 13 * k,
                              top: center.dy + to.dy * d * k - 20 * k,
                              child: Opacity(
                                opacity: o,
                                child: LiarsPokerCardView(
                                  face: LiarsCardFace.back,
                                  width: 26 * k,
                                  rounded: true,
                                ),
                              ),
                            );
                          },
                        ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// 라이어스 벌칙 룰렛(LIAR WHEEL)입니다. 1000×1000 기준 수치를 줄여 그립니다.
class _LiarWheelPainter extends CustomPainter {
  _LiarWheelPainter({
    required this.spin,
    required this.labelOn,
    required this.safe,
    required this.safeScale,
  });

  final double spin;
  final bool labelOn;
  final double safe;
  final double safeScale;

  static const _k = 1.3;
  static const _sections = [
    true,
    false,
    false,
    false,
    true,
    false,
    false,
    false,
    true,
    false,
    false,
    false,
    true,
    false,
    false,
    false,
  ];

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 1000);
    const c = Offset(500, 500);
    Offset polar(double r, double a) =>
        c + Offset(r * math.cos(a), r * math.sin(a));
    const gold = Color(0xFFC9A25B);

    canvas.drawCircle(
      c,
      332 * _k,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF3A2A22), Color(0xFF140C09)],
        ).createShader(Rect.fromCircle(center: c, radius: 332 * _k)),
    );
    canvas.drawCircle(
      c,
      332 * _k,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4 * _k
        ..color = gold,
    );
    for (var i = 0; i < 24; i++) {
      final a = -math.pi / 2 + i * math.pi / 12;
      canvas.drawCircle(
        polar(304 * _k, a),
        12 * _k,
        Paint()
          ..color = i.isOdd ? const Color(0xFFFFF1C2) : const Color(0xFF8A7A4A),
      );
    }
    canvas.drawCircle(c, 284 * _k, Paint()..color = const Color(0xFF0D0912));

    // 회전하는 칸
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(spin);
    canvas.translate(-c.dx, -c.dy);
    final n = _sections.length;
    final sweep = 2 * math.pi / n;
    const rw = 276 * _k;
    for (var i = 0; i < n; i++) {
      final start = -math.pi / 2 + i * sweep;
      final bad = _sections[i];
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: rw),
        start,
        sweep,
        true,
        Paint()
          ..color = bad
              ? const Color(0xFF3A0712)
              : (i.isOdd ? const Color(0xFF22122F) : const Color(0xFF160C1F)),
      );
      canvas.drawLine(
        c,
        polar(rw, start),
        Paint()
          ..color = gold.withValues(alpha: .55)
          ..strokeWidth = 2 * _k,
      );
      final mid = start + sweep / 2;
      final m = polar(196 * _k, mid);
      if (bad) {
        canvas.save();
        canvas.translate(m.dx, m.dy);
        canvas.rotate(mid + math.pi / 2);
        final tp = TextPainter(
          text: const TextSpan(
            text: 'X',
            style: TextStyle(
              fontSize: 30 * _k,
              fontWeight: FontWeight.w700,
              color: Color(0xFFFFB3BC),
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
        canvas.restore();
      } else {
        canvas.drawCircle(
          m,
          4 * _k,
          Paint()..color = gold.withValues(alpha: .55),
        );
      }
    }
    canvas.restore();

    canvas.drawCircle(
      c,
      284 * _k,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4 * _k
        ..color = gold,
    );
    canvas.drawCircle(c, 92 * _k, Paint()..color = const Color(0xFF0D0912));
    canvas.drawCircle(
      c,
      92 * _k,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7 * _k
        ..color = const Color(0xFFE2C27E),
    );

    if (labelOn) {
      for (final (text, y) in const [('LIAR', 486.0), ('WHEEL', 524.0)]) {
        final tp = TextPainter(
          text: TextSpan(
            text: text,
            style: const TextStyle(
              fontFamily: 'BodoniModa',
              fontSize: 34,
              fontWeight: FontWeight.w700,
              color: Color(0xFFE2C27E),
              letterSpacing: 3,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, Offset(500 - tp.width / 2, y - tp.height * .78));
      }
    }
    if (safe > 0) {
      canvas.save();
      canvas.translate(c.dx, c.dy);
      canvas.scale(safeScale);
      canvas.translate(-c.dx, -c.dy);
      final a = safe.clamp(0.0, 1.0);
      canvas.drawCircle(
        c,
        92 * _k,
        Paint()..color = const Color(0xFF0F2A1C).withValues(alpha: a),
      );
      canvas.drawCircle(
        c,
        92 * _k,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 7 * _k
          ..color = const Color(0xFFA4D65E).withValues(alpha: a),
      );
      for (final (text, y, fs, w) in [
        (_t('생존', 'SAFE', '存活', '存活'), 500.0, 54.0, FontWeight.w900),
        ('SAFE', 552.0, 16.0, FontWeight.w400),
      ]) {
        final tp = TextPainter(
          text: TextSpan(
            text: text,
            style: TextStyle(
              fontSize: fs,
              fontWeight: w,
              color: const Color(0xFFC8F08A).withValues(alpha: a),
              letterSpacing: fs < 20 ? 3 : 0,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, Offset(500 - tp.width / 2, y - tp.height / 2));
      }
      canvas.restore();
    }

    // 위쪽 노란 바늘
    const tipY = 500 - 300 * _k + 82 * _k;
    const baseY = 500 - 300 * _k;
    final needle = Path()
      ..moveTo(500, tipY)
      ..lineTo(500 - 34 * _k, baseY)
      ..lineTo(500 + 34 * _k, baseY)
      ..close();
    canvas.drawPath(needle, Paint()..color = const Color(0xFFFFE27A));
    canvas.drawPath(
      needle,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6 * _k
        ..strokeJoin = StrokeJoin.round
        ..color = const Color(0xFF17110F),
    );
    canvas.drawCircle(
      const Offset(500, 500 - 300 * _k - 8 * _k),
      18 * _k,
      Paint()..color = const Color(0xFFFFF1C2),
    );
    canvas.drawCircle(
      const Offset(500, 500 - 300 * _k - 8 * _k),
      18 * _k,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4 * _k
        ..color = const Color(0xFF17110F),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_LiarWheelPainter old) =>
      old.spin != spin ||
      old.labelOn != labelOn ||
      old.safe != safe ||
      old.safeScale != safeScale;
}
