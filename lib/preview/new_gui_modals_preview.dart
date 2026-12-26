import 'dart:async';

import 'package:flutter/material.dart';
import 'package:game_kit/core/constants/room_character.dart';
import 'package:project00/platform/analytics/widgets/analytics_consent_ui.dart';
import 'package:project00/platform/announcements/models/platform_announcement.dart';
import 'package:project00/platform/announcements/widgets/platform_announcement_dialog.dart';
import 'package:project00/platform/home/newgui/common/lobby_modal.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_account_sheet.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_camera_permission_dialog.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_pay_request_dialog.dart';
import 'package:project00/platform/widgets/platform_confirm_dialog.dart';
import 'package:project00/preview/new_gui_tablet_lobby_preview.dart';
import 'support/palette_preview_app.dart';

/// 새 로비 팝업(디자인 캔버스 '모달 새 디자인')을 한 화면에서 열어 봅니다.
///
/// 휴대폰·태블릿 크기에 따라 카드 치수가 바뀌므로 두 기기에서 모두 확인합니다.
void main() => runApp(buildNewGuiModalsPreview());

Widget buildNewGuiModalsPreview() => PalettePreviewApp(
  title: '새 로비 팝업',
  builder: (context) => Center(
    child: Wrap(
      spacing: 12,
      runSpacing: 12,
      alignment: WrapAlignment.center,
      children: [
        TextButton(
          onPressed: () => unawaited(
            showPlatformConfirmDialog(
              context: context,
              badge: LobbyModalBadge.avatar(
                assetPath: roomCharacterById(null).assetPath,
              ),
              title: '그룹에서 나갈까요?',
              message: '나가면 태블릿의 참여자 목록에서 빠져요.',
              cancelLabel: '머무르기',
              confirmLabel: '나가기',
              pendingTitle: '그룹에서 나가는 중이에요',
              pendingMessage: '끝나면 홈으로 돌아가요',
              // 미리보기에서는 잠시 기다린 뒤 실패로 돌아와 팝업을 닫습니다.
              onConfirm: () async {
                await Future<void>.delayed(const Duration(seconds: 2));
                return false;
              },
            ),
          ),
          child: const Text('나가기 확인 → 나가는 중'),
        ),
        TextButton(
          onPressed: () => unawaited(showPhoneAccountSheet(context)),
          child: const Text('내 정보 시트'),
        ),
        TextButton(
          onPressed: () => unawaited(
            showPhonePayRequest(context, game: previewStoreGames.first),
          ),
          child: const Text('결제 요청(휴대폰)'),
        ),
        TextButton(
          onPressed: () => unawaited(showPhoneCameraPermissionDialog(context)),
          child: const Text('카메라 권한'),
        ),
        for (final (label, store) in const [('공지', false), ('공지 + 상점', true)])
          TextButton(
            onPressed: () => unawaited(
              showPlatformAnnouncementDialog(
                context: context,
                announcement: PlatformAnnouncement(
                  kind: PlatformAnnouncementKind.notice,
                  active: true,
                  showStoreButton: store,
                  localized: const {
                    'ko': PlatformAnnouncementCopy(
                      title: '공지 제목',
                      body: '관리자가 입력한 공지 내용이 이 자리에 들어가요.',
                    ),
                  },
                ),
                onOpenStore: () {},
              ),
            ),
            child: Text(label),
          ),
        TextButton(
          onPressed: () => unawaited(
            showLobbyModal<bool>(
              context: context,
              builder: (_) => const AnalyticsConsentDialog(),
            ),
          ),
          child: const Text('익명 사용 통계 동의'),
        ),
        TextButton(
          onPressed: () => unawaited(
            showPlatformAnnouncementDialog(
              context: context,
              announcement: const PlatformAnnouncement(
                kind: PlatformAnnouncementKind.maintenance,
                active: true,
                localized: {
                  'ko': PlatformAnnouncementCopy(
                    title: '서버 점검 안내',
                    body: '관리자가 입력한 점검 안내가 이 자리에 들어가요.',
                  ),
                },
                maintenancePeriod: '15:00 – 16:00',
              ),
            ),
          ),
          child: const Text('서버 점검 (닫으려면 앱 재실행)'),
        ),
      ],
    ),
  ),
);
