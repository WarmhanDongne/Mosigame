import 'package:flutter/widgets.dart';
import 'package:game_kit/localization/game_locale.dart';
import 'package:game_kit/session/game_play_registration.dart';
import 'package:game_yut/src/hanok/phone.dart';
import 'package:game_yut/src/hanok/tablet.dart';
import 'package:game_yut/src/service.dart';

class YutGame extends GuardedGameRegistration {
  const YutGame();
  @override
  String get id => 'yut';
  @override
  String get title => GameLocale.select(
    ko: '윷놀이',
    en: 'Yut Nori',
    zhHans: '掷柶游戏',
    zhHant: '擲柶遊戲',
  );
  // 일반 윷놀이는 Firestore 카탈로그의 min/max 범위를 따릅니다 (2~4인).
  @override
  String get leaveFunctionName => 'game_yut_leave_game';

  /// 일반·전략이 같은 서버 함수를 써서 게임 ID를 함께 보냅니다.
  @override
  Future<void> startGame(String roomCode, {Map<String, Object?>? options}) =>
      YutService().command.startGame(roomCode, id);

  @override
  Widget phone(GamePlayPhoneEntry entry) => HanokPhoneScreen(
    roomCode: entry.roomCode,
    provider: entry.provider,
    gameId: id,
    onExitRoom: entry.onExitRoom,
  );

  @override
  Widget tablet(GamePlayTabletEntry entry) => HanokTabletScreen(
    roomCode: entry.roomCode,
    provider: entry.provider,
    gameId: id,
    seatLayoutMode: entry.layout.seatLayoutMode,
  );
}

class StrategyYutGame extends YutGame {
  const StrategyYutGame();
  @override
  String get id => 'strategy_yut';
  @override
  int? get fixedPlayerCount => 4;
  @override
  String get title => GameLocale.select(
    ko: '전략 윷놀이',
    en: 'Strategy Yut',
    zhHans: '策略掷柶',
    zhHant: '策略擲柶',
  );
}
