import 'package:flutter/material.dart';
import 'package:game_kit/sound/providers/sound_provider.dart';
import 'package:game_kit/tablet/widgets/game_settings_dialog.dart';
import 'package:project00/preview/support/preview_chrome.dart';
import 'package:project00/preview/support/preview_room.dart';
import 'package:provider/provider.dart';

/// 모든 태블릿 게임이 쓰는 설정 창을 바로 펼쳐 봅니다.
///
/// ```bash
/// flutter run -t lib/preview/game_settings_dialog_preview.dart
/// ```
void main() => runApp(buildGameSettingsDialogPreview());

Widget buildGameSettingsDialogPreview() =>
    ChangeNotifierProvider<SoundProvider>(
      create: (_) => PreviewSoundProvider(),
      child: const MosigamePreviewApp(
        title: '게임 설정 Preview',
        home: _GameSettingsDialogPreview(),
      ),
    );

class _GameSettingsDialogPreview extends StatefulWidget {
  const _GameSettingsDialogPreview();

  @override
  State<_GameSettingsDialogPreview> createState() =>
      _GameSettingsDialogPreviewState();
}

class _GameSettingsDialogPreviewState
    extends State<_GameSettingsDialogPreview> {
  final PreviewRoom _room = PreviewRoom();

  @override
  Widget build(BuildContext context) => Scaffold(
    body: TabletGameSettingsDialog(
      provider: _room,
      onRestartGame: () {},
      onEndGame: () {},
    ),
  );
}
