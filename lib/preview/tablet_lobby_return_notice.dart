// #365 태블릿 결과 화면 인원 부족 로비 이동 Preview.
// 실제 앱이 게임 라우트를 감싸는 TabletLobbyReturnGuard를 그대로 씁니다.
// 방 상태(RoomProvider) 대신 ValueNotifier로 "서버가 방을 대기실로 되돌림"을 흉내 냅니다.
//
// 확인할 것:
// - 결과 화면에서 [참가자 퇴장 → 대기실 복귀]를 누르면 "인원 부족으로 로비로 이동합니다"가
//   1초 보인 뒤 게임 화면이 닫히고 로비로 돌아옵니다(실제 exitGameRoute 사용).
// - [다시 하기 실패 안내]를 켠 뒤 복귀시키면 실패 안내 대신 로비 이동 안내만 보입니다.
// - 안내 중에는 결과 화면 버튼이 눌리지 않습니다.
//
// 실행: flutter run -t lib/preview/tablet_lobby_return_notice.dart
import 'package:flutter/material.dart';
import 'package:project00/platform/home/tablet/widgets/tablet_lobby_return_guard.dart';
import 'package:project00/preview/support/preview_chrome.dart';

void main() => runApp(buildTabletLobbyReturnNoticePreview());

Widget buildTabletLobbyReturnNoticePreview() => const MosigamePreviewApp(
  title: '태블릿 인원 부족 로비 이동 Preview',
  home: _LobbyPreview(),
);

/// 서버 방 상태를 흉내 냅니다. true면 서버가 방을 대기실로 되돌린 상태입니다.
class _PreviewRoom extends ValueNotifier<bool> {
  _PreviewRoom() : super(false);
}

class _LobbyPreview extends StatelessWidget {
  const _LobbyPreview();

  void _openGame(BuildContext context) {
    final room = _PreviewRoom();
    Navigator.of(context)
        .push(
          MaterialPageRoute<void>(
            builder: (_) => TabletLobbyReturnGuard(
              listenable: room,
              isReturnedToLobby: () => room.value,
              child: _ResultScreenStandIn(room: room),
            ),
          ),
        )
        .whenComplete(room.dispose);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          const PreviewControlBar(
            title: '로비(대기실)',
            child: Text(
              '게임 결과 화면을 열고 참가자 퇴장을 흉내 내 보세요.',
              style: TextStyle(color: Colors.white70),
            ),
          ),
          Expanded(
            child: Center(
              child: FilledButton(
                onPressed: () => _openGame(context),
                child: const Text('게임 결과 화면 열기'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 실제 게임 결과 화면 대신 쓰는 단순한 화면입니다. 이 Preview가 확인하는 것은
/// 게임 화면 위에 덮이는 공통 안내와 닫힘 동작이므로, 게임별 결과 화면은
/// 각 게임 Preview에서 확인합니다.
class _ResultScreenStandIn extends StatefulWidget {
  const _ResultScreenStandIn({required this.room});

  final _PreviewRoom room;

  @override
  State<_ResultScreenStandIn> createState() => _ResultScreenStandInState();
}

class _ResultScreenStandInState extends State<_ResultScreenStandIn> {
  bool _restartFailed = false;
  int _restartTaps = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1F2A44),
      body: Stack(
        children: [
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  '게임 결과 화면 (예시)',
                  style: TextStyle(color: Colors.white, fontSize: 32),
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: () => setState(() => _restartTaps += 1),
                  child: Text('다시 하기 (눌린 횟수 $_restartTaps)'),
                ),
              ],
            ),
          ),
          if (_restartFailed)
            const Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: ColoredBox(
                color: Color(0xFFB3261E),
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Text(
                    '다시 하기 실패 안내 (예시)',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white, fontSize: 18),
                  ),
                ),
              ),
            ),
          Positioned(
            top: 16,
            right: 16,
            width: 300,
            child: Material(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text('Preview 조작'),
                    SwitchListTile(
                      dense: true,
                      title: const Text('다시 하기 실패 안내'),
                      value: _restartFailed,
                      onChanged: (value) =>
                          setState(() => _restartFailed = value),
                    ),
                    FilledButton.tonal(
                      onPressed: () => widget.room.value = true,
                      child: const Text('참가자 퇴장 → 대기실 복귀'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
