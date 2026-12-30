import 'dart:async';

import 'package:flutter/material.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:project00/platform/home/phone/widgets/phone_flow_transition.dart';
import 'package:project00/platform/home/phone/widgets/session_return_prompt.dart';
import 'package:project00/platform/home/room/services/room_common.dart';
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

  Future<void> _returnToGroup(BuildContext context) async {
    if (_busy) return;
    setState(() => _busy = true);
    await Future<void>.delayed(const Duration(seconds: 1));
    if (!context.mounted) return;
    setState(() => _busy = false);
    unawaited(
      Navigator.of(context).push<void>(
        PhoneFlowRoute<void>(builder: (_) => const _PreviewWaitingRoom()),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    theme: PlatformTheme.light(),
    home: Builder(
      builder: (context) => SessionReturnPrompt(
        session: RestorableSession.waitingRoom,
        isBusy: _busy,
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
