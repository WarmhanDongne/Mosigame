import 'package:flutter/material.dart';
import 'package:project00/platform/home/gamelist/models/game_info.dart';
import 'package:project00/platform/home/phone/screens/phone_room_waiting.dart';

import 'support/palette_preview_app.dart';

void main() => runApp(
  PalettePreviewApp(
    title: '휴대폰 대기실 태블릿 고정색',
    builder: (_) => const _TabletHeroPreview(),
  ),
);

class _TabletHeroPreview extends StatelessWidget {
  const _TabletHeroPreview();

  static final games = [
    GameInfo.fromJson({'id': 'liars_poker', 'name': '라이어스 포커'}),
    GameInfo.fromJson({'id': 'final_call', 'name': '파이널콜'}),
    GameInfo.fromJson({'id': 'russian_roulette', 'name': '러시안 룰렛'}),
  ];

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: Theme.of(context).colorScheme.primary,
    child: Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: PhoneWaitingTabletPickingHero(
          title: '게임 고르는 중…',
          message: '고르면 이 화면이 바로 시작 화면으로 바뀌어요',
          games: games,
        ),
      ),
    ),
  );
}
