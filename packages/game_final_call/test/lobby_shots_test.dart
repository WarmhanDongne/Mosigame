// 로비 1인칭 규칙 연출(lobby cinematic)에 쓸 실제 화면 PNG를 뜹니다.
// 단언 없음. 실행: flutter test test/lobby_shots_test.dart
// 결과: build/lobby_shots/*.png
import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_final_call/phone/screens/game_screen.dart';
import 'package:game_final_call/phone/widgets/game_actions.dart';
import 'package:game_final_call/phone/widgets/top_bar.dart';
import 'package:game_final_call/shared/models/game_state.dart';
import 'package:game_final_call/shared/providers/game_controller.dart';
import 'package:game_final_call/shared/services/command_service.dart';
import 'package:game_final_call/shared/services/game_service.dart';
import 'package:game_final_call/shared/services/query_service.dart';
import 'package:game_final_call/tablet/providers/game_stage.dart';
import 'package:game_final_call/tablet/tablet_board.dart';
import 'package:game_final_call/tablet/animations/call_and_discard_animation.dart';
import 'package:game_final_call/tablet/screens/game_overlay.dart';
import 'package:game_kit/game_flow/game_flow_config.dart';
import 'package:game_kit/models/game_room_context.dart';
import 'package:game_kit/player_layouts/models/player_layout.dart';
import 'package:game_kit/recovery/services/game_interruption_command_service.dart';

import 'support/overflow_sweep.dart';

const _out = 'build/lobby_shots';
const _phone = SweepDevice(
  'iPhone 14',
  Size(390, 844),
  padding: EdgeInsets.only(top: 47, bottom: 34),
);
const _tablet = SweepDevice(
  'iPad Pro 11',
  Size(1194, 834),
  padding: EdgeInsets.only(top: 24, bottom: 20),
);

const _uids = ['me', 'p1', 'p2', 'p3'];
const _names = ['양동이', '팝콘', '헬멧', '우유팩'];
const _chars = ['bear', 'cat', 'elephant', 'penguin'];
// 태블릿 아래쪽(보는 사람 자리)이 나입니다. 마주 앉은 헬멧이 같은 팀.
const _seats = [2, 3, 0, 1];

Map<String, Object?> _card(String color, int value) => {
  'id': '${color}_$value',
  'color': color,
  'value': value,
};

Map<String, Object?> _players(List<int> lives) => {
  for (var i = 0; i < 4; i++)
    _uids[i]: {
      'uid': _uids[i],
      'nickname': _names[i],
      'characterId': _chars[i],
      'seatIndex': _seats[i],
      'team': ['red', 'blue'][_seats[i] % 2],
      'status': 'alive',
      'lives': lives[i],
    },
};

Map<String, Object?> _public({
  required String phase,
  String? turnUid = 'me',
  String? callerUid,
  String? pendingFrom,
  Map<String, Object?>? discard,
  List<String> finalPending = const [],
  Map<String, Object?>? roundResult,
  List<int> lives = const [3, 3, 3, 3],
  int deck = 27,
}) => {
  'gameInstanceId': 'g1',
  'phaseSeq': 2,
  'turnSeq': 3,
  'dataSeq': 3,
  'resumeEpoch': 1,
  'revision': 3,
  'status': 'playing',
  'phase': phase,
  'gameType': 'final_call',
  'round': 1,
  'turnUid': turnUid,
  'turnDeadlineAt': DateTime.now().millisecondsSinceEpoch + 24000,
  'deckRemainingCount': deck,
  'discardCard': discard ?? _card('green', 7),
  'callerUid': callerUid,
  'pendingDrawUid': pendingFrom == null ? null : 'me',
  'pendingDrawSource': pendingFrom,
  'finalTurnPendingUids': finalPending,
  'players': _players(lives),
  'roundResult': roundResult,
};

final _handBefore = [
  _card('red', 7),
  _card('red', 3),
  _card('blue', 7),
  _card('yellow', 2),
];
final _handAfter = [
  _card('red', 7),
  _card('green', 7),
  _card('blue', 7),
  _card('yellow', 2),
];

Map<String, Object?> _private(
  List<Map<String, Object?>> hand, {
  Map<String, Object?>? pending,
}) => {
  '_context': {
    'gameInstanceId': 'g1',
    'phaseSeq': 2,
    'turnSeq': 3,
    'dataSeq': 3,
  },
  'hand': {for (final card in hand) card['id']: card},
  'pendingDraw': ?pending,
};

