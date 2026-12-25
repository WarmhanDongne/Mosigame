// 시스템 맵 '파이널콜' 화면 단계 캡처입니다(이슈 #343).
// 실제 FinalCallTabletGame·FinalCallPhoneGame 보드를 6명 fixture 상태로 띄워 찍습니다.
// 서버·Firebase에는 연결하지 않습니다(가짜 query·command 서비스).
// 실행: tool/system_map_shots/run.sh final
import 'dart:async';

// ignore: depend_on_referenced_packages
import 'package:firebase_auth_platform_interface/firebase_auth_platform_interface.dart';
// ignore: depend_on_referenced_packages
import 'package:firebase_core_platform_interface/test.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_final_call/phone/phone_board.dart';
import 'package:game_final_call/shared/services/command_service.dart';
import 'package:game_final_call/shared/services/game_service.dart';
import 'package:game_final_call/shared/services/query_service.dart';
import 'package:game_final_call/tablet/tablet_board.dart';
import 'package:game_kit/firebase/firebase_backend.dart';
import 'package:game_kit/models/game_room_context.dart';
import 'package:game_kit/recovery/services/game_interruption_command_service.dart';
import 'package:project00/platform/theme/platform_theme.dart';

import '../support/firebase_test_bootstrap.dart';
import 'shot_support.dart';

const _me = 'me';
const _uids = [_me, 'p1', 'p2', 'p3', 'p4', 'p5'];
const _names = ['양동이', '팝콘', '헬멧', '우유팩', '연필', '구름'];
const _chars = ['bear', 'cat', 'elephant', 'penguin', 'rabbit', 'fox'];
const _teams = ['red', 'blue', 'green'];

Map<String, Object?> _card(String color, int value) => {
  'id': '${color}_$value',
  'color': color,
  'value': value,
};

Map<String, Object?> _players({
  List<int> lives = const [3, 3, 3, 3, 3, 3],
  Set<String> eliminated = const {},
}) => {
  for (var i = 0; i < _uids.length; i++)
    _uids[i]: {
      'uid': _uids[i],
      'nickname': _names[i],
      'characterId': _chars[i],
      'seatIndex': i,
      'team': _teams[i % 3],
      'status': eliminated.contains(_uids[i]) ? 'eliminated' : 'alive',
      'lives': lives[i],
    },
};

Map<String, Object?> _public({
  String status = 'playing',
  required String phase,
  String? turnUid = _me,
  String? callerUid,
  String? pendingFrom,
  Map<String, Object?>? discard,
  List<String> finalPending = const [],
  Map<String, Object?>? roundResult,
  List<int> lives = const [3, 3, 3, 3, 3, 3],
  Set<String> eliminated = const {},
  int deck = 30,
  int round = 1,
  Map<String, Object?> extra = const {},
}) => {
  'gameInstanceId': 'g1',
  'phaseSeq': 2,
  'turnSeq': 3,
  'dataSeq': 3,
  'resumeEpoch': 1,
  'revision': 3,
  'status': status,
  'phase': phase,
  'gameType': 'final_call',
  'round': round,
  'turnUid': turnUid,
  'turnDeadlineAt': DateTime.now().millisecondsSinceEpoch + 24000,
  'deckRemainingCount': deck,
  'discardCard': discard ?? _card('green', 7),
  'callerUid': callerUid,
  'pendingDrawUid': pendingFrom == null ? null : _me,
  'pendingDrawSource': pendingFrom,
  'finalTurnPendingUids': finalPending,
  'players': _players(lives: lives, eliminated: eliminated),
  'roundResult': roundResult,
  ...extra,
};

