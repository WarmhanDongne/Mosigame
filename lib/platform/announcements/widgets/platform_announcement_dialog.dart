import 'package:project00/platform/theme/platform_ui_effects.dart';
import 'package:project00/platform/theme/platform_ui_dimensions.dart';
import 'package:project00/platform/theme/seasonal_theme_art.dart';
import 'package:project00/platform/theme/special_day_theme_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:game_kit/core/layout/device_layout.dart';
import 'package:game_kit/localization/game_locale.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:project00/platform/announcements/models/platform_announcement.dart';

Future<void> showPlatformAnnouncementDialog({
  required BuildContext context,
  required PlatformAnnouncement announcement,
  VoidCallback? onOpenStore,
}) {
  final maintenance = announcement.kind == PlatformAnnouncementKind.maintenance;
  return showDialog<void>(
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
        ? (maintenance
              ? GameLocale.select(
                  ko: '서버 점검 안내',
                  en: 'Maintenance notice',
                  zhHans: '服务器维护通知',
                  zhHant: '伺服器維護通知',
                )
              : GameLocale.select(
                  ko: '새 소식',
                  en: 'What’s new',
                  zhHans: '最新消息',
                  zhHant: '最新消息',
                ))
        : copy.title;
    final body = copy.body;
    final period = announcement.maintenancePeriod;
    final white = MosiColors.resolve(context, MosiColors.white);
    final navy = MosiColors.resolve(context, MosiColors.navy);
    final ink = MosiColors.resolve(context, MosiColors.ink);
    final muted = MosiColors.resolve(context, MosiColors.muted);
    final sun = MosiColors.resolve(context, MosiColors.sun);
    final coral = MosiColors.resolve(context, MosiColors.coral);
    final seasonalTheme = SpecialDayThemeScope.of(context);
    final seasonalIcon = SeasonalThemeArt.noticeIconAssets[seasonalTheme.id];
    final seasonal =
        !maintenance && seasonalTheme.enabled && seasonalIcon != null;
    return Dialog(
      shape: PlatformUiEffects.unframedDialogShape,
      elevation: PlatformUiEffects.unframedDialogElevation,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
      backgroundColor: Colors.transparent,
      clipBehavior: Clip.none,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: seasonal && MediaQuery.sizeOf(context).width < 600
              ? SeasonalThemeArt.noticePhoneMaxWidth
              : 460,
        ),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              key: const Key('platform-announcement-frame'),
              decoration: BoxDecoration(
                color: white,
                borderRadius: BorderRadius.circular(25),
                boxShadow: [
                  BoxShadow(color: navy, offset: PlatformUiEffects.shadow8x8),
                ],
              ),
              child: CustomPaint(
                key: const Key('platform-announcement-open-top-border-v2'),
                foregroundPainter: _OpenTopBorderPainter(color: ink),
                child: Padding(
                  padding: seasonal
                      ? SeasonalThemeArt.noticeCardPadding
                      : const EdgeInsets.fromLTRB(28, 58, 28, 25),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: maintenance
                              ? sun
                              : seasonal
                              ? MosiColors.resolve(context, MosiColors.violet)
                              : coral,
                          border: Border.all(color: ink, width: 1.5),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          maintenance
                              ? 'MAINTENANCE'
                              : seasonal
                              ? SeasonalThemeArt.noticeLabels[seasonalTheme.id]!
                              : 'NOTICE',
                          style: MosiFonts.sans(
                            size: PlatformUiDimensions.text11,
                            weight: FontWeight.w900,
                            letterSpacing: 1.1,
                          ),
                        ),
                      ),
                      const SizedBox(height: 11),
                      MosiBalancedText(
                        title,
                        textAlign: TextAlign.center,
                        maxLines: 3,
                        style: MosiFonts.sans(
                          size: seasonal
                              ? SeasonalThemeArt.noticeTitleSize
                              : PlatformUiDimensions.text23,
                          weight: FontWeight.w900,
                        ),
                      ),
                      if (body.isNotEmpty) ...[
                        const SizedBox(height: 9),
                        MosiBalancedText(
                          body,
                          textAlign: TextAlign.center,
                          maxLines: 8,
                          style: MosiFonts.sans(
                            size: seasonal
                                ? SeasonalThemeArt.noticeBodySize
                                : PlatformUiDimensions.text15,
                            color: muted,
                            height: 1.55,
                          ),
                        ),
                      ],
                      if (maintenance &&
                          period != null &&
                          period.isNotEmpty) ...[
                        const SizedBox(height: 18),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(15),
                          decoration: BoxDecoration(
                            color: navy,
                            border: Border.all(color: ink, width: 2),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Column(
                            children: [
                              Text(
                                GameLocale.select(
                                  ko: '점검 시간',
                                  en: 'Maintenance window',
                                  zhHans: '维护时间',
                                  zhHant: '維護時間',
                                ),
                                style: MosiFonts.sans(
                                  size: PlatformUiDimensions.text12,
                                  color: white.withValues(alpha: .76),
                                ),
                              ),
                              const SizedBox(height: 4),
                              MosiBalancedText(
                                period,
                                textAlign: TextAlign.center,
                                maxLines: 3,
                                style: MosiFonts.sans(
                                  size: PlatformUiDimensions.text18,
                                  weight: FontWeight.w900,
                                  color: sun,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      if (!maintenance) ...[
                        const SizedBox(height: 21),
                        _buildNoticeActions(
                          seasonal: seasonal,
                          tablet:
                              MediaQuery.sizeOf(context).shortestSide >=
                              DeviceLayout.tabletBreakpoint,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              top: seasonal ? SeasonalThemeArt.noticeIconTop : -44,
              left: 0,
              right: 0,
              child: Center(
                child: Container(
                  width: seasonal ? SeasonalThemeArt.noticeIconDiameter : 88,
                  height: seasonal ? SeasonalThemeArt.noticeIconDiameter : 88,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: maintenance ? coral : sun,
                    border: Border.all(color: ink, width: 3),
                    boxShadow: [
                      BoxShadow(
                        color: navy,
                        offset: PlatformUiEffects.shadow4x4,
                      ),
                    ],
                  ),
                  child: seasonal
                      ? Center(
                          child: SvgPicture.asset(
                            seasonalIcon,
                            width: SeasonalThemeArt.noticeIconSize,
                            height: SeasonalThemeArt.noticeIconSize,
                          ),
                        )
                      : Icon(
                          maintenance
                              ? Icons.construction_rounded
                              : Icons.notifications_rounded,
                          color: ink,
                          size: 38,
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNoticeActions({required bool seasonal, required bool tablet}) {
    final close = GameLocale.select(
      ko: '닫기',
      en: 'Close',
      zhHans: '关闭',
      zhHant: '關閉',
    );
    if (!tablet || onOpenStore == null || !announcement.showStoreButton) {
      return MosiButton(
        label: close,
        height: seasonal
            ? SeasonalThemeArt.noticeButtonHeight
            : PlatformUiDimensions.buttonHeight51,
        expand: true,
        onPressed: onDismiss,
      );
    }
    return Row(
      children: [
        Expanded(
          child: MosiButton(
            label: close,
            variant: MosiButtonVariant.outline,
            height: seasonal
                ? SeasonalThemeArt.noticeButtonHeight
                : PlatformUiDimensions.buttonHeight51,
            onPressed: onDismiss,
          ),
        ),
        SizedBox(width: seasonal ? SeasonalThemeArt.noticeActionGap : 12),
        Expanded(
          child: MosiButton(
            label: GameLocale.select(
              ko: '상점으로',
              en: 'Go to store',
              zhHans: '前往商店',
              zhHant: '前往商店',
            ),
            height: seasonal
                ? SeasonalThemeArt.noticeButtonHeight
                : PlatformUiDimensions.buttonHeight51,
            onPressed: () {
              onDismiss();
              onOpenStore?.call();
            },
          ),
        ),
      ],
    );
  }
}

/// 아이콘 뒤로 선이 비치지 않도록 상단 중앙선 자체를 그리지 않는 카드 테두리입니다.
class _OpenTopBorderPainter extends CustomPainter {
  const _OpenTopBorderPainter({required this.color});

  final Color color;

  static const _strokeWidth = 3.0;
  static const _radius = 25.0;

  @override
  void paint(Canvas canvas, Size size) {
    final inset = _strokeWidth / 2;
    final left = inset;
    final top = inset;
    final right = size.width - inset;
    final bottom = size.height - inset;
    final radius = (_radius - inset).clamp(0.0, size.shortestSide / 2);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = _strokeWidth;
    final path = Path()
      ..moveTo(left + radius, top)
      ..quadraticBezierTo(left, top, left, top + radius)
      ..lineTo(left, bottom - radius)
      ..quadraticBezierTo(left, bottom, left + radius, bottom)
      ..lineTo(right - radius, bottom)
      ..quadraticBezierTo(right, bottom, right, bottom - radius)
      ..lineTo(right, top + radius)
      ..quadraticBezierTo(right, top, right - radius, top);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _OpenTopBorderPainter oldDelegate) =>
      oldDelegate.color != color;
}