// 나 21(7·7·7) / 팝콘 12(파랑) / 헬멧 17(노랑) / 우유팩 9(초록) → 우유팩 하트 1개
final _result = <String, Object?>{
  'scores': {'me': 21, 'p1': 12, 'p2': 17, 'p3': 9},
  'lifeLosses': {'p3': 1},
  'revealedHands': {
    'me': _handAfter,
    'p1': [
      _card('blue', 5),
      _card('blue', 4),
      _card('blue', 3),
      _card('red', 8),
    ],
    'p2': [
      _card('yellow', 9),
      _card('yellow', 8),
      _card('red', 1),
      _card('green', 2),
    ],
    'p3': [
      _card('green', 4),
      _card('green', 5),
      _card('yellow', 3),
      _card('blue', 1),
    ],
  },
};

typedef _Data = (Map<String, Object?>, Map<String, Object?>);

final _phoneCases = <String, (_Data, String?)>{
  'fc_phone_1_turn': ((_public(phase: 'playing'), _private(_handBefore)), null),
  'fc_phone_2_pick': (
    (
      _public(phase: 'playing', pendingFrom: 'discard'),
      _private(_handBefore, pending: _card('green', 7)),
    ),
    null,
  ),
  'fc_phone_3_swap': (
    (
      _public(phase: 'playing', pendingFrom: 'discard'),
      _private(_handBefore, pending: _card('green', 7)),
    ),
    'red_3',
  ),
  'fc_phone_4_wait': (
    (
      _public(phase: 'playing', turnUid: 'p1', discard: _card('red', 3)),
      _private(_handAfter),
    ),
    null,
  ),
  'fc_phone_5_call': (
    (
      _public(phase: 'playing', discard: _card('yellow', 6), deck: 24),
      _private(_handAfter),
    ),
    null,
  ),
  'fc_phone_6_called': (
    (
      _public(
        phase: 'finalTurns',
        turnUid: 'p1',
        callerUid: 'me',
        discard: _card('yellow', 6),
        finalPending: ['p1', 'p2', 'p3'],
        deck: 24,
      ),
      _private(_handAfter),
    ),
    null,
  ),
  'fc_phone_7_result': (
    (
      _public(
        phase: 'roundResult',
        turnUid: null,
        callerUid: 'me',
        discard: _card('yellow', 6),
        roundResult: _result,
        lives: [3, 3, 3, 2],
        deck: 21,
      ),
      _private(_handAfter),
    ),
    null,
  ),
};

final _tabletCases = <String, (_Data, FinalCallTabletStage)>{
  'fc_tablet_1_turn': (
    (_public(phase: 'playing'), _private(_handBefore)),
    FinalCallTabletStage.playing,
  ),
  'fc_tablet_2_others': (
    (
      _public(phase: 'playing', turnUid: 'p1', discard: _card('red', 3)),
      _private(_handAfter),
    ),
    FinalCallTabletStage.playing,
  ),
  'fc_tablet_3_called': (
    (
      _public(
        phase: 'finalTurns',
        turnUid: 'p1',
        callerUid: 'me',
        discard: _card('yellow', 6),
        finalPending: ['p1', 'p2', 'p3'],
        deck: 24,
      ),
      _private(_handAfter),
    ),
    FinalCallTabletStage.playing,
  ),
};

Future<(FinalCallController, ProviderContainer, _Query)> _controller(
  WidgetTester tester,
  _Data data,
) async {
  final query = _Query();
  final container = ProviderContainer();
  final provider = NotifierProvider<FinalCallController, FinalCallGameState>(
    () => FinalCallController(
      roomCode: 'R1',
      uid: 'me',
      service: FinalCallService(
        command: _Commands(),
        query: query,
        interruption: _Reports(),
      ),
    ),
  );
  container.listen(provider, (_, _) {});
  final game = container.read(provider.notifier);
  query.pub.add(_Event(data.$1));
  query.priv.add(_Event(data.$2));
  await tester.pump();
  return (game, container, query);
}

final _shotKey = GlobalKey();

