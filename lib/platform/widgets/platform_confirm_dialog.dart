import 'dart:async';

import 'package:flutter/material.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:project00/platform/theme/platform_ui_dimensions.dart';
import 'package:project00/platform/theme/platform_theme.dart';
import 'package:project00/platform/widgets/platform_components.dart';

//=======================확인 팝업==============================
// 그룹 나가기처럼 되돌리기 어려운 동작 전에 한 번 묻는 공용 팝업입니다.
// 통일안 팝업 규칙(누른 자리에서 원형, 420/260ms)을 [showMosiDialog]로 따르고,
// 색은 앱 색 테마(PlatformButton·MosiColors)를 그대로 씁니다.

/// 확인 팝업을 [origin](누른 버튼의 화면 영역)에서 엽니다.
///
/// [confirmLabel]을 누르면 true, [cancelLabel]이나 바깥을 누르면 false입니다.
///
/// [onConfirm]을 주면 확인을 누른 뒤 팝업을 닫지 않고, 같은 카드가 그 자리에서
/// 진행 카드([pendingTitle]·[pendingMessage], 튀는 점 셋)로 바뀌어 요청을
/// 기다립니다. 요청이 false를 돌려주면 팝업을 닫고 false를 돌려줍니다. true면
/// 호출한 쪽이 화면을 옮기는 동안 팝업이 함께 닫히므로 그대로 둡니다.
/// 팝업을 닫았다가 다른 카드를 새로 띄우면 두 카드가 겹쳐 튀어 보이기 때문에,
/// 확인 뒤 기다림이 이어지는 동작은 이 방식을 씁니다.
Future<bool> showPlatformConfirmDialog({
  required BuildContext context,
  required String title,
  required String cancelLabel,
  required String confirmLabel,
  String? message,
  Widget? leading,
  PlatformButtonStyle confirmStyle = PlatformButtonStyle.primary,
  Rect? origin,
  Future<bool> Function()? onConfirm,
  String? pendingTitle,
  String? pendingMessage,
}) async {
  final result = await showMosiDialog<bool>(
    context: context,
    origin: origin,
    builder: (dialogContext) => _ConfirmDialogBody(
      title: title,
      message: message,
      leading: leading,
      cancelLabel: cancelLabel,
      confirmLabel: confirmLabel,
      confirmStyle: confirmStyle,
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
    required this.confirmStyle,
    required this.pendingTitle,
    this.message,
    this.leading,
    this.onConfirm,
    this.pendingMessage,
  });

  final String title;
  final String? message;
  final Widget? leading;
  final String cancelLabel;
  final String confirmLabel;
  final PlatformButtonStyle confirmStyle;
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
      child: _PlatformCardFrame(
        semanticLabel: _pending ? widget.pendingTitle : widget.title,
        // 내용이 바뀌어도 여백은 그대로 두어 카드 테두리가 튀지 않습니다.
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
                  )
                : _ConfirmContent(
                    key: const ValueKey('platform-confirm-ask'),
                    title: widget.title,
                    message: widget.message,
                    leading: widget.leading,
                    cancelLabel: widget.cancelLabel,
                    confirmLabel: widget.confirmLabel,
                    confirmStyle: widget.confirmStyle,
                    onCancel: () => Navigator.of(context).pop(false),
                    onConfirm: () => unawaited(_confirm()),
                  ),
          ),
        ),
      ),
    );
  }
}

const _confirmPadding = EdgeInsets.fromLTRB(22, 26, 22, 22);
const _statusPadding = EdgeInsets.symmetric(horizontal: 22, vertical: 34);

/// 확인 팝업의 카드입니다. 위에 [leading](캐릭터 얼굴 등), 제목·설명, 아래에
/// 같은 크기의 취소·확인 버튼을 둡니다.
class PlatformConfirmCard extends StatelessWidget {
  const PlatformConfirmCard({
    super.key,
    required this.title,
    required this.cancelLabel,
    required this.confirmLabel,
    required this.onCancel,
    required this.onConfirm,
    this.message,
    this.leading,
    this.confirmStyle = PlatformButtonStyle.primary,
  });

  final String title;
  final String? message;
  final Widget? leading;
  final String cancelLabel;
  final String confirmLabel;
  final PlatformButtonStyle confirmStyle;
  final VoidCallback onCancel;
  final VoidCallback onConfirm;

