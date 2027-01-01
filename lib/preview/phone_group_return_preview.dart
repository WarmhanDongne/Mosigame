import 'dart:async';

import 'package:flutter/material.dart';
import 'package:game_kit/core/constants/room_character.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:project00/platform/home/phone/widgets/phone_flow_transition.dart';
import 'package:project00/platform/home/phone/widgets/session_return_prompt.dart';
import 'package:project00/platform/theme/platform_theme.dart';

void main() => runApp(const _PhoneGroupReturnPreview());

/// 복귀 안내와 화면 이동은 실제 위젯을 쓰고 서버 응답·대기실만 모의합니다.
class _PhoneGroupReturnPreview extends StatefulWidget {
  const _PhoneGroupReturnPreview();

  @override
  State<_PhoneGroupReturnPreview> createState() =>
      _PhoneGroupReturnPreviewState();
}

class _PhoneGroupReturnPreviewState extends State<_PhoneGroupReturnPreview> {
  bool _busy = false;

  /// 돌아올 때마다 다음 캐릭터로 바꿔 자리 모양을 두루 봅니다.
  int _index = 0;
  static final List<String> _characters = <String>[
    for (final character in <RoomCharacter>[
      ...roomCharacters,
      ...challengeCharacters,
      ...storeCharacters,
    ])
      character.id,
  ];

  String get _character => _characters[_index % _characters.length];

  Future<void> _returnToGroup(BuildContext context) async {
    if (_busy) return;
    setState(() => _busy = true);
    await Future<void>.delayed(const Duration(seconds: 1));
    if (!context.mounted) return;
    setState(() => _busy = false);
    unawaited(
      Navigator.of(context)
          .push<void>(
            PhoneFlowRoute<void>(builder: (_) => const _PreviewWaitingRoom()),
          )
          .then((_) {
            if (mounted) setState(() => _index++);
          }),
    );
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    theme: PlatformTheme.light(),
    home: Builder(
      builder: (context) => SessionReturnPrompt(
        isBusy: _busy,
        roomCode: 'K7M2Q',
        characterId: _character,
        onReturn: () => unawaited(_returnToGroup(context)),
        onDecline: () {},
      ),
    ),
  );
}

class _PreviewWaitingRoom extends StatelessWidget {
  const _PreviewWaitingRoom();

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: context.mosiColor(MosiColors.violet),
    body: Center(
      child: MosiButton(
        label: '복귀 안내 다시 보기',
        onPressed: () => Navigator.of(context).pop(),
      ),
    ),
  );
}