Future<void> _shot(WidgetTester tester, String name, {double ratio = 2}) async {
  final boundary =
      _shotKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: ratio);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    final dir = Directory(_out)..createSync(recursive: true);
    File('${dir.path}/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());
  });
  // ignore: avoid_print
  print('saved $_out/$name.png');
}

Widget _phoneScreen(FinalCallController game, _Data data, String? selected) {
  final caller = data.$1['callerUid'] as String?;
  return Stack(
    children: [
      Positioned.fill(
        child: FinalCallPhoneGameScreen(
          controller: game,
          handRevealed: true,
          selectedCardId: selected,
          selectedFinalCardIds: const {},
          visibleCallerUid: caller,
          onRevealStarted: () {},
          onRevealCompleted: () {},
          onSelectedCardChanged: (_) {},
          onFinalCardSelected: (_) {},
          onCompleteTurn: (_) async {},
          replacingCardId: null,
          replacementInProgress: false,
          onExitRoom: () {},
          regions: const PhoneGameRegions(
            showTopBar: true,
            showHand: true,
            showTimer: true,
            showActions: true,
          ),
        ),
      ),
      Positioned(
        top: 0,
        left: 0,
        right: 0,
        child: SafeArea(
          bottom: false,
          child: FinalCallPhoneTopBar(
            controller: game,
            onExitRoom: () {},
            onRulesPressed: (_) {},
            visibleCallerUid: caller,
          ),
        ),
      ),
    ],
  );
}

/// 테스트 환경에는 머티리얼 아이콘 글꼴이 없어 네모로 그려지므로 SDK에서 직접 읽습니다.
Future<void> _loadIconFont(WidgetTester tester) => tester.runAsync(() async {
  final root = Platform.environment['FLUTTER_ROOT'];
  if (root == null) return;
  final file = File(
    '$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
  );
  if (!file.existsSync()) return;
  final loader = FontLoader('MaterialIcons')
    ..addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())));
  await loader.load();
});

