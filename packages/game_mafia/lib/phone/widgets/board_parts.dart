// [board_parts.dart] 는 마피아 휴대폰 화면이 함께 쓰는 부품을 모은 파일이다.
//
// - 배경([MafiaGround]) · 신분 단추([MafiaIdBar]) · 쪽지([MafiaNote]) · 큰 버튼([MafiaButton])
// - 사진 격자([MafiaPhotoGrid])와 사진([MafiaPhoto]), 손으로 그린 표시([MafiaScribble])
import 'dart:math' as math;

import 'package:game_kit/phone/widgets/game_menu.dart';
import 'package:game_mafia/shared/widgets/rule_summary.dart';
import 'package:flutter/material.dart';
import 'package:game_kit/characters/character_mood.dart';
import 'package:game_kit/characters/character_mood_view.dart';
import 'package:game_kit/mosi_ui/mosi_pressable.dart';
import 'package:game_kit/mosi_ui/mosi_text.dart';
import 'package:game_kit/phone/widgets/show_header.dart';
import 'package:game_mafia/game_copy.dart';
import 'package:game_mafia/game_theme.dart';
import 'package:game_mafia/shared/models/game_state.dart';
import 'package:game_mafia/shared/widgets/role_art.dart';

/// 화면을 가득 채우는 배경입니다. [room]은 역할마다 다른 방이고, null이면 낮의 취조실입니다.
class MafiaGround extends StatelessWidget {
  const MafiaGround({super.key, this.room, this.cover = false});
  final MafiaRole? room;
  final bool cover;

  static const _nightRooms = {
    MafiaRole.mafia: RadialGradient(
      center: Alignment(0, -.76),
      radius: 1.6,
      colors: [
        Color(0xFFE01820),
        Color(0xFF8E0A11),
        Color(0xFF3A0306),
        Color(0xFF160102),
      ],
      stops: [0, .34, .7, 1],
    ),
    MafiaRole.police: RadialGradient(
      center: Alignment(0, -.6),
      radius: 1.5,
      colors: [Color(0xFF3B5688), Color(0xFF1D2F56), Color(0xFF0B1429)],
      stops: [0, .46, 1],
    ),
    MafiaRole.doctor: RadialGradient(
      center: Alignment(0, -.2),
      radius: 1.3,
      colors: [Color(0xFF17616B), Color(0xFF0A3640), Color(0xFF041A20)],
      stops: [0, .5, 1],
    ),
  };

  @override
  Widget build(BuildContext context) {
    final room = this.room;
    if (cover) return _picture(MafiaImages.phoneCover);
    if (room == null) return _picture(MafiaImages.phoneDay);
    if (room == MafiaRole.citizen) return _picture(MafiaImages.phoneCitizen);
    return Stack(
      fit: StackFit.expand,
      children: [
        DecoratedBox(decoration: BoxDecoration(gradient: _nightRooms[room])),
        if (room != MafiaRole.doctor)
          Opacity(
            opacity: room == MafiaRole.mafia ? .1 : .14,
            child: const Image(
              image: AssetImage(MafiaImages.grain),
              repeat: ImageRepeat.repeat,
              fit: BoxFit.none,
              excludeFromSemantics: true,
            ),
          ),
        if (room == MafiaRole.police)
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: Alignment(0, -1.1),
                radius: 1.1,
                colors: [Color(0x6BFFECBA), Color(0x00FFECBA)],
              ),
            ),
          ),
      ],
    );
  }

  static Widget _picture(String asset) => Image.asset(
    asset,
    fit: BoxFit.cover,
    alignment: Alignment.bottomCenter,
    excludeFromSemantics: true,
  );
}

/// 내 얼굴과 닉네임입니다. 누르면 신분을 잠깐 보여 줍니다([onPeek]).
class MafiaIdBar extends StatelessWidget {
  const MafiaIdBar({
    super.key,
    required this.characterId,
    required this.nickname,
    required this.onPeek,
    required this.deadlineAt,
    required this.totalSeconds,
    required this.showTimer,
    required this.warnsTimeUp,
    required this.onExit,
  });

  final String? characterId;
  final String nickname;

