import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:game_kit/localization/game_locale.dart';
import 'package:game_kit/mosi_ui/mosi_text.dart';
import 'package:project00/platform/announcements/models/platform_announcement.dart';
import 'package:project00/platform/home/newgui/common/lobby_canvas.dart';
import 'package:project00/platform/home/newgui/common/lobby_modal.dart';
import 'package:project00/platform/theme/lobby_modal_tokens.dart';
import 'package:project00/platform/theme/lobby_prototype_style.dart';
import 'package:project00/platform/theme/seasonal_theme_art.dart';
import 'package:project00/platform/theme/special_day_theme_widgets.dart';

//=======================공지·점검 팝업==============================
// 디자인 캔버스 '모달 새 디자인'의 공지(시즌·기본)와 서버 점검 카드입니다.
// 점검은 버튼이 없고 바깥 누름·뒤로 가기로 닫히지 않습니다. 상점 버튼은
// 태블릿에서, 상점 버튼을 켠 공지에만 보입니다.

Future<void> showPlatformAnnouncementDialog({
  required BuildContext context,
  required PlatformAnnouncement announcement,
  VoidCallback? onOpenStore,
}) {
  final maintenance = announcement.kind == PlatformAnnouncementKind.maintenance;
  return showLobbyModal<void>(
    context: context,
    barrierDismissible: !maintenance,
    builder: (dialogContext) => PopScope(
      canPop: !maintenance,
      child: _PlatformAnnouncementDialog(
        announcement: announcement,
        onOpenStore: onOpenStore,
        onDismiss: () => Navigator.of(dialogContext).pop(),
      ),
    ),
  );
}

class _PlatformAnnouncementDialog extends StatelessWidget {
  const _PlatformAnnouncementDialog({
    required this.announcement,
    required this.onDismiss,
    this.onOpenStore,
  });

  final PlatformAnnouncement announcement;
  final VoidCallback onDismiss;
  final VoidCallback? onOpenStore;

  @override
  Widget build(BuildContext context) {
    final maintenance =
        announcement.kind == PlatformAnnouncementKind.maintenance;
    final copy = announcement.copyFor(Localizations.localeOf(context));
    final title = copy.title.isEmpty
        ? (maintenance ? _Text.maintenanceTitle : _Text.noticeTitle)
        : copy.title;
    final period = announcement.maintenancePeriod;
    final seasonalTheme = SpecialDayThemeScope.of(context);
    final seasonalIcon = SeasonalThemeArt.noticeIconAssets[seasonalTheme.id];
    final seasonal =
        !maintenance && seasonalTheme.enabled && seasonalIcon != null;
    final showStore =
        LobbyModalScope.isTablet(context) &&
        onOpenStore != null &&
        announcement.showStoreButton;
    return LobbyModalCard(
      key: const Key('platform-announcement-frame'),
      semanticLabel: title,
      status: maintenance,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          LobbyModalHeading(
            title: title,
            message: copy.body,
            badge: maintenance
                ? const LobbyModalBadge(
                    key: Key('platform-announcement-badge-maintenance'),
                    tone: LobbyModalTone.maintenance,
                    icon: Icons.build_outlined,
                  )
                : seasonal
                ? LobbyModalBadge(
                    key: const Key('platform-announcement-badge-season'),
                    tone: LobbyModalTone.season,
                    child: _SeasonIcon(asset: seasonalIcon),
                  )
                : LobbyModalBadge(
                    key: Key('platform-announcement-badge-notice'),
                    tone: LobbyModalTone.primary,
                    icon: Icons.campaign_outlined,
                  ),
          ),
          if (maintenance && period != null && period.isNotEmpty)
            _MaintenancePeriod(period: period),
          if (!maintenance)
            LobbyModalActions(
              secondaryKey: showStore
                  ? const Key('platform-announcement-close')
                  : null,
              secondaryLabel: showStore ? _Text.close : null,
              onSecondary: showStore ? onDismiss : null,
              primaryKey: showStore
                  ? const Key('platform-announcement-store')
                  : const Key('platform-announcement-close'),
              primaryLabel: showStore ? _Text.store : _Text.close,
              primaryIcon: showStore ? Icons.storefront_outlined : null,
              onPrimary: showStore
                  ? () {
                      onDismiss();
                      onOpenStore?.call();
                    }
                  : onDismiss,
            ),
        ],
      ),
    );
  }
}

/// 시즌 공지 아이콘(크리스마스·핼러윈·새해)입니다.
class _SeasonIcon extends StatelessWidget {
  const _SeasonIcon({required this.asset});

  final String asset;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    final side = m.px(lobbyModalSpecOf(context).badgeIcon);
    return Center(
      child: SvgPicture.asset(asset, width: side, height: side),
    );
  }
}

/// 점검 시간 줄입니다. 왼쪽에 시계와 '점검 시간', 오른쪽에 시간을 둡니다.
class _MaintenancePeriod extends StatelessWidget {
  const _MaintenancePeriod({required this.period});

  final String period;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    final spec = lobbyModalSpecOf(context);
    final locale = Localizations.maybeLocaleOf(context);
    return LobbyModalPanel(
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: m.px(spec.messageGap)),
        child: Row(
          children: [
            Icon(
              Icons.schedule_rounded,
              size: m.px(spec.messageSize),
              color: LobbyProtoStyle.textBody,
            ),
            SizedBox(width: m.px(spec.messageGap)),
            MosiText(
              _Text.period,
              style: LobbyProtoStyle.text(
                m.px(spec.messageSize),
                weight: FontWeight.w700,
                color: LobbyProtoStyle.textBody,
                locale: locale,
              ),
            ),
            SizedBox(width: m.px(spec.buttonGap)),
            Expanded(
              child: MosiText(
                period,
                key: const Key('platform-announcement-period'),
                textAlign: TextAlign.end,
                maxLines: 2,
                style: LobbyProtoStyle.text(
                  m.px(spec.messageSize),
                  weight: FontWeight.w900,
                  locale: locale,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

abstract final class _Text {
  static String get maintenanceTitle => GameLocale.select(
    ko: '서버 점검 안내',
    en: 'Maintenance notice',
    zhHans: '服务器维护通知',
    zhHant: '伺服器維護通知',
  );

  static String get noticeTitle => GameLocale.select(
    ko: '새 소식',
    en: 'What’s new',
    zhHans: '最新消息',
    zhHant: '最新消息',
  );

  static String get period => GameLocale.select(
    ko: '점검 시간',
    en: 'Maintenance window',
    zhHans: '维护时间',
    zhHant: '維護時間',
  );

  static String get close =>
      GameLocale.select(ko: '닫기', en: 'Close', zhHans: '关闭', zhHant: '關閉');

  static String get store => GameLocale.select(
    ko: '상점으로',
    en: 'Go to store',
    zhHans: '前往商店',
    zhHant: '前往商店',
  );
}
