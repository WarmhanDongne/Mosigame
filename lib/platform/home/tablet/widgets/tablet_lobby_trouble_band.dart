import 'dart:async';

import 'package:flutter/material.dart';
import 'package:game_kit/localization/game_locale.dart';
import 'package:game_kit/mosi_ui/mosi_alert_style.dart';
import 'package:game_kit/mosi_ui/mosi_connection_alert.dart';
import 'package:project00/platform/home/tablet/tablet_lobby_keeper.dart';

/// 방이나 게임 목록을 준비하지 못했을 때 로비에 뜨는 알림입니다.
///
/// 저절로 다시 하고 있으며, 누르면 바로 다시 합니다.
class TabletLobbyTroubleBand extends StatelessWidget {
  const TabletLobbyTroubleBand({super.key, required this.keeper});

  final TabletLobbyKeeper keeper;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: keeper,
    builder: (context, _) {
      final trouble = keeper.trouble;
      if (trouble == TabletLobbyTrouble.none) return const SizedBox.shrink();
      final label = trouble == TabletLobbyTrouble.room ? _room : _games;
      return MosiConnectionAlert(
        key: const ValueKey('tablet-lobby-trouble'),
        phase: keeper.retrying
            ? MosiConnectionPhase.reconnecting
            : MosiConnectionPhase.lost,
        kind: keeper.retrying ? null : MosiAlertKind.failed,
        labels: MosiConnectionLabels(
          lost: label,
          reconnecting: _retrying,
          restored: label,
        ),
        foldAfter: MosiAlertStyle.actionHold,
        actions: [
          if (!keeper.retrying)
            MosiAlertAction(
              label: MosiConnectionCopy.retry,
              onPressed: () => unawaited(keeper.retryNow()),
            ),
        ],
      );
    },
  );

  static String get _room => GameLocale.select(
    ko: '방을 준비하지 못했어요',
    en: 'Could not set up the room',
    zhHans: '无法准备房间',
    zhHant: '無法準備房間',
  );
  static String get _games => GameLocale.select(
    ko: '게임 목록을 불러오지 못했어요',
    en: 'Could not load the games',
    zhHans: '无法加载游戏列表',
    zhHant: '無法載入遊戲清單',
  );
  static String get _retrying => GameLocale.select(
    ko: '다시 연결하고 있어요…',
    en: 'Reconnecting…',
    zhHans: '正在重新连接…',
    zhHant: '正在重新連線…',
  );
}
