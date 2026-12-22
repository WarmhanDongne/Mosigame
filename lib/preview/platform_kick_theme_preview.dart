import 'package:flutter/material.dart';
import 'package:project00/platform/home/phone/widgets/phone_game_kick_notice.dart';
import 'support/palette_preview_app.dart';

void main() => runApp(buildPlatformKickThemePreview());
Widget buildPlatformKickThemePreview() =>
    PalettePreviewApp(title: '퇴장 안내', builder: (_) => const _Kick());

class _Kick extends StatefulWidget {
  const _Kick();
  @override
  State<_Kick> createState() => _KickState();
}

class _KickState extends State<_Kick> {
  int revision = 0;
  @override
  Widget build(BuildContext context) => PhoneGameKickNotice(
    key: ValueKey(revision),
    onReturnToLobby: () => setState(() => revision++),
  );
}