final _hand = [
  _card('red', 7),
  _card('red', 3),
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

final _roundResult = <String, Object?>{
  'scores': {'me': 21, 'p1': 12, 'p2': 17, 'p3': 9, 'p4': 15, 'p5': 18},
  'lifeLosses': {'p3': 1},
  'revealedHands': {
    'me': [_card('red', 7), _card('green', 7), _card('blue', 7)],
    'p1': [_card('blue', 5), _card('blue', 4), _card('blue', 3)],
    'p2': [_card('yellow', 9), _card('yellow', 8), _card('red', 1)],
    'p3': [_card('green', 4), _card('green', 5), _card('yellow', 3)],
    'p4': [_card('red', 6), _card('red', 5), _card('red', 4)],
    'p5': [_card('blue', 9), _card('blue', 8), _card('green', 1)],
  },
};

typedef _Data = (Map<String, Object?>, Map<String, Object?>);

/// 시스템 맵 gameGuideShots.final 순서(시작 → 분배 완료 → 플레이 → CALL → 결과 공개 → 다음/종료)입니다.
final _stages = <String, _Data>{
  'dealing': (_public(phase: 'dealing', turnUid: null), _private(const [])),
  'turn': (_public(phase: 'playing'), _private(_hand)),
  'draw': (
    _public(phase: 'playing', pendingFrom: 'discard'),
    _private(_hand, pending: _card('green', 7)),
  ),
  'call': (
    _public(
      phase: 'callerSubmit',
      callerUid: _me,
      discard: _card('yellow', 6),
      deck: 24,
    ),
    _private([..._hand.take(3), _card('green', 7)]),
  ),
  'result': (
    _public(
      phase: 'roundResult',
      turnUid: null,
      callerUid: _me,
      discard: _card('yellow', 6),
      roundResult: _roundResult,
      deck: 21,
    ),
    _private([_card('red', 7), _card('green', 7), _card('blue', 7)]),
  ),
  'winner': (
    _public(
      status: 'finished',
      phase: 'finished',
      turnUid: null,
      lives: [3, 0, 2, 0, 1, 0],
      eliminated: {'p1', 'p3', 'p5'},
      round: 4,
      extra: {
        'winnerUid': _me,
        'winnerUids': [_me, 'p3'],
        'winningTeam': 'red',
        'finishReason': 'winner',
        'resultRevealCompletedAt': DateTime.now().millisecondsSinceEpoch,
      },
    ),
    // 손패가 비면 휴대폰은 새 라운드 분배 대기로 판정하므로 마지막 손패를 둡니다.
    _private([_card('red', 7), _card('green', 7), _card('blue', 7)]),
  ),
};

/// 캡처 시점 기준입니다(`SYSTEM_MAP_SCAN=1`로 0.2초 간격 프레임을 뽑아 골랐습니다).
/// - 분배처럼 움직임이 곧 내용인 단계는 연출 도중 프레임을 찍습니다.
/// - 나머지는 화면 전환이 끝난 뒤 또렷한 프레임을 찍고, 찍은 뒤 0.4초 동안
///   화면이 거의 바뀌지 않는지(전환 도중이 아닌지) 확인합니다.
const _tabletAt = {
  // 덱에서 6명 자리로 카드가 날아가는 도중(1.8초). 2.6초 뒤에는 카드가 사라집니다.
  'dealing': Duration(milliseconds: 1800),
  // 모든 손패와 점수가 공개된 뒤, 하트 연출 전 프레임입니다.
  'result': Duration(milliseconds: 24000),
};
const _tabletDefault = Duration(milliseconds: 4000);

/// 휴대폰은 손패·패널이 들어오는 연출이 3.8초쯤 끝나므로 5초에 찍습니다.
const _phoneDefault = Duration(milliseconds: 5000);
const _phoneStill = Duration(milliseconds: 400);

/// 휴대폰 분배 컷: 실제 앱은 dealing 동안 배경만 그리므로(showScreen: false),
/// 분배가 끝나 손패가 한 장씩 들어오는 순간(2.4초)을 turn 상태로 찍습니다.
const _phoneDealing = Duration(milliseconds: 2400);

/// 태블릿에서도 전환 도중이 아니어야 하는 단계입니다.
const _tabletStill = {'turn', 'draw', 'call', 'winner'};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  TestFirebaseCoreHostApi.setUp(FirebaseTestCore());
  setUpAll(initializeFirebaseAppsForTest);
  setUp(() {
    FirebaseAuthPlatform.instanceFor(
      app: FirebaseBackend.app,
      pluginConstants: {
        'APP_CURRENT_USER': [
          InternalUserInfo(
            uid: _me,
            isAnonymous: false,
            isEmailVerified: true,
          ).encode(),
          <Map<Object?, Object?>>[],
        ],
      },
    );
  });

  for (final MapEntry(key: stage, value: data) in _stages.entries) {
    testWidgets('파이널콜 시스템 맵 · 태블릿 · $stage', (tester) async {
      final room = 'FT-$stage';
      await loadSystemMapFonts(tester);
      applySystemMapDevice(tester, systemMapTablet);
      final service = _service(data);
      await tester.pumpWidget(
        _app(
          FinalCallTabletGame(
            roomCode: room,
            gameService: service,
            provider: _Room(room),
          ),
        ),
      );
      await _advance(
        tester,
        _tabletAt[stage] ?? _tabletDefault,
        'final_tablet_$stage',
      );
      await captureSystemMapShot(
        tester,
        'final_tablet_$stage',
        stillWithin: _tabletStill.contains(stage) ? _phoneStill : null,
        maxMotion: stage == 'winner' ? systemMapWinnerMaxMotion : 0.03,
      );
      await _unmount(tester);
    });

    testWidgets('파이널콜 시스템 맵 · 휴대폰 · $stage', (tester) async {
      final room = 'FP-$stage';
      await loadSystemMapFonts(tester);
      applySystemMapDevice(tester, systemMapPhoneLandscape);
      final dealing = stage == 'dealing';
      final service = _service(dealing ? _stages['turn']! : data);
      await tester.pumpWidget(
        _app(
          FinalCallPhoneGame(
            roomCode: room,
            provider: _Room(room),
            gameService: service,
            onExitRoom: () async => true,
          ),
        ),
      );
      final name = 'final_phone_$stage';
      await _advance(tester, dealing ? _phoneDealing : _phoneDefault, name);
      await captureSystemMapShot(
        tester,
        name,
        stillWithin: dealing ? null : _phoneStill,
      );
      await _unmount(tester);
    });
  }
}

