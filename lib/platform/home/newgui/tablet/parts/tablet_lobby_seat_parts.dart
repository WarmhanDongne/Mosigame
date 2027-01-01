import 'dart:math' as math;

import 'package:game_kit/sound/sound_effects.dart';
import 'package:game_kit/sound/app_sounds.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:game_kit/mosi_ui/mosi_pressable.dart';
import 'package:game_kit/mosi_ui/mosi_text.dart';
import 'package:project00/platform/home/newgui/common/lobby_canvas.dart';
import 'package:project00/platform/home/newgui/common/lobby_controls.dart';
import 'package:project00/platform/home/newgui/common/lobby_float_painter.dart';
import 'package:project00/platform/home/newgui/common/lobby_models.dart';
import 'package:project00/platform/home/newgui/common/lobby_strings.dart';
import 'package:project00/platform/home/newgui/tablet/tablet_lobby_controller.dart';
import 'package:project00/platform/theme/lobby_float_tokens.dart';
import 'package:project00/platform/theme/lobby_prototype_style.dart';
import 'package:project00/platform/theme/lobby_seat_tokens.dart';

/// 자리 배치의 위쪽 줄입니다. 대기실 · 안내 · 면/모서리.
class LobbySeatTopBar extends StatelessWidget {
  const LobbySeatTopBar({
    super.key,
    required this.hint,
    required this.mode,
    this.onBack,
    this.onMode,
    this.showModes = true,
    this.sideLabel,
    this.cornerLabel,
  });

