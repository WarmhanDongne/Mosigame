import 'package:flutter/material.dart';
import 'package:game_kit/template_game.dart';
import 'package:project00/platform/home/phone/widgets/phone_join_scanner.dart';
import 'package:project00/platform/home/room/providers/room_provider.dart';
import 'package:project00/platform/theme/platform_theme.dart';

void main() => runApp(const PhoneDirectRoomJoinPreview());

/// 실제 QR·코드 입력 위젯에서 프로필 확인 없이 대기실로 이어지는 흐름입니다.
class PhoneDirectRoomJoinPreview extends StatefulWidget {
  const PhoneDirectRoomJoinPreview({super.key});

  @override
  State<PhoneDirectRoomJoinPreview> createState() =>
      _PhoneDirectRoomJoinPreviewState();
}

class _PhoneDirectRoomJoinPreviewState
    extends State<PhoneDirectRoomJoinPreview> {
  late final _PreviewRoomProvider provider = _PreviewRoomProvider();

  @override
  void dispose() {
    provider.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: PlatformTheme.light(),
    home: Scaffold(
      body: PhoneJoinScanner(
        gameCatalog: const EmptyGameCatalog(),
        busy: false,
        onJoinFinished: () {},
        roomProvider: provider,
      ),
    ),
  );
}

class _PreviewRoomProvider extends RoomProvider {
  _PreviewRoomProvider() : super(gameCatalog: const EmptyGameCatalog());

  @override
  Future<bool> validateRoomJoin(String rawRoomCode) async => true;

  @override
  Future<bool> joinRoom(
    String rawRoomCode,
    String nickname, {
    required String characterId,
    String analyticsSource = 'unknown',
  }) async {
    roomCode = rawRoomCode.trim().toUpperCase();
    notifyListeners();
    return true;
  }

  @override
  Stream<bool> watchServerConnection() => Stream<bool>.value(true);

  @override
  Stream<String?> watchGameStatus(String code) => const Stream<String?>.empty();
}
