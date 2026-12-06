import 'package:flutter/material.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:game_kit/mosi_ui/mosi_game_art.dart';
import 'package:game_kit/player_layouts/models/player_layout.dart';
import 'package:game_kit/player_layouts/widgets/player_layout_editor.dart';
import 'package:game_liars_poker/game_assets.dart';
import 'package:game_liars_poker/gen/assets.gen.dart';

void main() => runApp(const _LiarsTwoPlayerPreviewApp());

class _LiarsTwoPlayerPreviewApp extends StatelessWidget {
  const _LiarsTwoPlayerPreviewApp();

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      fontFamily: MosiFonts.bodyFamily(const Locale('ko')),
      fontFamilyFallback: MosiFonts.fallbacks(const Locale('ko')),
    ),
    home: const _LiarsTwoPlayerLayoutPreview(),
  );
}

class _LiarsTwoPlayerLayoutPreview extends StatelessWidget {
  const _LiarsTwoPlayerLayoutPreview();

  static final _layout = PlayerLayoutModel(
    players: const [
      PlayerLayoutPlayer(
        uid: 'liars-a',
        nickname: '물안경',
        characterId: 'kindbear',
        seatIndex: 0,
      ),
      PlayerLayoutPlayer(
        uid: 'liars-b',
        nickname: '양동이',
        characterId: 'whale',
        seatIndex: 1,
      ),
    ],
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: MosiSeatTheme.liarsPoker.ground,
    body: PlayerLayoutEditor(
      initialLayout: _layout,
      tableColor: MosiSeatTheme.liarsPoker.table,
      tableImage: Assets.games.liarsPoker.images.layout.layoutTable.game
          .provider(),
      chairImage: Assets.games.liarsPoker.images.layout.layoutChair.game
          .provider(),
      seatTheme: MosiSeatTheme.liarsPoker,
      zoomHandoff: false,
      onPrepare: (_) async => true,
      onComplete: (_) {},
      onCancel: () async => false,
    ),
  );
}
