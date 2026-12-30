import 'package:flutter/material.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:project00/platform/home/gamelist/service/game_list_service.dart';
import 'package:project00/platform/home/phone/widgets/session_return_prompt.dart';
import 'package:project00/platform/home/room/providers/room_provider.dart';
import 'package:project00/platform/home/room/services/room_common.dart';
import 'package:project00/platform/home/room/services/room_service.dart';
import 'package:project00/platform/home/tablet/widgets/tablet_room_panel.dart';
import 'package:project00/preview/support/palette_preview_app.dart';
import 'package:project00/preview/support/preview_chrome.dart';

void main() => runApp(buildTabletPreviousRoomReplacementPreview());

Widget buildTabletPreviousRoomReplacementPreview() => PalettePreviewApp(
  title: '기존 방 교체 Preview',
  builder: (_) => const _TabletPreviousRoomReplacementPreview(),
);

class _TabletPreviousRoomReplacementPreview extends StatefulWidget {
  const _TabletPreviousRoomReplacementPreview();

  @override
  State<_TabletPreviousRoomReplacementPreview> createState() =>
      _TabletPreviousRoomReplacementPreviewState();
}

class _TabletPreviousRoomReplacementPreviewState
    extends State<_TabletPreviousRoomReplacementPreview> {
  late final _PreviewRoomProvider _room = _PreviewRoomProvider();
  bool _showReturnPrompt = true;
  bool _busy = false;

  @override
  void dispose() {
    _room.dispose();
    super.dispose();
  }

  Future<void> _replaceRoom() async {
    if (_busy) return;
    setState(() => _busy = true);
    await _room.closeControllerRoom();
    await _room.createRoom();
    if (!mounted) return;
    setState(() {
      _busy = false;
      _showReturnPrompt = false;
    });
  }

  void _reset() {
    _room.showPreviousRoom();
    setState(() {
      _busy = false;
      _showReturnPrompt = true;
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Column(
      children: [
        PreviewControlBar(
          title: 'tablet_home.dart · 기존 방 종료 → 새 방 생성',
          child: FilledButton.tonal(
            onPressed: _busy ? null : _reset,
            child: const Text('처음 상태로'),
          ),
        ),
        Expanded(
          child: _showReturnPrompt
              ? SessionReturnPrompt(
                  session: RestorableSession.waitingRoom,
                  isBusy: _busy,
                  declineLabel: '기존 방 종료',
                  returnLabel: '그룹으로 돌아가기',
                  onReturn: () {},
                  onDecline: _replaceRoom,
                )
              : ColoredBox(
                  color: context.mosiColor(MosiColors.violet),
                  child: Center(
                    child: SizedBox(
                      width: 380,
                      child: TabletRoomPanel(provider: _room),
                    ),
                  ),
                ),
        ),
      ],
    ),
  );
}

class _PreviewRoomProvider extends RoomProvider {
  _PreviewRoomProvider()
    : super(
        service: _PreviewRoomService(),
        gameService: _PreviewGameService(),
        // ignore: invalid_use_of_visible_for_testing_member
        currentUidReader: () => 'preview-controller',
      ) {
    showPreviousRoom();
  }

  void showPreviousRoom() {
    roomCode = 'OLD12';
    players = [];
    notifyListeners();
  }

  @override
  Future<void> closeControllerRoom() async {
    await Future<void>.delayed(const Duration(milliseconds: 650));
    roomCode = null;
    players = [];
    notifyListeners();
  }

  @override
  Future<void> createRoom() async {
    await Future<void>.delayed(const Duration(milliseconds: 650));
    roomCode = 'NEW12';
    notifyListeners();
  }
}

class _PreviewRoomService implements RoomService {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _PreviewGameService implements GameService {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