  /// 신분이 이미 보이는 화면에서는 null입니다.
  final VoidCallback? onPeek;
  final int deadlineAt;
  final int totalSeconds;
  final bool showTimer;
  final bool warnsTimeUp;
  final void Function(Offset origin)? onExit;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 70,
    child: Row(
      children: [
        Expanded(
          child: Align(
            alignment: Alignment.centerLeft,
            child: MosiPressable(
              onPressed: onPeek,
              semanticLabel: onPeek == null
                  ? nickname
                  : '$nickname, ${MafiaCopy.showRole}',
              builder: (_, pressed) =>
                  Transform.scale(scale: pressed ? .97 : 1, child: _pill()),
            ),
          ),
        ),
        if (showTimer) ...[
          const SizedBox(width: 8),
          ShowPhoneTimer(
            expiresAt: deadlineAt == 0 ? null : deadlineAt,
            totalSeconds: totalSeconds,
            warnsTimeUp: warnsTimeUp,
            style: MafiaStyle.header,
          ),
        ],
        if (onExit != null) ...[
          const SizedBox(width: 8),
          PhoneGameMenu(rules: (_) => const MafiaPhoneRules(), onExit: onExit!),
        ],
      ],
    ),
  );

  Widget _pill() => Stack(
    clipBehavior: Clip.none,
    children: [
      Container(
        height: 66,
        margin: EdgeInsets.only(right: onPeek == null ? 0 : 14),
        padding: EdgeInsets.fromLTRB(5, 5, onPeek == null ? 24 : 34, 5),
        decoration: BoxDecoration(
          color: const Color(0xDB100B0D),
          borderRadius: const BorderRadius.horizontal(
            left: Radius.circular(33),
            right: Radius.circular(14),
          ),
          border: Border.all(
            color: Colors.white.withValues(alpha: .3),
            width: 1.5,
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x59140802),
              offset: Offset(0, 6),
              blurRadius: 14,
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            ShowPhoneFace(
              characterId: characterId,
              size: 54,
              ring: MafiaColors.paper,
              ringWidth: 3,
              me: true,
            ),
            const SizedBox(width: 13),
            Flexible(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  MosiText(
                    nickname,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: MafiaStyle.text(
                      20,
                      const Color(0xFFFFF3DA),
                      height: 1.25,
                    ),
                  ),
                  if (onPeek != null)
                    MosiText(
                      MafiaCopy.showRole,
                      maxLines: 1,
                      style: MafiaStyle.text(
                        14,
                        const Color(0xFFF3EADB),
                        weight: FontWeight.w700,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
      if (onPeek != null)
        Positioned(
          right: 0,
          top: 6,
          child: Transform.rotate(
            angle: .17,
            child: Image.asset(MafiaImages.idCard, width: 40, height: 54),
          ),
        ),
    ],
  );
}

/// 벽에 붙인 쪽지 모양의 안내입니다.
class MafiaNote extends StatelessWidget {
  const MafiaNote({
    super.key,
    required this.title,
    this.body = '',
    this.big = false,
  });

  final String title;
  final String body;
  final bool big;

  @override
  Widget build(BuildContext context) => Transform.rotate(
    angle: big ? .0175 : -.0175,
    child: Container(
      padding: big
          ? const EdgeInsets.fromLTRB(12, 14, 12, 16)
          : const EdgeInsets.fromLTRB(14, 6, 14, 7),
      decoration: const BoxDecoration(
        color: MafiaColors.note,
        boxShadow: [
          BoxShadow(
            color: Color(0x57121C28),
            offset: Offset(0, 7),
            blurRadius: 14,
          ),
        ],
      ),
      child: Semantics(
        liveRegion: true,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: MosiText(
                title,
                textAlign: TextAlign.center,
                style: MafiaStyle.text(
                  big ? 28 : 23,
                  MafiaColors.ink,
                  spacing: -.7,
                ),
              ),
            ),
            if (body.isNotEmpty)
              FittedBox(
                fit: BoxFit.scaleDown,
                child: MosiText(
                  body,
                  textAlign: TextAlign.center,
                  style: MafiaStyle.text(
                    big ? 16 : 14,
                    MafiaColors.ink,
                    weight: FontWeight.w500,
                    height: 1.45,
                  ),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}

/// 화면 맨 아래의 큰 버튼입니다. 방마다 색과 모서리가 다릅니다.
class MafiaButton extends StatelessWidget {
  const MafiaButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.room,
  });

  final String label;
  final VoidCallback? onPressed;

  /// 밤의 방입니다. null이면 낮의 빨간 버튼입니다.
  final MafiaRole? room;

  @override
  Widget build(BuildContext context) {
    final (fill, ink, radius, line) = switch (room) {
      MafiaRole.mafia => (
        const Color(0xFF120102),
        Colors.white,
        14.0,
        const Color(0xFFE8494B),
      ),
      MafiaRole.police => (
        MafiaColors.gold,
        const Color(0xFF141C2C),
        12.0,
        null,
      ),
      MafiaRole.doctor => (
        const Color(0xFF12B877),
        const Color(0xFF03201A),
        33.0,
        null,
      ),
      MafiaRole.citizen => (
        const Color(0xFFE9BE5E),
        const Color(0xFF241804),
        10.0,
        null,
      ),
      null => (MafiaColors.red, Colors.white, 14.0, null),
    };
    return MosiPressable(
      onPressed: onPressed,
      semanticLabel: label,
      builder: (_, pressed) => AnimatedOpacity(
        opacity: onPressed == null ? .62 : 1,
        duration: const Duration(milliseconds: 200),
        child: Container(
          height: 66,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          alignment: Alignment.center,
          transform: Matrix4.translationValues(0, pressed ? 3 : 0, 0),
          decoration: BoxDecoration(
            color: fill,
            borderRadius: BorderRadius.circular(radius),
            border: line == null ? null : Border.all(color: line, width: 2),
            boxShadow: room == null
                ? const [
                    BoxShadow(
                      color: Color(0x59121C28),
                      offset: Offset(0, 8),
                      blurRadius: 16,
                    ),
                  ]
                : null,
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: MosiText(label, style: MafiaStyle.text(21, ink)),
          ),
        ),
      ),
    );
  }
}

/// 사람 사진을 두 줄로 거는 격자입니다. 홀수면 마지막 한 장을 가운데에 둡니다.
///
/// 사진 한 칸은 176×183으로 그리고, 줄이 많아 [room]에 다 들어가지 않으면 함께 줄입니다.
class MafiaPhotoGrid extends StatelessWidget {
  const MafiaPhotoGrid({
    super.key,
    required this.count,
    required this.room,
    required this.builder,
  });

  static const cell = Size(176, 183);
  static const width = 354.0;

  final int count;
  final double room;
  final Widget Function(BuildContext context, int index) builder;

  static double rowHeight(int count, double room) =>
      math.min(cell.height, room / math.max(1, (count / 2).ceil()));

  /// [index]번째 사진 위쪽 가운데입니다(격자 왼쪽 위 기준).
  static Offset topOf(int index, int count, double room) => Offset(
    width *
        (count.isOdd && index == count - 1
            ? .5
            : index.isOdd
            ? .75
            : .25),
    (index ~/ 2) * rowHeight(count, room),
  );

  @override
  Widget build(BuildContext context) {
    final height = rowHeight(count, room), scale = height / cell.height;
    return SizedBox(
      width: width,
      height: height * (count / 2).ceil(),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          for (var i = 0; i < count; i++)
            Positioned(
              left: topOf(i, count, room).dx - cell.width * scale / 2,
              top: topOf(i, count, room).dy,
              width: cell.width * scale,
              height: height,
              child: FittedBox(
                fit: BoxFit.fill,
                clipBehavior: Clip.none,
                child: SizedBox.fromSize(
                  size: cell,
                  child: builder(context, i),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// 사진마다 조금씩 다르게 기울인 각도(도)입니다.
double mafiaPhotoTilt(int index) =>
    const [-3, 2, 1.5, -2, 2.5, -1.5, 1, -2.5][index % 8] * math.pi / 180;

/// 압정으로 붙인 즉석 사진입니다(낮 화면).
class MafiaPhoto extends StatelessWidget {
  const MafiaPhoto({
    super.key,
    required this.characterId,
    required this.name,
    required this.index,
    this.gray = false,
    this.mark,
  });

  final String characterId;
  final String name;

  /// 앉은 순서입니다. 바탕색과 기울기를 정합니다.
  final int index;
  final bool gray;
  final MafiaMark? mark;

  @override
  Widget build(BuildContext context) => Stack(
    clipBehavior: Clip.none,
    children: [
      Positioned(
        left: 24,
        top: 10,
        width: 128,
        height: 154,
        child: Transform.rotate(
          angle: mafiaPhotoTilt(index),
          child: _wash(
            Stack(
              clipBehavior: Clip.none,
              children: [
                const Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: MafiaColors.paper,
                      boxShadow: [
                        BoxShadow(
                          color: Color(0x6B121C28),
                          offset: Offset(0, 8),
                          blurRadius: 13,
                        ),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  top: 0,
                  height: 116,
                  child: ColoredBox(
                    color: MafiaColors.tints[index % MafiaColors.tints.length],
                    child: Center(
                      child: CharacterMoodView(
                        characterId: characterId,
                        size: 108,
                        mood: CharacterMood.scared,
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: 6,
                  right: 6,
                  bottom: 4,
                  height: 28,
                  child: MafiaPhotoName(name, color: MafiaColors.ink),
                ),
                const Positioned(left: 56, top: -7, child: MafiaPin()),
              ],
            ),
          ),
        ),
      ),
      if (mark != null) Positioned.fill(child: MafiaScribble(mark!)),
    ],
  );

  Widget _wash(Widget child) =>
      gray ? ColorFiltered(colorFilter: mafiaGray, child: child) : child;
}

class MafiaPhotoName extends StatelessWidget {
  const MafiaPhotoName(this.name, {super.key, required this.color, this.glow});
  final String name;
  final Color color;
  final Color? glow;

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    child: MosiText(
      name,
      maxLines: 1,
      style: MafiaStyle.text(19, color, height: 1.45).copyWith(
        shadows: glow == null
            ? null
            : [Shadow(color: glow!, blurRadius: 6), Shadow(color: glow!)],
      ),
    ),
  );
}

/// 빨간 압정입니다.
class MafiaPin extends StatelessWidget {
  const MafiaPin({super.key, this.size = 16});
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      gradient: const RadialGradient(
        center: Alignment(-.3, -.4),
        radius: .8,
        colors: [Color(0xFFFF8A80), MafiaColors.stamp, Color(0xFF7C0A10)],
        stops: [0, .6, 1],
      ),
      boxShadow: [
        BoxShadow(
          color: const Color(0x80000000),
          offset: Offset(size * .18, size * .3),
          blurRadius: size * .3,
        ),
      ],
    ),
  );
}

/// 사진 위에 손으로 그린 표시입니다.
enum MafiaMark { doubt, trust, out, chosen, mate }

class MafiaScribble extends StatelessWidget {
  const MafiaScribble(this.mark, {super.key});
  final MafiaMark mark;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: TweenAnimationBuilder<double>(
      key: ValueKey(mark),
      tween: Tween(begin: 0, end: 1),
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 420),
      curve: Curves.easeOut,
      builder: (_, t, _) => CustomPaint(painter: _ScribblePainter(mark, t)),
    ),
  );
}

class _ScribblePainter extends CustomPainter {
  const _ScribblePainter(this.mark, this.t);
  final MafiaMark mark;
  final double t;

  static Path _shape(MafiaMark mark) => switch (mark) {
    MafiaMark.doubt =>
      Path()
        ..moveTo(66, 46)
        ..cubicTo(68, 14, 116, 14, 114, 50)
        ..cubicTo(112, 74, 88, 72, 88, 92)
        ..moveTo(88, 112)
        ..lineTo(88, 114),
    MafiaMark.trust =>
      Path()
        ..moveTo(48, 84)
        ..lineTo(78, 114)
        ..lineTo(134, 46),
    MafiaMark.out =>
      Path()
        ..moveTo(40, 34)
        ..lineTo(136, 132)
        ..moveTo(136, 34)
        ..lineTo(40, 132),
    MafiaMark.chosen =>
      Path()
        ..moveTo(98, 8)
        ..cubicTo(47, 3, 22, 30, 26, 70)
        ..cubicTo(29, 113, 62, 127, 96, 124)
        ..cubicTo(136, 120, 156, 93, 150, 55)
        ..cubicTo(145, 21, 112, 7, 76, 16),
    MafiaMark.mate =>
      Path()
        ..moveTo(100, 14)
        ..cubicTo(48, 8, 20, 36, 22, 72)
        ..cubicTo(24, 110, 58, 126, 94, 124)
        ..cubicTo(136, 122, 158, 98, 154, 62)
        ..cubicTo(150, 28, 118, 14, 78, 22),
  };

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = switch (mark) {
        MafiaMark.doubt => 12,
        MafiaMark.trust => 13,
        MafiaMark.out => 10,
        MafiaMark.chosen => 7.5,
        MafiaMark.mate => 5,
      }
      ..color = switch (mark) {
        MafiaMark.trust => MafiaColors.trust,
        MafiaMark.mate => Colors.white,
        _ => MafiaColors.mark,
      };
    final metrics = _shape(mark).computeMetrics().toList();
    var left = metrics.fold(0.0, (sum, metric) => sum + metric.length) * t;
    for (final metric in metrics) {
      if (left <= 0) break;
      canvas.drawPath(
        metric.extractPath(0, math.min(left, metric.length)),
        paint,
      );
      left -= metric.length;
    }
  }

  @override
  bool shouldRepaint(_ScribblePainter old) => old.t != t || old.mark != mark;
}