Widget _app(Widget board) => ProviderScope(
  child: MaterialApp(
    debugShowCheckedModeBanner: false,
    // 실제 앱(lib/app.dart)과 같은 테마·기본 글꼴입니다.
    theme: PlatformTheme.light(locale: const Locale('ko')),
    home: RepaintBoundary(key: systemMapShotKey, child: board),
  ),
);

Future<void> _advance(WidgetTester tester, Duration total, String name) async {
  await settleSystemMapImages(tester);
  // 시점 탐색 모드는 캡처 시점보다 넉넉히 흘리며 프레임을 남깁니다.
  final end = systemMapScanEnabled && total < _scanWindow ? _scanWindow : total;
  for (
    var t = const Duration(milliseconds: 100);
    t <= end;
    t += const Duration(milliseconds: 100)
  ) {
    await tester.pump(const Duration(milliseconds: 100));
    await scanSystemMapFrame(tester, name, t);
  }
  await settleSystemMapImages(tester);
}

const _scanWindow = Duration(seconds: 8);

Future<void> _unmount(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump(const Duration(seconds: 1));
}

FinalCallService _service(_Data data) => FinalCallService(
  command: _Commands(),
  query: _Query(data),
  interruption: _Reports(),
);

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

/// 구독할 때마다 고정 상태를 한 번 보내고 닫지 않습니다(실제 RTDB onValue와 같은 모양).
Stream<DatabaseEvent> _hold(Object? value) =>
    Stream.multi((controller) => controller.add(_Event(value)));

class _Query extends Fake implements FinalCallQueryService {
  _Query(this.data);
  final _Data data;
  @override
  Stream<DatabaseEvent> watchPublicGame(String roomCode) => _hold(data.$1);
  @override
  Stream<DatabaseEvent> watchPrivatePlayer({
    required String roomCode,
    required String uid,
  }) => _hold(data.$2);
  @override
  Future<DataSnapshot> readPublicGame(String roomCode) async =>
      _Snapshot(data.$1);
}

/// 모든 명령을 서버 호출 없이 수락합니다. 화면 상태는 fixture가 결정합니다.
class _Commands implements FinalCallCommandService {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      Future<Map<String, dynamic>>.value({'status': 'accepted'});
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

/// 복구 세션(GameRecoverySession)은 방 코드별 전역 상태라서, 테스트마다 다른
/// 방 코드를 써야 앞 테스트의 seq가 다음 테스트 상태를 '지난 값'으로 막지 않습니다.
class _Room extends Fake implements GameRoomContext {
  _Room(this.roomCode);
  @override
  final String roomCode;
  @override
  bool get isLeaving => false;
  @override
  Stream<bool> watchServerConnection() => Stream.multi((c) => c.add(true));
}