  final String hint;
  final SeatArrangement mode;
  final VoidCallback? onBack;
  final ValueChanged<SeatArrangement>? onMode;
  final bool showModes;
  final String? sideLabel;
  final String? cornerLabel;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    final locale = Localizations.maybeLocaleOf(context);
    return Padding(
      padding: EdgeInsets.only(
        left: m.px(LobbySeatSpec.barSide),
        right: m.px(LobbySeatSpec.barSide),
        top: m.px(LobbySeatSpec.barTop),
      ),
      child: SizedBox(
        height: m.px(LobbySeatSpec.barHeight),
        child: Stack(
          alignment: Alignment.center,
          children: <Widget>[
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: m.px(
                  LobbySeatSpec.hintSideRoom - LobbySeatSpec.barSide,
                ),
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: LobbyGlassPanel(
                  key: const Key('seat-layout-hint-pill'),
                  radius: 999,
                  padding: LobbySeatSpec.hintPadding * m.scale,
                  shadow: const <BoxShadow>[],
                  child: MosiText(
                    hint,
                    maxLines: 1,
                    style: LobbyProtoStyle.text(
                      m.px(LobbySeatSpec.hintFont),
                      locale: locale,
                    ),
                  ),
                ),
              ),
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: LobbyPillButton(
                key: const Key('seat-layout-back'),
                onPressed: onBack,
                horizontalPadding: 14,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Icon(
                      Icons.chevron_left_rounded,
                      size: m.px(18),
                      color: LobbyProtoStyle.ink,
                    ),
                    SizedBox(width: m.px(6)),
                    MosiText(
                      TabletLobbyText.waitRoom,
                      style: LobbyProtoStyle.text(m.px(15), locale: locale),
                    ),
                  ],
                ),
              ),
            ),
            if (showModes)
              Align(
                alignment: Alignment.centerRight,
                child: LobbySeatModeToggle(
                  key: const Key('seat-layout-mode-toggle'),
                  mode: mode,
                  onMode: onMode,
                  sideLabel: sideLabel,
                  cornerLabel: cornerLabel,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// 면 자리와 모서리 자리를 고르는 버튼입니다.
class LobbySeatModeToggle extends StatelessWidget {
  const LobbySeatModeToggle({
    super.key,
    required this.mode,
    required this.onMode,
    this.sideLabel,
    this.cornerLabel,
  });

  final SeatArrangement mode;
  final ValueChanged<SeatArrangement>? onMode;
  final String? sideLabel;
  final String? cornerLabel;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    VoidCallback? pick(SeatArrangement value) =>
        onMode == null ? null : () => onMode!(value);
    return Semantics(
      container: true,
      label: TabletLobbyText.aSeatMode,
      child: Container(
        height: m.px(LobbySeatSpec.barHeight),
        padding: EdgeInsets.all(m.px(4)),
        decoration: BoxDecoration(
          color: LobbyProtoStyle.surfaceA(.82),
          borderRadius: BorderRadius.circular(m.px(999)),
          border: Border.all(color: LobbyProtoStyle.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            _ModeChip(
              key: const Key('seat-layout-mode-side'),
              label: sideLabel ?? TabletLobbyText.modeSide,
              icon: Icons.add_road_rounded,
              selected: mode == SeatArrangement.side,
              onPressed: pick(SeatArrangement.side),
            ),
            SizedBox(width: m.px(4)),
            _ModeChip(
              key: const Key('seat-layout-mode-corner'),
              label: cornerLabel ?? TabletLobbyText.modeCorner,
              icon: Icons.crop_free_rounded,
              selected: mode == SeatArrangement.corner,
              onPressed: pick(SeatArrangement.corner),
            ),
          ],
        ),
      ),
    );
  }
}

class _ModeChip extends StatelessWidget {
  const _ModeChip({
    super.key,
    required this.label,
    required this.icon,
    required this.selected,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    final foreground = selected ? LobbyProtoStyle.surface : LobbyProtoStyle.ink;
    return MosiPressable(
      onPressed: onPressed,
      haptic: true,
      builder: (context, pressed) => AnimatedContainer(
        duration: LobbySeatSpec.state,
        height: m.px(44),
        padding: EdgeInsets.symmetric(horizontal: m.px(16)),
        decoration: BoxDecoration(
          color: selected
              ? LobbyProtoStyle.primary
              : LobbyProtoStyle.primaryA(0),
          borderRadius: BorderRadius.circular(m.px(999)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(icon, size: m.px(18), color: foreground),
            SizedBox(width: m.px(8)),
            MosiText(
              label,
              style: LobbyProtoStyle.text(
                m.px(15),
                weight: FontWeight.w700,
                color: foreground,
                locale: Localizations.maybeLocaleOf(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 자리 하나에 서 있는 캐릭터와 이름표입니다.
///
/// 로비에서 떠다니던 캐릭터가 그대로 내려와 섭니다. 끌거나 누른 동안 두 팔을
/// 들고 살짝 떠오르며, 이름표에 보라 테두리가 붙습니다. 태블릿은 누구의 기기도
/// 아니므로 '나' 표시는 두지 않습니다.
class LobbySeatCard extends StatelessWidget {
  const LobbySeatCard({
    super.key,
    required this.player,
    this.scale = 1,
    this.selected = false,
    this.dragging = false,
    this.calling = false,
    this.teamDot,
  });

  final LobbyPlayerView player;

  /// 사람이 많을 때 줄이는 비율입니다.
  final double scale;
  final bool selected;
  final bool dragging;

  /// 휴대폰에서 '내 자리 보기'를 눌렀는지입니다. 멀리서도 보이게 크게 뜁니다.
  final bool calling;

  /// 팀 게임에서 팀을 알려 주는 점 색입니다.
  final Color? teamDot;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    double px(double value) => m.px(value * scale);
    // 사람이 많아 캐릭터가 작아져도 이름은 멀리서 읽히는 크기로 둡니다.
    final nameScale = math.max(scale, LobbySeatSpec.nameMinScale);
    double tag(double value) => m.px(value * nameScale);
    final active = selected || dragging || calling;
    final dot = teamDot;
    return AnimatedScale(
      scale: calling
          ? LobbySeatSpec.callScale
          : active
          ? LobbySeatSpec.selectedScale
          : 1,
      duration: LobbySeatSpec.state,
      curve: Curves.easeOutCubic,
      child: SizedBox(
        width: px(LobbySeatSpec.card.width),
        height: px(LobbySeatSpec.card.height),
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.topCenter,
          children: <Widget>[
            Positioned.fill(
              child: ExcludeSemantics(
                child: LobbySeatCharacter(
                  player: player,
                  lifted: active,
                  calling: calling,
                ),
              ),
            ),
            Positioned(
              top: px(LobbySeatSpec.nameTop),
              left: 0,
              right: 0,
              height: tag(LobbySeatSpec.nameHeight),
              child: Center(
                child: AnimatedContainer(
                  duration: LobbySeatSpec.state,
                  height: tag(LobbySeatSpec.nameHeight),
                  padding: EdgeInsets.symmetric(
                    horizontal: tag(LobbySeatSpec.namePadding),
                  ),
                  decoration: BoxDecoration(
                    color: LobbyProtoStyle.surface,
                    borderRadius: BorderRadius.circular(tag(999)),
                    border: Border.all(color: LobbyProtoStyle.border),
                    boxShadow: active
                        ? <BoxShadow>[
                            BoxShadow(
                              color: LobbyProtoStyle.primaryA(.3),
                              blurRadius: tag(28),
                              offset: Offset(0, tag(14)),
                            ),
                            BoxShadow(
                              color: LobbyProtoStyle.primary,
                              spreadRadius: tag(LobbySeatSpec.haloOuter),
                            ),
                            BoxShadow(
                              color: LobbyProtoStyle.surface,
                              spreadRadius: tag(LobbySeatSpec.haloInner),
                            ),
                          ]
                        : <BoxShadow>[
                            BoxShadow(
                              color: LobbyProtoStyle.primaryA(.14),
                              blurRadius: tag(16),
                              offset: Offset(0, tag(6)),
                            ),
                          ],
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        if (dot != null) ...<Widget>[
                          LobbySeatTeamDot(color: dot),
                          SizedBox(width: tag(7)),
                        ],
                        MosiText(
                          player.name,
                          maxLines: 1,
                          style: LobbyProtoStyle.text(
                            tag(LobbySeatSpec.nameFont),
                            weight: FontWeight.w700,
                            locale: Localizations.maybeLocaleOf(context),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 자리에 선 캐릭터입니다. 두리번거리고, 눈을 깜박이고, 조금씩 숨 쉽니다.
class LobbySeatCharacter extends StatefulWidget {
  const LobbySeatCharacter({
    super.key,
    required this.player,
    this.lifted = false,
    this.calling = false,
  });

  final LobbyPlayerView player;

  /// 들어 올린 동안 두 팔을 듭니다.
  final bool lifted;

  /// 부르는 동안 제자리에서 통통 뜁니다.
  final bool calling;

  @override
  State<LobbySeatCharacter> createState() => _LobbySeatCharacterState();
}

class _LobbySeatCharacterState extends State<LobbySeatCharacter>
    with SingleTickerProviderStateMixin {
  final LobbyFloatImages _images = LobbyFloatImages();
  final ValueNotifier<double> _clock = ValueNotifier<double>(0);
  late final Ticker _ticker = createTicker((elapsed) {
    final now = elapsed.inMicroseconds / 1e6;
    if (widget.calling && _hops(now) != _hops(_clock.value)) {
      SoundEffects.play(context, AppSounds.step);
    }
    _clock.value = now;
  });

  /// 지금까지 발이 땅에 닿은 횟수입니다. 뛰는 높이(사인)가 0이 될 때마다 늘어납니다.
  static int _hops(double now) => now * LobbySeatSpec.hopSpeed ~/ math.pi;

  double _lift = 0;
  double _last = 0;

  double _advance() {
    final dt = (_clock.value - _last).clamp(0.0, .1);
    _last = _clock.value;
    _lift += ((widget.lifted ? 1 : 0) - _lift) * math.min(1, dt * 14);
    return _lift;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (still && _ticker.isActive) _ticker.stop();
    if (!still && !_ticker.isActive) _ticker.start();
  }

  @override
  void didUpdateWidget(LobbySeatCharacter oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  /// 보이지 않는 동안에는 큰 그림을 쥐고 있지 않습니다. 로비 안에도 숨은 자리 배치
  /// 층이 있어, 여기서 놓지 않으면 게임 중에도 메모리에 남습니다.
  void _sync() => _images.sync(<LobbyPlayerView>[
    if (TickerMode.valuesOf(context).enabled) widget.player,
  ], createLocalImageConfiguration(context));

  @override
  void dispose() {
    _ticker.dispose();
    _clock.dispose();
    _images.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _SeatCharacterPainter(
      this,
      Listenable.merge(<Listenable>[_clock, _images]),
    ),
  );
}

class _SeatCharacterPainter extends CustomPainter {
  _SeatCharacterPainter(this.state, Listenable repaint)
    : super(repaint: repaint);

  final _LobbySeatCharacterState state;

  @override
  void paint(Canvas canvas, Size size) {
    final player = state.widget.player;
    final k = size.width / LobbySeatSpec.card.width;
    final now = state._clock.value;
    final seed = (player.id.hashCode % 1000) / 1000;
    final lift = state._ticker.isActive
        ? state._advance()
        : (state.widget.lifted ? 1.0 : 0.0);
    canvas
      ..save()
      ..scale(k)
      ..drawOval(
        Rect.fromCenter(
          center: Offset(LobbySeatSpec.card.width / 2, LobbySeatSpec.shadowTop),
          width: 84 * (1 - lift * .2),
          height: 15 * (1 - lift * .2),
        ),
        Paint()
          ..color = LobbyProtoStyle.primaryA(.2 * (1 - lift * .4))
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
      );
    final hop = state.widget.calling && state._ticker.isActive
        ? math.sin(now * LobbySeatSpec.hopSpeed).abs() * LobbySeatSpec.hop
        : 0.0;
    final image = state._images.imageOf(player);
    if (image != null) {
      final bob = math.sin(now * 1.6 + seed * 6) * LobbySeatSpec.bob;
      final center = Offset(
        LobbySeatSpec.card.width / 2,
        LobbySeatSpec.characterCenter + bob - lift * LobbySeatSpec.lift - hop,
      );
      final paint = Paint()..filterQuality = FilterQuality.medium;
      if (player.floatAsset == null) {
        final face = Rect.fromCenter(center: center, width: 104, height: 104);
        canvas
          ..clipPath(Path()..addOval(face))
          ..drawImageRect(
            image,
            Offset.zero & Size(image.width.toDouble(), image.height.toDouble()),
            face,
            paint,
          );
      } else {
        // 4초쯤마다 한 번 옆을 보고 돌아옵니다.
        final look = math.sin(now * .9 + seed * 9);
        final column = look > .86
            ? LobbyFloatSpec.sheetColumns - 1
            : look > .7
            ? 3
            : look < -.86
            ? 0
            : look < -.7
            ? 1
            : 2;
        final blink = (now + seed * 3) % (2.8 + seed) < .13;
        final row = lift > .4
            ? LobbyFloatSpec.rowArmsUp
            : blink
            ? LobbyFloatSpec.rowBlink
            : LobbyFloatSpec.rowFront;
        final w = image.width / LobbyFloatSpec.sheetColumns;
        final h = image.height / LobbyFloatSpec.sheetRows;
        canvas
          ..translate(center.dx, center.dy)
          ..rotate(math.sin(now * 1.1 + seed * 7) * .03)
          ..drawImageRect(
            image,
            Rect.fromLTWH(column * w, row * h, w, h),
            Rect.fromCenter(
              center: Offset.zero,
              width: LobbySeatSpec.characterCell,
              height: LobbySeatSpec.characterCell,
            ),
            paint,
          );
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_SeatCharacterPainter old) => true;
}

/// 팀 색 점입니다. 흰 팀도 보이도록 옅은 테두리를 둡니다.
class LobbySeatTeamDot extends StatelessWidget {
  const LobbySeatTeamDot({super.key, required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    return Container(
      width: m.px(LobbySeatSpec.teamDot),
      height: m.px(LobbySeatSpec.teamDot),
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: LobbyProtoStyle.inkA(.35)),
      ),
    );
  }
}

/// 자리 배치를 끝내는 버튼입니다.
class LobbySeatDoneButton extends StatelessWidget {
  const LobbySeatDoneButton({super.key, required this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    return LobbyPrimaryButton(
      key: const ValueKey('lobby-seat-done'),
      label: TabletLobbyText.setDone,
      onPressed: onPressed,
      horizontalPadding: 24,
      icon: Icon(
        Icons.check_rounded,
        size: m.px(20),
        color: LobbyProtoStyle.surface,
      ),
    );
  }
}