  @override
  Widget build(BuildContext context) => _PlatformCardFrame(
    semanticLabel: title,
    child: _ConfirmContent(
      title: title,
      message: message,
      leading: leading,
      cancelLabel: cancelLabel,
      confirmLabel: confirmLabel,
      confirmStyle: confirmStyle,
      onCancel: onCancel,
      onConfirm: onConfirm,
    ),
  );
}

class _ConfirmContent extends StatelessWidget {
  const _ConfirmContent({
    super.key,
    required this.title,
    required this.cancelLabel,
    required this.confirmLabel,
    required this.confirmStyle,
    required this.onCancel,
    required this.onConfirm,
    this.message,
    this.leading,
  });

  final String title;
  final String? message;
  final Widget? leading;
  final String cancelLabel;
  final String confirmLabel;
  final PlatformButtonStyle confirmStyle;
  final VoidCallback onCancel;
  final VoidCallback onConfirm;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.maybeLocaleOf(context);
    final typography = MosiTypography.of(context);
    final message = this.message;
    final leading = this.leading;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (leading != null) ...[
          Center(child: leading),
          const SizedBox(height: 14),
        ],
        Text(
          title,
          textAlign: TextAlign.center,
          style: typography.screenTitle.copyWith(
            locale: locale,
            color: context.platformColors.text,
          ),
        ),
        if (message != null) ...[
          const SizedBox(height: 8),
          MosiBalancedText(
            message,
            textAlign: TextAlign.center,
            style: typography.body.copyWith(
              locale: locale,
              color: context.platformColors.textMuted,
              height: 1.5,
            ),
          ),
        ],
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              child: PlatformButton(
                key: const Key('platform-confirm-cancel'),
                label: cancelLabel,
                style: PlatformButtonStyle.secondary,
                height: PlatformUiDimensions.modalActionHeight,
                onPressed: onCancel,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: PlatformButton(
                key: const Key('platform-confirm-ok'),
                label: confirmLabel,
                style: confirmStyle,
                height: PlatformUiDimensions.modalActionHeight,
                onPressed: onConfirm,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

//=======================진행 상태 카드==============================
/// 요청이 끝나기를 기다리는 동안 보이는 카드입니다. 통일안 로딩(튀는 점
/// 셋)과 제목·설명을 가운데에 둡니다. 확인 팝업과 같은 틀을 써서, 팝업에서
/// 확인을 누른 뒤 같은 자리에서 이어지는 것처럼 보입니다.
class PlatformStatusCard extends StatelessWidget {
  const PlatformStatusCard({super.key, required this.title, this.message});

  final String title;
  final String? message;

  @override
  Widget build(BuildContext context) => _PlatformCardFrame(
    semanticLabel: title,
    padding: _statusPadding,
    child: _StatusContent(title: title, message: message),
  );
}

class _StatusContent extends StatelessWidget {
  const _StatusContent({super.key, required this.title, this.message});

  final String title;
  final String? message;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.maybeLocaleOf(context);
    final typography = MosiTypography.of(context);
    final navy = context.mosiColor(MosiColors.navy);
    final message = this.message;
    return Semantics(
      liveRegion: true,
      label: title,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          MosiLoadingDots(color: navy, size: 11),
          const SizedBox(height: 16),
          Text(
            title,
            textAlign: TextAlign.center,
            style: typography.sectionTitle.copyWith(
              locale: locale,
              color: navy,
            ),
          ),
          if (message != null) ...[
            const SizedBox(height: 6),
            Text(
              message,
              textAlign: TextAlign.center,
              style: typography.bodySmall.copyWith(
                locale: locale,
                color: context.platformColors.textMuted,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// 확인 팝업·진행 카드가 함께 쓰는 흰 카드 틀입니다(검은 테두리, 각진 그림자).
class _PlatformCardFrame extends StatelessWidget {
  const _PlatformCardFrame({
    required this.child,
    required this.semanticLabel,
    this.padding = _confirmPadding,
  });

  final Widget child;
  final String semanticLabel;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: MosiDialogFrame(
        width: width - 48 > 360 ? 360 : width - 48,
        padding: padding,
        radius: 20,
        shadowOffset: 6,
        semanticLabel: semanticLabel,
        child: child,
      ),
    );
  }
}
