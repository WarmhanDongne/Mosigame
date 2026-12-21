import 'package:project00/platform/theme/platform_ui_dimensions.dart';
import 'package:project00/platform/theme/platform_paints.dart';
import 'package:flutter/material.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:game_kit/localization/game_locale.dart';
import 'package:project00/platform/home/room/models/room_player.dart';

//=======================휴대폰 참가자 목록==============================
class PhoneRoomParticipantList extends StatelessWidget {
  const PhoneRoomParticipantList({
    super.key,
    required this.players,
    this.compact = false,
    this.myUid,
  });

  final List<RoomPlayer> players;
  final bool compact;

  /// 이 휴대폰 사용자의 UID입니다. 해당 얼굴 오른쪽 아래에 '나' 표시를 붙입니다.
  final String? myUid;

  @override
  Widget build(BuildContext context) {
    final navy = context.mosiColor(MosiColors.navy);
    final violet = context.mosiColor(MosiColors.violet);
    final navyFaint = context.mosiColor(MosiColors.navyFaint);
    final muted = context.mosiColor(MosiColors.muted);
    final paper = context.mosiColor(MosiColors.paper);
    final ink = context.mosiColor(MosiColors.ink);
    final red = context.mosiColor(MosiColors.red);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              '참여자'.localized,
              style: MosiFonts.sans(
                size: PlatformUiDimensions.text18,
                weight: FontWeight.w700,
                color: navy,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              GameLocale.select(
                ko: '${players.length}명',
                en: '${players.length} players',
                zhHans: '${players.length} 人',
                zhHant: '${players.length} 人',
              ),
              style: MosiFonts.grotesk(
                size: PlatformUiDimensions.text14,
                weight: FontWeight.w700,
                color: violet,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (players.isEmpty)
          MosiDashedBorder(
            color: navyFaint,
            radius: 10,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              child: Text(
                '아직 참가자가 없습니다.'.localized,
                style: MosiFonts.sans(
                  size: PlatformUiDimensions.text13,
                  color: muted,
                ),
              ),
            ),
          )
        else
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: compact ? 10 : 14,
              vertical: compact ? 6 : 10,
            ),
            decoration: BoxDecoration(
              color: paper,
              border: Border.all(color: ink, width: 2),
              borderRadius: BorderRadius.circular(14),
            ),
            // 새 참가자는 작게 나타나 안착하고, 나간 자리는 접혀 남은 사람들이
            // 미끄러지듯 메웁니다(로비 연출 1번).
            child: MosiAnimatedItems<RoomPlayer>(
              items: players,
              keyOf: (player) => player.uid,
              spacing: 8,
              itemBuilder: (context, player) => SizedBox(
                height: compact ? 36 : 46,
                child: Row(
                  children: [
                    Stack(
                      key: ValueKey('participant-avatar-${player.uid}'),
                      clipBehavior: Clip.none,
                      children: [
                        MosiFace(
                          characterId: player.characterId,
                          size: compact ? 30 : 38,
                          ring: true,
                        ),
                        if (player.uid == myUid)
                          const Positioned(
                            right: -4,
                            bottom: -3,
                            child: _MeBadge(),
                          ),
                      ],
                    ),
                    SizedBox(width: compact ? 10 : 12),
                    Expanded(
                      child: Text(
                        player.nickname,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: MosiFonts.sans(
                          size: compact ? 14 : 16,
                          weight: FontWeight.w700,
                          color: navy,
                        ),
                      ),
                    ),
                    if (!player.isConnected)
                      MosiPill(
                        label: '연결 끊김'.localized,
                        color: red,
                        padding: EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 3,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// 목록에서 내 얼굴 오른쪽 아래에 겹치는 작은 표시입니다.
class _MeBadge extends StatelessWidget {
  const _MeBadge();

  @override
  Widget build(BuildContext context) => MosiPill(
    key: const Key('participant-me-badge'),
    label: '나'.localized,
    color: PlatformPaints.resolve(MosiColorTheme.of(context), MosiColors.ink),
    background: PlatformPaints.resolve(
      MosiColorTheme.of(context),
      MosiColors.lime,
    ),
    fontSize: PlatformUiDimensions.text9,
    padding: const EdgeInsets.symmetric(horizontal: 5),
  );
}
