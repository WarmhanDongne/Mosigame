import 'package:flutter/material.dart';
import 'package:game_kit/phone/widgets/exit_modal.dart';
import 'package:game_kit/phone/widgets/game_menu.dart';
import 'package:game_kit/sound/providers/sound_provider.dart';
import 'package:game_kit/tablet/widgets/game_menu.dart';
import 'package:game_kit/tablet/widgets/game_settings_dialog.dart';
import 'package:game_liars_poker/shared/widgets/rule_summary.dart';
import 'package:project00/preview/support/preview_chrome.dart';
import 'package:project00/preview/support/preview_room.dart';
import 'package:provider/provider.dart';

/// 모든 게임이 함께 쓰는 게임 중 메뉴·설정·나가기를 확인합니다.
///
/// 넓은 창은 태블릿 메뉴(규칙·설정), 좁은 창은 휴대폰 메뉴(규칙·나가기)입니다.
///
/// ```bash
/// flutter run -t lib/preview/game_menu_preview.dart
/// ```
void main() => runApp(buildGameMenuPreview());

Widget buildGameMenuPreview() => ChangeNotifierProvider<SoundProvider>(
  create: (_) => PreviewSoundProvider(),
  child: const MosigamePreviewApp(title: '게임 중 메뉴', home: _GameMenuPreview()),
);

class _GameMenuPreview extends StatefulWidget {
  const _GameMenuPreview();

  @override
  State<_GameMenuPreview> createState() => _GameMenuPreviewState();
}

class _GameMenuPreviewState extends State<_GameMenuPreview> {
  final PreviewRoom _room = PreviewRoom();
  String _last = '';

  void _note(String text) => setState(() => _last = text);

  @override
  Widget build(BuildContext context) {
    final tablet = MediaQuery.sizeOf(context).shortestSide >= 600;
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.tertiaryContainer,
      body: Stack(
        fit: StackFit.expand,
        children: [
          Center(child: Text(_last)),
          if (tablet) _tablet() else _phone(),
        ],
      ),
    );
  }

  Widget _tablet() => TabletGameMenu(
    rules: (_) => LiarsPokerTabletRuleSummary(provider: _room),
    settings: (_) => TabletGameSettingsDialog(
      provider: _room,
      onRestartGame: () => _note('다시 시작'),
      onEndGame: () => _note('게임 끝내기'),
    ),
  );

  Widget _phone() => SafeArea(
    child: Align(
      alignment: Alignment.topRight,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: PhoneGameMenu(
          rules: (_) => const LiarsPokerPhoneRuleSummary(),
          onExit: (_) async {
            final leave = await SharedPhoneExitModal.show(
              context,
              characterId: 'pawn',
              roomCode: _room.roomCode,
            );
            _note(leave == true ? '나가기' : '계속하기');
          },
        ),
      ),
    ),
  );
}