void main() {
  testWidgets('파이널콜 로비 연출 · 휴대폰(가로)', (tester) async {
    await loadSweepFonts(tester);
    await _loadIconFont(tester);
    addTearDown(tester.view.reset);
    applySweepDevice(tester, _phone.landscape);
    // 첫 장면에서 프로필 그림이 아직 안 읽혀 빈 원으로 찍히지 않게 한 번 미리 그립니다.
    final warm = [_phoneCases.entries.first, ..._phoneCases.entries];
    for (final (index, MapEntry(key: name, value: (data, selected)))
        in warm.indexed) {
      final (game, container, query) = await _controller(tester, data);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: sweepTheme(),
            home: RepaintBoundary(
              key: _shotKey,
              // 실제 앱은 공용 셸의 Scaffold 안에 그려지므로 Material을 깔아 줍니다.
              // (없으면 글자 밑에 디버그용 노란 밑줄이 생깁니다.)
              child: Material(
                type: MaterialType.transparency,
                child: _phoneScreen(game, data, selected),
              ),
            ),
          ),
        ),
      );
      for (var i = 0; i < 12; i++) {
        await tester.pump(const Duration(milliseconds: 250));
      }
      if (index == 0) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 800)),
        );
        await tester.pump(const Duration(milliseconds: 100));
      }
      if (index > 0) await _shot(tester, name);
      if (index > 0 && name == 'fc_phone_5_call') {
        // CALL 버튼을 꾹 누르는 중간 장면(650ms 안에 손을 뗍니다).
        final button = find.byType(FinalCallHoldToCallButton);
        if (button.evaluate().isNotEmpty) {
          final gesture = await tester.startGesture(
            tester.getCenter(button.first),
          );
          for (final ms in [150, 300, 450, 580]) {
            await tester.pump(const Duration(milliseconds: 150));
            await _shot(tester, '${name}_hold_$ms');
          }
          await gesture.cancel();
          await tester.pump(const Duration(milliseconds: 400));
        }
      }
      await tester.pumpWidget(const SizedBox.shrink());
      container.dispose();
      await query.close();
    }
  });

  testWidgets('파이널콜 로비 연출 · 태블릿', (tester) async {
    await loadSweepFonts(tester);
    await _loadIconFont(tester);
    addTearDown(tester.view.reset);
    applySweepDevice(tester, _tablet);
    Future<void> pumpTablet(
      _Data data,
      FinalCallTabletStage stage,
      Future<void> Function() shoot,
    ) async {
      final (game, container, query) = await _controller(tester, data);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: sweepTheme(),
            home: RepaintBoundary(
              key: _shotKey,
              // 실제 태블릿 보드(board_state.dart)와 같은 층 순서입니다.
              child: Scaffold(
                body: Stack(
                  fit: StackFit.expand,
                  children: [
                    const FinalCallTableBackdrop(),
                    FinalCallTabletGameLayer(
                      controller: game,
                      stage: stage,
                      flowConfig: buildFinalCallTabletFlowConfig(
                        closingMessage: '',
                      ),
                      onRoundRevealCompleted: () {},
                      onDealingCompleted: () {},
                      seatLayoutMode: SeatLayoutMode.sides,
                    ),
                    if (stage == FinalCallTabletStage.playing)
                      FinalCallTabletCallAnimation(
                        controller: game,
                        playerCount: game.players.length,
                        seatLayoutMode: SeatLayoutMode.sides,
                      ),
                    FinalCallTabletGameOverlay(
                      provider: _Room(),
                      visible: true,
                      onRestartGame: () {},
                      onEndGame: () {},
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await shoot();
      await tester.pumpWidget(const SizedBox.shrink());
      container.dispose();
      await query.close();
    }

    for (final MapEntry(key: name, value: (data, stage))
        in _tabletCases.entries) {
      await pumpTablet(data, stage, () async {
        if (name == 'fc_tablet_3_called') {
          // CALL! 선언 연출(2.2초)을 50ms 간격(20fps)으로 뜹니다.
          for (var t = 0; t <= 2600; t += 50) {
            await _shot(
              tester,
              'fc_tablet_call_${t.toString().padLeft(5, '0')}',
              ratio: 1,
            );
            await tester.pump(const Duration(milliseconds: 50));
          }
        }
        for (var i = 0; i < 24; i++) {
          await tester.pump(const Duration(milliseconds: 250));
        }
        await _shot(tester, name, ratio: 1);
      });
    }

    // 라운드 결과: 처음부터 500ms 간격으로 하트가 깨질 때까지 뜹니다.
    await pumpTablet(
      (
        _public(
          phase: 'roundResult',
          turnUid: null,
          callerUid: 'me',
          discard: _card('yellow', 6),
          roundResult: _result,
          lives: [3, 3, 3, 2],
          deck: 21,
        ),
        _private(_handAfter),
      ),
      FinalCallTabletStage.roundResult,
      () async {
        // 2배속 재생에서도 20fps가 되도록 100ms 간격으로 뜹니다.
        for (var t = 0; t <= 22000; t += 100) {
          await _shot(
            tester,
            'fc_tablet_reveal_${t.toString().padLeft(5, '0')}',
            ratio: 1,
          );
          await tester.pump(const Duration(milliseconds: 100));
        }
      },
    );
  });
}

class _Snapshot extends Fake implements DataSnapshot {
  _Snapshot(this.value);
  @override
  final Object? value;
  @override
  bool get exists => value != null;
}

class _Event extends Fake implements DatabaseEvent {
  _Event(Object? value) : snapshot = _Snapshot(value);
  @override
  final DataSnapshot snapshot;
}

class _Query extends Fake implements FinalCallQueryService {
  final pub = StreamController<DatabaseEvent>.broadcast();
  final priv = StreamController<DatabaseEvent>.broadcast();
  @override
  Stream<DatabaseEvent> watchPublicGame(String roomCode) => pub.stream;
  @override
  Stream<DatabaseEvent> watchPrivatePlayer({
    required String roomCode,
    required String uid,
  }) => priv.stream;
  @override
  Future<DataSnapshot> readPublicGame(String roomCode) async => _Snapshot(null);
  Future<void> close() async {
    await pub.close();
    await priv.close();
  }
}

class _Commands extends Fake implements FinalCallCommandService {
  @override
  Future<void> warmUpGameplayCommands() async {}
}

class _Reports extends Fake implements GameInterruptionCommandService {
  @override
  Future<Map<String, dynamic>> report({
    required String roomCode,
    required Map<String, dynamic> context,
    required int reportSeq,
    required bool ready,
  }) async => {'status': 'accepted'};
}

class _Room extends Fake implements GameRoomContext {}
