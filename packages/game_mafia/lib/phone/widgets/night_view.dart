import 'package:flutter/material.dart';
import 'package:game_kit/mosi_ui/mosi_pressable.dart';
import 'package:game_kit/mosi_ui/mosi_text.dart';
import 'package:game_mafia/game_copy.dart';
import 'package:game_mafia/game_theme.dart';
import 'package:game_mafia/phone/widgets/night_props.dart';
import 'package:game_mafia/phone/widgets/board_parts.dart';
import 'package:game_mafia/shared/models/game_state.dart';

/// 밤에 한 사람을 고르는 화면입니다(마피아·경찰·의사).
class MafiaNightView extends StatelessWidget {
  const MafiaNightView({
    super.key,
    required this.view,
    required this.secret,
    required this.uid,
    required this.target,
    required this.busy,
    required this.height,
    required this.onTarget,
    required this.onConfirm,
  });

  final MafiaView view;
  final MafiaSecret secret;
  final String uid;

  /// 지금 고른 사람입니다.
  final String? target;
  final bool busy;
  final double height;
  final ValueChanged<String> onTarget;
  final VoidCallback onConfirm;

  static const _gridTop = 160.0;

  @override
  Widget build(BuildContext context) {
    final role = secret.role ?? MafiaRole.citizen;
    final police = role == MafiaRole.police, doctor = role == MafiaRole.doctor;
    final duo = secret.mates.isNotEmpty, locked = secret.locked;
    final people = [
      for (final player in view.players)
        if (player.alive &&
            (player.uid != uid || doctor) &&
            !secret.mates.containsKey(player.uid))
          player,
    ];
    String nameOf(String uid) =>
        uid == this.uid ? MafiaCopy.me : view.player(uid)?.nickname ?? '';
    final room = height - 844 + 548, target = this.target;
    final agree = secret.agrees(target);
    final result = target == null ? null : secret.checked[target];
    final title = locked && target != null
        ? police && result != null
              ? MafiaCopy.found(nameOf(target), mafia: result)
              : MafiaCopy.aimed(role, nameOf(target))
        : MafiaCopy.ask(role);
    final scale =
        MafiaPhotoGrid.rowHeight(people.length, room) /
        MafiaPhotoGrid.cell.height;
    final chosen = people.indexWhere((player) => player.uid == target);
    final tops = [
      for (var i = 0; i < people.length; i++)
        MafiaPhotoGrid.topOf(i, people.length, room) +
            Offset(18, _gridTop + 14 * scale),
    ];
    return Stack(
      clipBehavior: Clip.none,
      children: [
        if (role.isMafia)
          for (var i = 0; i < (people.length / 2).ceil(); i++)
            Positioned(
              left: 0,
              top: 150 + i * MafiaPhotoGrid.rowHeight(people.length, room),
              child: const MafiaRope(),
            ),
        Positioned(
          left: 16,
          right: 16,
          top: 90,
          height: 56,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: MosiText(
              title,
              style: role.isMafia && !locked
                  ? MafiaStyle.brush(44, const Color(0xFFFFE3DF))
                  : MafiaStyle.text(34, Colors.white, spacing: -1),
            ),
          ),
        ),
        if (police && chosen >= 0)
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(painter: _YarnPainter(tops, chosen)),
            ),
          ),
        Positioned(
          left: 18,
          top: _gridTop,
          child: MafiaPhotoGrid(
            count: people.length,
            room: room,
            builder: (_, index) {
              final player = people[index], selected = index == chosen;
              return MosiPressable(
                onPressed: locked ? null : () => onTarget(player.uid),
                semanticLabel: nameOf(player.uid),
                builder: (_, _) => MafiaNightPhoto(
                  police: police,
                  doctor: doctor,
                  characterId: player.characterId,
                  name: nameOf(player.uid),
                  index: index,
                  selected: selected,
                  dimmed: chosen >= 0 && !selected,
                  mates: [
                    for (final mate in secret.mates.entries)
                      if (mate.value == player.uid) nameOf(mate.key),
                  ],
                  struck: locked && selected,
                  stamp: selected && locked && police && result != null
                      ? (
                          result
                              ? MafiaCopy.role(MafiaRole.mafia)
                              : MafiaCopy.clean,
                          result ? MafiaColors.stamp : MafiaColors.blue,
                        )
                      : null,
                ),
              );
            },
          ),
        ),
        if (duo && !locked)
          Positioned(
            left: 20,
            right: 20,
            bottom: 98,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: MosiText(
                agree
                    ? MafiaCopy.agreed
                    : MafiaCopy.mustAgree([
                        for (final mate in secret.mates.keys) nameOf(mate),
                      ]),
                style: MafiaStyle.text(
                  16,
                  const Color(0xFFFFE3DF),
                  weight: FontWeight.w700,
                ),
              ),
            ),
          ),
        Positioned(
          left: 20,
          right: 20,
          bottom: 26,
          child: MafiaButton(
            room: role,
            label: locked
                ? MafiaCopy.decided
                : target == null
                ? MafiaCopy.chooseOne
                : duo && !agree
                ? MafiaCopy.waitMate
                : MafiaCopy.confirmTarget(role, nameOf(target), duo: duo),
            onPressed: locked || busy || target == null || (duo && !agree)
                ? null
                : onConfirm,
          ),
        ),
      ],
    );
  }
}

/// 고른 사람과 다른 사진들을 잇는 빨간 실입니다.
class _YarnPainter extends CustomPainter {
  const _YarnPainter(this.pins, this.chosen);
  final List<Offset> pins;
  final int chosen;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFD61F2B)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    for (final pin in pins) {
      canvas.drawLine(pins[chosen], pin, paint);
    }
  }

  @override
  bool shouldRepaint(_YarnPainter old) =>
      old.chosen != chosen || old.pins.length != pins.length;
}

/// 모두 같은 밤의 덮개입니다. 직업을 알 수 있는 것은 아무것도 보여 주지 않습니다.
class MafiaCoverView extends StatelessWidget {
  const MafiaCoverView({super.key, required this.alive, required this.begins});

  final bool alive;

  /// 밤이 막 시작됐는지입니다. 아니면 아침을 기다리는 중입니다.
  final bool begins;

  @override
  Widget build(BuildContext context) => Align(
    alignment: const Alignment(0, .34),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          MosiText(
            !alive
                ? MafiaCopy.nightNow
                : begins
                ? MafiaCopy.nightFell
                : MafiaCopy.choosing,
            textAlign: TextAlign.center,
            style: MafiaStyle.text(32, const Color(0xFFF6F1DC), spacing: -.8),
          ),
          const SizedBox(height: 8),
          MosiText(
            !alive
                ? MafiaCopy.justWatch
                : begins
                ? MafiaCopy.coverScreen
                : MafiaCopy.waitMorning,
            textAlign: TextAlign.center,
            style: MafiaStyle.text(
              17,
              const Color(0xFFD5DBF5),
              weight: FontWeight.w500,
              height: 1.55,
            ),
          ),
        ],
      ),
    ),
  );
}
