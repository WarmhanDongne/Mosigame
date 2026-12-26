import 'package:flutter/material.dart';
import 'package:project00/platform/home/newgui/common/lobby_modal.dart';
import 'package:project00/platform/home/newgui/common/lobby_strings.dart';
import 'package:project00/platform/theme/lobby_modal_tokens.dart';

/// QR 스캔에 카메라 권한이 없을 때 설정으로 보낼지 묻습니다(새 로비 팝업).
///
/// 설정 열기를 고르면 true입니다.
Future<bool?> showPhoneCameraPermissionDialog(BuildContext context) {
  return showLobbyModal<bool>(
    context: context,
    builder: (dialogContext) => LobbyModalCard(
      key: const Key('phone-camera-permission'),
      semanticLabel: PhoneLobbyText.cameraAskTitle,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          LobbyModalHeading(
            badge: const LobbyModalBadge(
              tone: LobbyModalTone.primary,
              icon: Icons.photo_camera_outlined,
            ),
            title: PhoneLobbyText.cameraAskTitle,
            message: PhoneLobbyText.cameraAskSub,
          ),
          LobbyModalActions(
            secondaryKey: const Key('phone-camera-permission-close'),
            secondaryLabel: PhoneLobbyText.close,
            onSecondary: () => Navigator.pop(dialogContext, false),
            primaryKey: const Key('phone-camera-permission-settings'),
            primaryLabel: PhoneLobbyText.openSettings,
            onPrimary: () => Navigator.pop(dialogContext, true),
          ),
        ],
      ),
    ),
  );
}
