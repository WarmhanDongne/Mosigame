import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/models/game_room_context.dart';
import 'package:game_kit/recovery/widgets/game_reconnect_screen.dart';
import 'package:game_kit/sound/providers/sound_provider.dart';
import 'package:game_kit/tablet/widgets/game_settings_dialog.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/overflow_sweep.dart';

const _games = {
  'liars_poker': '라이어스 포커',
  'final_call': '파이널콜',
  'eleven': '일레븐',
  'strategy_yut': '전략 윷놀이',
};

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 250));
  }
}

void main() {
  testWidgets('공용 휴대폰 게임 화면(연결)은 모든 휴대폰 크기·방향에서 넘치지 않는다', (tester) async {
    await loadSweepFonts(tester);
    addTearDown(tester.view.reset);
    final sweep = OverflowSweep()..start();
    addTearDown(sweep.stop);
    for (final device in [...sweepPhones, ...sweepPhonesLandscape]) {
      applySweepDevice(tester, device);
      sweep.where = '휴대폰 $device 다시 접속';
      await tester.pumpWidget(
        MaterialApp(
          theme: sweepTheme(),
          home: GameReconnectScreen(
            homeButtonDelay: Duration.zero,
            onHome: () {},
          ),
        ),
      );
      await _settle(tester);
      sweep.scanText(tester);
      sweep.scanOverlap(tester);
      await tester.pumpWidget(const SizedBox.shrink());
    }
    sweep.stop();
    expect(sweep.problems.toList()..sort(), isEmpty);
  });

  testWidgets('공용 태블릿 게임 화면(설정·연결)은 모든 태블릿 크기에서 넘치지 않는다', (tester) async {
    await loadSweepFonts(tester);
    addTearDown(tester.view.reset);
    final sweep = OverflowSweep()..start();
    addTearDown(sweep.stop);
    final sound = SoundProvider(preferences: _Preferences());
    for (final device in sweepTablets) {
      applySweepDevice(tester, device);
      for (final MapEntry(key: id, value: game) in _games.entries) {
        sweep.where = '태블릿 $device 설정 $game';
        await tester.pumpWidget(
          ChangeNotifierProvider<SoundProvider>.value(
            value: sound,
            child: MaterialApp(
              theme: sweepTheme(),
              home: Scaffold(
                body: Center(
                  child: TabletGameSettingsDialog(
                    provider: _Room(id, game),
                    onRestartGame: () {},
                    onEndGame: () {},
                  ),
                ),
              ),
            ),
          ),
        );
        await _settle(tester);
        sweep.scanText(tester);
        sweep.scanOverlap(tester);
      }
      sweep.where = '태블릿 $device 다시 접속';
      await tester.pumpWidget(
        MaterialApp(
          theme: sweepTheme(),
          home: GameReconnectScreen(
            homeButtonDelay: Duration.zero,
            onHome: () {},
          ),
        ),
      );
      await _settle(tester);
      sweep.scanText(tester);
      sweep.scanOverlap(tester);
      await tester.pumpWidget(const SizedBox.shrink());
    }
    sweep.stop();
    expect(sweep.problems.toList()..sort(), isEmpty);
  });
}

class _Game implements GameRoomMetadata {
  const _Game(this.id, this.name);
  @override
  final String id;
  @override
  final String name;
  @override
  String get imageUrl => '';
  @override
  String get ruleVideoUrl => '';
}

class _Room extends GameRoomContext {
  _Room(this.id, this.game);
  final String id;
  final String game;
  @override
  String? get roomCode => 'ABCDE';
  @override
  GameRoomMetadata? get selectedGame => _Game(id, game);
  @override
  List<GameRoomPlayer> get players => const [];
  @override
  bool get isLeaving => false;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Preferences implements SharedPreferencesAsync {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
