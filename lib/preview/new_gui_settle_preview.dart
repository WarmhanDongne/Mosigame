import 'package:flutter/material.dart';
import 'package:project00/platform/home/collection/lobby_progress.dart';
import 'package:project00/platform/home/collection/lobby_settlement.dart';
import 'package:project00/platform/home/newgui/phone/phone_settle_view.dart';

/// 게임을 나간 뒤 휴대폰에 나오는 정산 화면 미리보기입니다.
///
/// ```bash
/// flutter run -t lib/preview/new_gui_settle_preview.dart
/// ```
void main() => runApp(const SettlePreview());

class SettlePreview extends StatefulWidget {
  const SettlePreview({super.key});

  @override
  State<SettlePreview> createState() => _SettlePreviewState();
}

class _SettlePreviewState extends State<SettlePreview> {
  static const _characters = ['cat', 'kindbear', 'hedgehog', 'donut'];
  LobbyGameOutcome _outcome = LobbyGameOutcome.win;
  int _character = 0;
  int _run = 0;
  bool _ready = false;

  @override
  Widget build(BuildContext context) {
    final win = _outcome == LobbyGameOutcome.win;
    final after = LobbyPlayRecord(
      plays: 12,
      wins: win ? 6 : 5,
      bestStreak: _ready ? 3 : 2,
      friends: 17,
      gamesWon: 3,
    );
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: Column(
          children: [
            Expanded(
              child: PhoneSettleView(
                key: ValueKey(_run),
                characterId: _characters[_character],
                settlement: LobbySettlement(
                  gameName: '파이널콜',
                  outcome: _outcome,
                  before: const LobbyPlayRecord(plays: 11, wins: 5),
                  after: after,
                  streakBefore: 2,
                  streakAfter: win ? 3 : 0,
                ),
                collection: LobbyCollection(
                  record: after,
                  unlocked: const {'icepop', 'pudding'},
                ),
                onDone: () => setState(() => _run += 1),
                onUnlock: (_) {},
              ),
            ),
            SizedBox(
              height: 40,
              child: Row(
                children: [
                  for (final o in LobbyGameOutcome.values)
                    TextButton(
                      onPressed: () => setState(() {
                        _outcome = o;
                        _run += 1;
                      }),
                      child: Text(o.name),
                    ),
                  TextButton(
                    onPressed: () => setState(() {
                      _character = (_character + 1) % _characters.length;
                      _run += 1;
                    }),
                    child: const Text('캐릭터'),
                  ),
                  TextButton(
                    onPressed: () => setState(() {
                      _ready = !_ready;
                      _run += 1;
                    }),
                    child: const Text('해금'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
