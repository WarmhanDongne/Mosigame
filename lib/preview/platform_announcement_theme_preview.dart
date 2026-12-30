import 'package:flutter/material.dart';
import 'package:project00/platform/announcements/models/platform_announcement.dart';
import 'package:project00/platform/announcements/widgets/platform_announcement_dialog.dart';
import 'support/palette_preview_app.dart';

void main() => runApp(buildPlatformAnnouncementThemePreview());
Widget buildPlatformAnnouncementThemePreview() => PalettePreviewApp(
  title: '공지·점검',
  builder: (context) => Center(
    child: Wrap(
      children: [
        for (final maintenance in [false, true])
          TextButton(
            onPressed: () => showPlatformAnnouncementDialog(
              context: context,
              announcement: PlatformAnnouncement(
                kind: maintenance
                    ? PlatformAnnouncementKind.maintenance
                    : PlatformAnnouncementKind.notice,
                active: true,
                localized: const {
                  'ko': PlatformAnnouncementCopy(
                    title: '안내',
                    body: '플랫폼 공용 색상과 버튼 스타일을 확인합니다.',
                  ),
                },
                maintenancePeriod: maintenance ? '15:00 – 16:00' : '',
              ),
              onOpenStore: () {},
            ),
            child: Text(maintenance ? '점검 열기 (종료하려면 앱 재실행)' : '공지 열기'),
          ),
      ],
    ),
  ),
);
