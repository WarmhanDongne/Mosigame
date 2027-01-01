import 'dart:async';

import 'package:flutter/material.dart';
import 'package:game_kit/phone/widgets/exit_modal.dart';

/// 휴대폰 게임의 나가기 창을 확인합니다. 창을 가로로 넓히면 가로 화면 모양입니다.
///
/// ```bash
/// flutter run -t lib/preview/phone_exit_modal_preview.dart
/// ```
void main() => runApp(const _PhoneExitModalPreview());

class _PhoneExitModalPreview extends StatelessWidget {
  const _PhoneExitModalPreview();

  @override
  Widget build(BuildContext context) => MaterialApp(
    theme: ThemeData(fontFamily: 'IBMPlexSansKR'),
    // Navigator 아래의 context로 창을 엽니다.
    home: Builder(
      builder: (context) => Scaffold(
        backgroundColor: Theme.of(context).colorScheme.primaryContainer,
        body: Center(
          child: FilledButton(
            onPressed: () => unawaited(
              SharedPhoneExitModal.show(
                context,
                characterId: 'frog',
                roomCode: 'K7M2Q',
              ),
            ),
            child: const Text('휴대폰 나가기 화면 열기'),
          ),
        ),
      ),
    ),
  );
}
