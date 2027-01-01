import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:game_kit/mosi_ui/mosi_transitions.dart';
import 'package:game_kit/core/layout/device_layout.dart';
import 'package:game_kit/widgets/game_reconnect_screen.dart';
import 'package:game_kit/template_game.dart';
import 'package:game_kit/localization/game_locale.dart';
import 'package:game_kit/mosi_ui/mosi_text.dart';
import 'package:project00/platform/home/phone/screens/phone_home.dart';
import 'package:project00/platform/home/tablet/screens/tablet_home.dart';
import 'package:project00/platform/notifications/push_notification_host.dart';

class Home extends StatelessWidget {
  const Home({
    super.key,
    this.gameCatalog = const EmptyGameCatalog(),
    this.pushUid,
    this.onInitialViewReady,
  });

  final GameCatalog gameCatalog;
  final String? pushUid;
  final VoidCallback? onInitialViewReady;

  @override
  Widget build(BuildContext context) {
    final homeView = LayoutBuilder(
      builder: (context, constraints) {
        final isTablet = DeviceLayout.isTablet(constraints);
        final home = isTablet
            ? TabletHome(
                gameCatalog: gameCatalog,
                onInitialViewReady: onInitialViewReady,
              )
            : PhoneHome(gameCatalog: gameCatalog);
        // 개발용 진입 지점입니다. 디버그 빌드에서만 살아 있고, 릴리스 빌드에는
        // 코드 자체가 들어가지 않습니다(tree shaking).
        if (!kDebugMode) return home;
        return Stack(
          children: [
            home,
            // 확정(2026-08): **아이콘을 그리지 않습니다.** 벌레 모양이 홈 디자인
            // 위에 늘 떠 있어 화면을 어지럽혔습니다. 대신 왼쪽 아래 모서리를
            // **길게 누르면** 개발 도구 목록이 열립니다.
            Positioned(
              left: 0,
              bottom: 0,
              child: SafeArea(
                child: GestureDetector(
                  onLongPress: () => _openDevMenu(context),
                  // 아무것도 그리지 않지만 누름은 받습니다.
                  behavior: HitTestBehavior.translucent,
                  child: const SizedBox(width: 56, height: 56),
                ),
              ),
            ),
          ],
        );
      },
    );
    final uid = pushUid;
    return uid == null
        ? homeView
        : PushNotificationHost(uid: uid, child: homeView);
  }

  /// 개발용 화면 목록입니다(디버그 빌드 전용).
  ///
  /// 아직 배선하지 않은 화면을 눈으로 확인하는 자리이기도 합니다.
  void _openDevMenu(BuildContext context) {
    showMosiRippleDialog<void>(
      context: context,
      builder: (sheetContext) => Center(
        child: Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.wifi_tethering),
                title: MosiText(
                  GameLocale.select(
                    ko: '게임 재접속 화면',
                    en: 'Game reconnect screen',
                    zhHans: '游戏重连画面',
                    zhHant: '遊戲重連畫面',
                  ),
                ),
                subtitle: MosiText(
                  GameLocale.select(
                    ko: '디자인 확인용 — 아직 배선하지 않았습니다',
                    en: 'Design preview — not connected yet',
                    zhHans: '设计预览 — 尚未连接',
                    zhHant: '設計預覽 — 尚未連接',
                  ),
                ),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  Navigator.of(context).push(
                    MosiPageRoute<void>(
                      builder: (_) => const GameReconnectScreen(),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
