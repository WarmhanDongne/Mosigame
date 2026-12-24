import 'package:flutter/material.dart';
import 'package:game_kit/models/game_room_context.dart';
import 'package:game_kit/mosi_ui/mosi_game_art.dart';
import 'package:game_kit/sound/providers/sound_provider.dart';
import 'package:game_kit/tablet/widgets/game_settings_dialog.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:project00/preview/support/preview_chrome.dart';

void main() => runApp(buildGameSettingsDialogPreview());

Widget buildGameSettingsDialogPreview() =>
    ChangeNotifierProvider<SoundProvider>(
      create: (_) => _PreviewSoundProvider(),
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
  String _game = 'liars_poker';

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Column(
      children: [
        PreviewControlBar(
          title: 'game_settings_dialog.dart',
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'liars_poker', label: Text('라이어스')),
                  ButtonSegment(value: 'final_call', label: Text('파이널콜')),
                  ButtonSegment(value: 'russian_roulette', label: Text('룰렛')),
                  ButtonSegment(value: 'strategy_yut', label: Text('전략윷')),
                ],
                selected: {_game},
                onSelectionChanged: (value) =>
                    setState(() => _game = value.single),
              ),
              const SizedBox(width: 12),
              // ELEVEN·마피아처럼 Align 없이 showDialog로 여는 실제 경로를 확인합니다.
              FilledButton(
                onPressed: _openAsDialog,
                child: const Text('showDialog로 열기'),
              ),
            ],
          ),
        ),
        Expanded(
          child: Center(
            child: TabletGameSettingsDialog(
              key: ValueKey(_game),
              provider: _PreviewRoomContext(_game),
              onRestartGame: () => _message('게임 재시작'),
              onEndGame: () => _message('게임 종료'),
            ),
          ),
        ),
      ],
    ),
  );

  Future<void> _openAsDialog() => showDialog<void>(
    context: context,
    builder: (_) => TabletGameSettingsDialog(
      provider: _PreviewRoomContext(_game),
      onRestartGame: () => _message('게임 재시작'),
      onEndGame: () => _message('게임 종료'),
    ),
  );

  void _message(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }
}

class _PreviewRoomContext extends GameRoomContext {
  _PreviewRoomContext(String game) : _game = _PreviewGameMetadata(game);

  final GameRoomMetadata _game;

  @override
  String get roomCode => 'ABCDE';
  @override
  GameRoomMetadata get selectedGame => _game;
  @override
  List<GameRoomPlayer> get players => const [];
  @override
  bool get isLeaving => false;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _PreviewGameMetadata implements GameRoomMetadata {
  const _PreviewGameMetadata(this.id);

  @override
  final String id;
  @override
  String get name => MosiGameArt.of(id).koreanName;
  @override
  String get imageUrl => '';
  @override
  String get ruleVideoUrl => '';
}

class _PreviewSoundProvider extends SoundProvider {
  _PreviewSoundProvider() : super(preferences: _PreviewPreferences());
}

class _PreviewPreferences implements SharedPreferencesAsync {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
