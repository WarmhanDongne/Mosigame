import 'package:flutter/material.dart';
import 'package:game_kit/mosi_ui/mosi_text.dart';
import 'package:game_mafia/game_copy.dart';
import 'package:game_mafia/game_theme.dart';
import 'package:game_mafia/shared/models/game_state.dart';
import 'package:game_mafia/tablet/src/room_director.dart';

/// 이름표입니다. 표 수나 역할이 공개되면 옆에 붙습니다.
class RoomNameTag extends StatelessWidget {
  const RoomNameTag({
    super.key,
    required this.name,
    required this.out,
    required this.role,
    required this.votes,
    required this.voted,
  });

  final String name;
  final bool out;
  final MafiaRole? role;
  final int votes;

  /// 투표를 마쳤는지입니다.
  final bool voted;

  @override
  Widget build(BuildContext context) {
    final role = this.role, mafia = role?.isMafia ?? false;
    final (badge, fill, ink) = role != null
        ? (
            MafiaCopy.role(role),
            mafia ? Colors.white : MafiaColors.role(role),
            mafia ? MafiaColors.role(role) : Colors.white,
          )
        : votes > 0
        ? (MafiaCopy.votes(votes), MafiaColors.red, Colors.white)
        : voted
        ? (MafiaCopy.done, MafiaColors.green, Colors.white)
        : ('', Colors.transparent, Colors.transparent);
    return AnimatedOpacity(
      opacity: out ? .62 : 1,
      duration: const Duration(milliseconds: 300),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 400),
        height: 36,
        constraints: const BoxConstraints(maxWidth: 260),
        padding: const EdgeInsets.symmetric(horizontal: 5),
        decoration: BoxDecoration(
          color: mafia ? MafiaColors.role(MafiaRole.mafia) : MafiaColors.note,
          borderRadius: BorderRadius.circular(5),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 7),
                child: MosiText(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style:
                      MafiaStyle.text(
                        21,
                        mafia ? Colors.white : const Color(0xFF1D1A26),
                        height: 1.2,
                      ).copyWith(
                        decoration: out ? TextDecoration.lineThrough : null,
                      ),
                ),
              ),
            ),
            if (badge.isNotEmpty)
              TweenAnimationBuilder<double>(
                key: ValueKey(badge),
                tween: Tween(begin: .4, end: 1),
                duration: const Duration(milliseconds: 380),
                curve: Curves.easeOutBack,
                builder: (_, scale, child) =>
                    Transform.scale(scale: scale, child: child),
                child: Container(
                  height: 26,
                  padding: const EdgeInsets.symmetric(horizontal: 9),
                  decoration: BoxDecoration(
                    color: fill,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Center(
                    widthFactor: 1,
                    child: MosiText(
                      badge,
                      style: MafiaStyle.text(15, ink, height: 1),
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

/// 살짝 기울어진 쪽지에 적은 안내입니다.
class RoomBanner extends StatelessWidget {
  const RoomBanner({
    super.key,
    required this.text,
    required this.tone,
    required this.unit,
  });

  final String text;
  final RoomBannerTone tone;
  final double unit;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Transform.rotate(
      angle: -.0175,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        constraints: BoxConstraints(maxWidth: 520 * unit),
        padding: EdgeInsets.symmetric(
          horizontal: 28 * unit,
          vertical: 9 * unit,
        ),
        decoration: BoxDecoration(
          color: switch (tone) {
            RoomBannerTone.day => MafiaColors.note,
            RoomBannerTone.night => MafiaColors.nightPanel,
            RoomBannerTone.alarm => MafiaColors.red,
          },
          boxShadow: [
            BoxShadow(
              color: const Color(0x66121C28),
              offset: Offset(0, 8 * unit),
              blurRadius: 16 * unit,
            ),
          ],
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: MosiText(
            text,
            maxLines: 1,
            style: MafiaStyle.text(27 * unit, switch (tone) {
              RoomBannerTone.day => MafiaColors.ink,
              RoomBannerTone.night => MafiaColors.nightInk,
              RoomBannerTone.alarm => Colors.white,
            }, spacing: -.8),
          ),
        ),
      ),
    ),
  );
}
