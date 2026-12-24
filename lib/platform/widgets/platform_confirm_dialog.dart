import 'dart:async';

import 'package:flutter/material.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:project00/platform/home/newgui/common/lobby_modal.dart';

//=======================확인 팝업==============================
// 그룹 나가기처럼 되돌리기 어려운 동작 전에 한 번 묻는 공용 팝업입니다.
// 모양과 뜨고 닫히는 움직임 모두 새 로비 팝업(디자인 캔버스 '모달 새 디자인')을
// 따릅니다.

/// 확인 팝업을 엽니다. 카드가 아래에서 살짝 떠오르며 나타납니다.
///
/// [confirmLabel]을 누르면 true, [cancelLabel]이나 바깥을 누르면 false입니다.
///
/// [onConfirm]을 주면 확인을 누른 뒤 팝업을 닫지 않고, 같은 카드가 그 자리에서
/// 진행 카드([pendingTitle]·[pendingMessage], 튀는 점 셋)로 바뀌어 요청을
/// 기다립니다. 요청이 false를 돌려주면 팝업을 닫고 false를 돌려줍니다. true면
/// 호출한 쪽이 화면을 옮기는 동안 팝업이 함께 닫히므로 그대로 둡니다.
/// 팝업을 닫았다가 다른 카드를 새로 띄우면 두 카드가 겹쳐 튀어 보이기 때문에,
/// 확인 뒤 기다림이 이어지는 동작은 이 방식을 씁니다.
///
/// [badge]는 카드 맨 위 동그란 표시(캐릭터 얼굴 등, [LobbyModalBadge])입니다.
Future<bool> showPlatformConfirmDialog({
  required BuildContext context,
  required String title,
  required String cancelLabel,
  required String confirmLabel,
  String? message,
  Widget? badge,
  Future<bool> Function()? onConfirm,
  String? pendingTitle,
  String? pendingMessage,
  bool confirmDanger = false,
}) async {
  final result = await showLobbyModal<bool>(
    context: context,
    builder: (dialogContext) => _ConfirmDialogBody(
      title: title,
      message: message,
      badge: badge,
      cancelLabel: cancelLabel,
      confirmLabel: confirmLabel,
      confirmDanger: confirmDanger,
      onConfirm: onConfirm,
      pendingTitle: pendingTitle ?? title,
      pendingMessage: pendingMessage,
    ),
  );
  return result ?? false;
}

class _ConfirmDialogBody extends StatefulWidget {
  const _ConfirmDialogBody({
    required this.title,
    required this.cancelLabel,
    required this.confirmLabel,
    required this.pendingTitle,
    this.message,
    this.badge,
    this.onConfirm,
    this.pendingMessage,
    this.confirmDanger = false,
  });

  final bool confirmDanger;

  final String title;
  final String? message;
  final Widget? badge;
  final String cancelLabel;
  final String confirmLabel;
  final Future<bool> Function()? onConfirm;
  final String pendingTitle;
  final String? pendingMessage;

  @override
  State<_ConfirmDialogBody> createState() => _ConfirmDialogBodyState();
}

class _ConfirmDialogBodyState extends State<_ConfirmDialogBody> {
  bool _pending = false;

  Future<void> _confirm() async {
    final action = widget.onConfirm;
    if (action == null) {
      Navigator.of(context).pop(true);
      return;
    }
    if (_pending) return;
    setState(() => _pending = true);
    var done = false;
    try {
      done = await action();
    } catch (_) {
      done = false;
    }
    // 성공하면 호출한 쪽의 화면 이동과 함께 팝업도 닫힙니다.
    if (!mounted || done) return;
    Navigator.of(context).pop(false);
  }

  @override
  Widget build(BuildContext context) {
    final fade = MosiMotion.of(context, MosiMotion.fade);
    return PopScope(
      // 기다리는 동안에는 바깥 누름·뒤로 가기로 닫히지 않습니다.
      canPop: !_pending,
      child: LobbyModalCard(
        semanticLabel: _pending ? widget.pendingTitle : widget.title,
        status: _pending,
        // 같은 카드 안에서 내용만 바뀌고, 높이는 부드럽게 맞춰집니다.
        child: AnimatedSize(
          duration: fade,
          curve: MosiMotion.curve,
          alignment: Alignment.topCenter,
          child: AnimatedSwitcher(
            duration: fade,
            switchInCurve: MosiMotion.curve,
            switchOutCurve: MosiMotion.curve,
            layoutBuilder: (current, previous) => Stack(
              alignment: Alignment.topCenter,
              children: [...previous, ?current],
            ),
            child: _pending
                ? _StatusContent(
                    key: const ValueKey('platform-confirm-pending'),
                    title: widget.pendingTitle,
                    message: widget.pendingMessage,
                    badge: widget.badge,
                  )
                : Column(
                    key: const ValueKey('platform-confirm-ask'),
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      LobbyModalHeading(
                        title: widget.title,
                        message: widget.message,
                        badge: widget.badge,
                      ),
                      LobbyModalActions(
                        secondaryKey: const Key('platform-confirm-cancel'),
                        secondaryLabel: widget.cancelLabel,
                        onSecondary: () => Navigator.of(context).pop(false),
                        primaryKey: const Key('platform-confirm-ok'),
                        primaryLabel: widget.confirmLabel,
                        primaryDanger: widget.confirmDanger,
                        onPrimary: () => unawaited(_confirm()),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

//=======================진행 상태 카드==============================
/// 요청이 끝나기를 기다리는 동안 보이는 카드입니다. 제목·설명 아래에 튀는
/// 점 셋을 둡니다. 확인 팝업과 같은 카드라, 확인을 누른 뒤 같은 자리에서
/// 이어지는 것처럼 보입니다.
class PlatformStatusCard extends StatelessWidget {
  const PlatformStatusCard({
    super.key,
    required this.title,
    this.message,
    this.badge,
  });

  final String title;
  final String? message;
  final Widget? badge;

  @override
  Widget build(BuildContext context) => LobbyModalCard(
    semanticLabel: title,
    status: true,
    child: _StatusContent(title: title, message: message, badge: badge),
  );
}

class _StatusContent extends StatelessWidget {
  const _StatusContent({
    super.key,
    required this.title,
    this.message,
    this.badge,
  });

  final String title;
  final String? message;
  final Widget? badge;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      label: title,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          LobbyModalHeading(title: title, message: message, badge: badge),
          const LobbyModalDots(),
        ],
      ),
    );
  }
}
