import 'package:flutter/material.dart';
import 'package:project00/platform/home/phone/screens/phone_room_waiting.dart';
import 'package:project00/platform/home/room/models/room_player.dart';

import 'support/palette_preview_app.dart';

void main() => runApp(
  PalettePreviewApp(
    title: '휴대폰 대기실 참가자 요약',
    builder: (_) => const _ParticipantSummaryPreview(),
  ),
);

class _ParticipantSummaryPreview extends StatefulWidget {
  const _ParticipantSummaryPreview();

  @override
  State<_ParticipantSummaryPreview> createState() =>
      _ParticipantSummaryPreviewState();
}

class _ParticipantSummaryPreviewState
    extends State<_ParticipantSummaryPreview> {
  int count = 1;

  List<RoomPlayer> get players => [
    for (var index = 0; index < count; index++)
      RoomPlayer(
        uid: 'player-$index',
        nickname: index == 0 ? '우주인' : '친구 $index',
        characterId: index.isEven ? 'kindbear' : 'frog',
        isConnected: true,
        seatIndex: index,
        role: 'player',
        status: 'active',
        penaltyAttemptCount: 0,
      ),
  ];

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: Theme.of(context).colorScheme.surface,
    child: SafeArea(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                Text('$count명'),
                Expanded(
                  child: Slider(
                    value: count.toDouble(),
                    min: 0,
                    max: 8,
                    divisions: 8,
                    label: '$count명',
                    onChanged: (value) => setState(() => count = value.round()),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: PhoneWaitingParticipantSummary(
              players: players,
              myUid: count == 0 ? null : 'player-0',
            ),
          ),
        ],
      ),
    ),
  );
}
