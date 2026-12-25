import 'package:flutter/material.dart';
import 'package:project00/platform/analytics/analytics_consent.dart';
import 'package:project00/platform/home/newgui/common/lobby_canvas.dart';
import 'package:project00/platform/home/newgui/common/lobby_modal.dart';
import 'package:project00/platform/home/newgui/common/lobby_privacy_section.dart';
import 'package:project00/platform/home/newgui/common/lobby_strings.dart';
import 'package:project00/platform/theme/lobby_modal_tokens.dart';

/// 태블릿 로비의 '개인정보 설정' 팝업을 엽니다.
///
/// 태블릿에는 프로필 화면이 없어 익명 통계 동의를 여기서 바꿉니다.
Future<void> showTabletLobbyPrivacy(
  BuildContext context, {
  AnalyticsConsentStore? store,
  MosigameAnalytics? tracker,
}) => showLobbyModal<void>(
  context: context,
  builder: (_) => TabletLobbyPrivacyDialog(store: store, tracker: tracker),
);

class TabletLobbyPrivacyDialog extends StatelessWidget {
  const TabletLobbyPrivacyDialog({super.key, this.store, this.tracker});

  final AnalyticsConsentStore? store;
  final MosigameAnalytics? tracker;

  @override
  Widget build(BuildContext context) => LobbyModalCard(
    semanticLabel: TabletLobbyText.privacyTitle,
    child: Builder(
      builder: (context) {
        final m = LobbyMetrics.of(context);
        final spec = lobbyModalSpecOf(context);
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            LobbyModalHeading(
              badge: const LobbyModalBadge(
                tone: LobbyModalTone.primary,
                icon: Icons.shield_outlined,
              ),
              title: TabletLobbyText.privacyTitle,
              message: TabletLobbyText.privacyNote,
            ),
            SizedBox(height: m.px(spec.panelGap)),
            DefaultTextStyle.merge(
              textAlign: TextAlign.start,
              child: LobbyPrivacySection(
                store: store,
                tracker: tracker,
                statsKey: const ValueKey('tablet-privacy-stats'),
                policyKey: const ValueKey('tablet-privacy-policy'),
              ),
            ),
            LobbyModalActions(
              primaryKey: const ValueKey('tablet-privacy-done'),
              primaryLabel: TabletLobbyText.done,
              onPrimary: () => Navigator.of(context).pop(),
            ),
          ],
        );
      },
    ),
  );
}
