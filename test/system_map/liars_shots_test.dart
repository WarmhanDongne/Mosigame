// 시스템 맵 '라이어스 포커' 화면 단계 캡처입니다(이슈 #343).
// 실제 LiarsPokerTabletGame·LiarsPokerPhoneGame 보드를 6명 fixture 상태로 띄워 찍습니다.
// 서버·Firebase에는 연결하지 않습니다(가짜 query·command 서비스).
// 실행: tool/system_map_shots/run.sh liars
import 'dart:async';

// ignore: depend_on_referenced_packages
import 'package:firebase_auth_platform_interface/firebase_auth_platform_interface.dart';
// ignore: depend_on_referenced_packages
import 'package:firebase_core_platform_interface/test.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/firebase/firebase_backend.dart';
import 'package:game_kit/models/game_room_context.dart';
import 'package:game_kit/player_layouts/models/player_layout.dart';
import 'package:game_kit/recovery/services/game_interruption_command_service.dart';
import 'package:game_liars_poker/phone/phone_board.dart';
import 'package:game_liars_poker/shared/services/command_service.dart';
import 'package:game_liars_poker/shared/services/game_service.dart';
import 'package:game_liars_poker/shared/services/query_service.dart';
import 'package:game_liars_poker/tablet/tablet_board.dart';
import 'package:project00/platform/theme/platform_theme.dart';

import '../support/firebase_test_bootstrap.dart';
import 'shot_support.dart';

const _me = 'me';
const _uids = [_me, 'p1', 'p2', 'p3', 'p4', 'p5'];
const _names = ['양동이', '팝콘', '헬멧', '우유팩', '연필', '구름'];
const _chars = ['bear', 'cat', 'elephant', 'penguin', 'rabbit', 'fox'];

final _layout = PlayerLayoutModel(
  players: [
    for (var i = 0; i < _uids.length; i++)
      PlayerLayoutPlayer(
        uid: _uids[i],
        nickname: _names[i],
        characterId: _chars[i],
        seatIndex: i,
      ),
  ],
);

Map<String, Object?> _players({
  List<int> cards = const [5, 5, 5, 5, 5, 5],
  Set<String> eliminated = const {},
  Map<String, int> penalties = const {},
}) => {
  for (var i = 0; i < _uids.length; i++)
    _uids[i]: {
      'uid': _uids[i],
      'nickname': _names[i],
      'characterId': _chars[i],
      'seatIndex': i,
      'status': eliminated.contains(_uids[i]) ? 'eliminated' : 'alive',
      'remainingCardCount': cards[i],
      'penaltyCount': penalties[_uids[i]] ?? 0,
    },
};

final _now = DateTime.now().millisecondsSinceEpoch;

Map<String, Object?> _play(
  String id,
  String uid,
  int count, {
  bool revealed = false,
  List<String> actual = const [],
  int order = 0,
}) => {
  'playId': id,
  'round': 1,
  'playerUid': uid,
  'cardCount': count,
  'declaredRank': 'TRUTH',
  'revealed': revealed,
  'actualRanks': revealed ? actual : null,
  'submittedAt': _now - 60000 + order * 1000,
};

Map<String, Object?> _public({
  String status = 'playing',
  required String phase,
  String? turnUid = _me,
  List<Map<String, Object?>> plays = const [],
  List<int> cards = const [5, 5, 5, 5, 5, 5],
  Set<String> eliminated = const {},
  Map<String, int> penalties = const {},
  int seq = 3,
  Map<String, Object?> extra = const {},
}) => {
  'gameInstanceId': 'g1',
  'phaseSeq': seq,
  'turnSeq': seq,
  'dataSeq': seq,
  'resumeEpoch': 1,
  'revision': seq,
  'status': status,
  'phase': phase,
  'gameType': 'liars_poker',
  'round': 1,
  'table': 'TRUTH',
  'truthCardCount': 18,
  'lieCardCount': 12,
  'turnUid': turnUid,
  'turnDeadlineAt': _now + 24000,
  'players': _players(
    cards: cards,
    eliminated: eliminated,
    penalties: penalties,
  ),
  'roundPlays': {for (final play in plays) play['playId']: play},
  'lastPlay': plays.isEmpty ? null : plays.last,
  ...extra,
};

Map<String, Object?> _private(List<String> hand, {int seq = 3}) => {
  '_context': {
    'gameInstanceId': 'g1',
    'phaseSeq': seq,
    'turnSeq': seq,
    'dataSeq': seq,
  },
  'hand': {
    for (var i = 0; i < hand.length; i++) 'c$i': {'id': 'c$i', 'rank': hand[i]},
  },
};

const _hand = ['TRUTH', 'TRUTH', 'LIE', 'TRUTH', 'LIE'];

/// 이번 라운드에 앞사람들이 낸 카드 더미입니다(태블릿 중앙).
final _earlierPlays = [
  _play('a', 'p3', 2, order: 0),
  _play('b', 'p4', 1, order: 1),
  _play('c', 'p5', 2, order: 2),
];

/// 한 단계에서 차례로 보내는 (공개, 개인) 상태입니다. 두 번째 이후 값은
/// [_stepGap]마다 보내 태블릿의 "새 공개" 같은 전환 연출을 실제처럼 띄웁니다.
typedef _Step = (Map<String, Object?>, Map<String, Object?>);
const _stepGap = Duration(milliseconds: 1500);

/// 시스템 맵 gameGuideShots.liars 순서입니다.
final _stages = <String, List<_Step>>{
  // 1. 시작 함수 실행 직후 dealing 상태.
  'start': [(_public(phase: 'dealing', turnUid: null), _private(const []))],
  // 2. 태블릿 분배 연출 중간 프레임. 휴대폰은 분배 완료 뒤 받은 손패를 펼칩니다.
  'deal': [
    (
      _public(phase: 'dealing', turnUid: null, seq: 2),
      _private(const [], seq: 2),
    ),
    (_public(phase: 'playing'), _private(_hand)),
  ],
  // 3. 내 차례. 앞사람들이 이미 낸 카드가 중앙에 쌓여 있습니다.
  'turn': [
    (
      _public(
        phase: 'playing',
        plays: _earlierPlays,
        cards: [5, 5, 5, 3, 4, 3],
      ),
      _private(_hand),
    ),
  ],
  // 4. LIAR 도전. 태블릿은 직전 제출 카드를 뒤집고, 휴대폰은 마지막 카드 LIAR/FOLD 선택입니다.
  'challenge': [
    (
      _public(
        phase: 'playing',
        turnUid: 'p1',
        plays: [..._earlierPlays, _play('d', _me, 2, order: 3)],
        cards: [3, 5, 5, 3, 4, 3],
      ),
      _private(const ['TRUTH', 'LIE', 'TRUTH']),
    ),
    (
      _public(
        phase: 'penalty',
        turnUid: 'p1',
        seq: 4,
        plays: [
          ..._earlierPlays,
          _play(
            'd',
            _me,
            2,
            order: 3,
            revealed: true,
            actual: ['TRUTH', 'LIE'],
          ),
        ],
        cards: [3, 5, 5, 3, 4, 3],
        extra: {'penaltyTargetUid': _me},
      ),
      _private(const ['TRUTH', 'LIE', 'TRUTH'], seq: 4),
    ),
  ],
  // 5. 벌칙 룰렛. '헬멧'이 낸 카드에 LIAR가 걸려 거짓이 드러난 뒤입니다.
  'penalty': [
    (
      _public(
        phase: 'playing',
        plays: [..._earlierPlays, _play('d', 'p2', 2, order: 3)],
        cards: [5, 5, 3, 3, 4, 3],
      ),
      _private(_hand),
    ),
    (
      _public(
        phase: 'penalty',
        turnUid: _me,
        seq: 4,
        plays: [
          ..._earlierPlays,
          _play(
            'd',
            'p2',
            2,
            order: 3,
            revealed: true,
            actual: ['TRUTH', 'LIE'],
          ),
        ],
        cards: [5, 5, 3, 3, 4, 3],
        penalties: {'p2': 1},
        extra: {'penaltyTargetUid': 'p2'},
      ),
      _private(_hand, seq: 4),
    ),
  ],
  // 6. 최종 우승. 마지막 둘 중 '팝콘'이 탈락해 '양동이'가 우승합니다.
  'winner': [
    (
      _public(
        phase: 'playing',
        turnUid: 'p1',
        plays: [_play('a', _me, 2)],
        cards: [3, 5, 0, 0, 0, 0],
        eliminated: {'p2', 'p3', 'p4', 'p5'},
      ),
      _private(const ['TRUTH', 'LIE', 'TRUTH']),
    ),
    (
      _public(
        status: 'finished',
        phase: 'finished',
        turnUid: null,
        seq: 4,
        cards: [3, 0, 0, 0, 0, 0],
        eliminated: {'p1', 'p2', 'p3', 'p4', 'p5'},
        extra: {'winnerUid': _me, 'finishReason': 'winner'},
      ),
      _private(const ['TRUTH', 'LIE', 'TRUTH'], seq: 4),
    ),
  ],
};

/// 휴대폰 마지막 카드 도전 상태입니다. 잔여 카드가 나만 남고 직전 제출은 '팝콘'입니다.
final _phoneChallenge = <_Step>[
  (
    _public(
      phase: 'playing',
      turnUid: 'p1',
      plays: [..._earlierPlays],
      cards: [3, 2, 0, 0, 0, 0],
    ),
    _private(const ['TRUTH', 'LIE', 'TRUTH']),
  ),
  (
    _public(
      phase: 'lastCardChallenge',
      seq: 4,
      plays: [..._earlierPlays, _play('d', 'p1', 2, order: 3)],
      cards: [3, 0, 0, 0, 0, 0],
    ),
    _private(const ['TRUTH', 'LIE', 'TRUTH'], seq: 4),
  ),
];

/// 캡처 시점 기준입니다(`SYSTEM_MAP_SCAN=1`로 0.2초 간격 프레임을 뽑아 골랐습니다).
/// 시간은 마지막 상태가 도착한 뒤부터 잽니다.
/// - 분배·룰렛처럼 움직임이 곧 내용인 단계는 연출 도중 프레임을 찍습니다.
/// - 나머지는 화면 전환이 끝난 뒤 또렷한 프레임을 찍고, 찍은 뒤 0.4초 동안
///   화면이 거의 바뀌지 않는지(전환 도중이 아닌지) 확인합니다.
const _tabletAt = {
  // 분배 전 '이번 판 진실 카드' 18장 공개(0.6~2.6초)가 다 펼쳐진 프레임입니다.
  'start': Duration(milliseconds: 1400),
  // 섞은 덱에서 6명 자리로 카드가 날아가는 도중(4.2~7.4초)입니다.
  'deal': Duration(milliseconds: 5800),
  // 직전 제출 카드가 뒤집혀 거짓(X)이 드러난 뒤, 룰렛 전환(4.2초) 전입니다.
  'challenge': Duration(milliseconds: 3200),
  // 벌칙 룰렛이 도는 도중입니다.
  'penalty': Duration(milliseconds: 7000),
  'winner': Duration(milliseconds: 5000),
};
const _phoneAt = {
  // 분배가 끝나 손패가 부채꼴로 펼쳐지는 도중입니다.
  'deal': Duration(milliseconds: 2200),
  // '벌칙 진행 중' 안내가 다 뜬 뒤(4.3~6.5초 사이)입니다.
  'penalty': Duration(milliseconds: 5000),
};
const _defaultAt = Duration(milliseconds: 4000);
const _still = Duration(milliseconds: 400);

/// 전환이 끝난 뒤에도 계속 도는 장식 연출이 있어 허용 변화량을 넓히는 컷입니다.
/// 휴대폰 시작: '태블릿을 봐 주세요' 태블릿 그림 테두리가 계속 빛납니다(약 5%).
const _ambientShots = {'liars_phone_start'};

/// 움직임이 곧 내용이라 정지 확인을 하지 않는 컷입니다.
const _motionShots = {
  'liars_tablet_deal',
  'liars_tablet_penalty',
  'liars_phone_deal',
};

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

  for (final MapEntry(key: stage, value: steps) in _stages.entries) {
    testWidgets('라이어스 시스템 맵 · 태블릿 · $stage', (tester) async {
      final room = 'LT-$stage';
      // 태블릿 시작·분배 컷은 분배 완료 전(dealing) 연출 도중 프레임입니다.
      final tabletSteps = stage == 'deal' ? steps.take(1).toList() : steps;
      final name = 'liars_tablet_$stage';
      await loadSystemMapFonts(tester);
      applySystemMapDevice(tester, systemMapTablet);
      await tester.pumpWidget(
        _app(
          LiarsPokerTabletGame(
            playerLayout: _layout,
            provider: _Room(room),
            roomCode: room,
            gameService: _service(tabletSteps),
          ),
          tablet: true,
        ),
      );
      await _advance(tester, _tabletAt[stage] ?? _defaultAt, tabletSteps, name);
      await captureSystemMapShot(
        tester,
        name,
        stillWithin: _motionShots.contains(name) ? null : _still,
      );
      await _unmount(tester);
    });

    testWidgets('라이어스 시스템 맵 · 휴대폰 · $stage', (tester) async {
      final room = 'LP-$stage';
      await loadSystemMapFonts(tester);
      applySystemMapDevice(tester, systemMapPhonePortrait);
      final phoneSteps = stage == 'challenge' ? _phoneChallenge : steps;
      await tester.pumpWidget(
        _app(
          LiarsPokerPhoneGame(
            roomCode: room,
            provider: _Room(room),
            gameService: _service(phoneSteps),
            onExitRoom: () async => true,
          ),
          tablet: false,
        ),
      );
      final name = 'liars_phone_$stage';
      await _advance(tester, _phoneAt[stage] ?? _defaultAt, phoneSteps, name);
      await captureSystemMapShot(
        tester,
        name,
        stillWithin: _motionShots.contains(name) ? null : _still,
        maxMotion: _ambientShots.contains(name) ? 0.08 : 0.03,
      );
      await _unmount(tester);
    });
  }
}

/// 실제 앱(lib/app.dart)과 같은 ScreenUtil 기준 크기·테마·기본 글꼴입니다.
Widget _app(Widget board, {required bool tablet}) => ProviderScope(
  child: ScreenUtilInit(
    designSize: tablet ? const Size(834, 1194) : const Size(390, 844),
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: PlatformTheme.light(locale: const Locale('ko')),
      // 결과 화면은 대화상자 route로 뜨므로 Navigator 전체를 찍습니다.
      builder: (context, child) =>
          RepaintBoundary(key: systemMapShotKey, child: child),
      home: board,
    ),
  ),
);

/// 이미지 로딩 뒤, 단계 전환 시간 + 대표 프레임 시간만큼 흘립니다.
Future<void> _advance(
  WidgetTester tester,
  Duration settle,
  List<_Step> steps,
  String name,
) async {
  await settleSystemMapImages(tester);
  var total = _stepGap * (steps.length - 1) + settle;
  // 시점 탐색 모드는 캡처 시점보다 넉넉히 흘리며 프레임을 남깁니다.
  if (systemMapScanEnabled) total = _stepGap * (steps.length - 1) + _scanWindow;
  for (
    var t = const Duration(milliseconds: 100);
    t <= total;
    t += const Duration(milliseconds: 100)
  ) {
    await tester.pump(const Duration(milliseconds: 100));
    await scanSystemMapFrame(tester, name, t);
  }
  await settleSystemMapImages(tester);
}

const _scanWindow = Duration(seconds: 9);

Future<void> _unmount(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  // 보드의 에셋 준비 제한 시간(12초) 타이머가 끝나도록 흘립니다.
  await tester.pump(const Duration(seconds: 13));
}

LiarsPokerService _service(List<_Step> steps) => LiarsPokerService(
  command: _Commands(),
  query: _Query(steps),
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

/// 구독하면 첫 값을 바로, 나머지는 [_stepGap]마다 보내고 닫지 않습니다
/// (실제 RTDB onValue와 같은 모양). 구독이 끊기면 남은 타이머를 취소합니다.
Stream<DatabaseEvent> _sequence(List<Object?> values) =>
    Stream.multi((controller) {
      controller.add(_Event(values.first));
      final timers = [
        for (var i = 1; i < values.length; i++)
          Timer(_stepGap * i, () => controller.add(_Event(values[i]))),
      ];
      controller.onCancel = () {
        for (final timer in timers) {
          timer.cancel();
        }
      };
    });

class _Query extends Fake implements LiarsPokerQueryService {
  _Query(this.steps);
  final List<_Step> steps;
  @override
  Stream<DatabaseEvent> watchPublicGame(String roomCode) =>
      _sequence([for (final step in steps) step.$1]);
  @override
  Stream<DatabaseEvent> watchPrivatePlayer({
    required String roomCode,
    required String uid,
  }) => _sequence([for (final step in steps) step.$2]);
  @override
  Stream<DatabaseEvent> watchPrivateHand({
    required String roomCode,
    required String uid,
  }) => _sequence([for (final step in steps) step.$2['hand']]);
  @override
  Future<DataSnapshot> readPublicGame(String roomCode) async =>
      _Snapshot(steps.first.$1);
}

/// 모든 명령을 서버 호출 없이 수락합니다. 화면 상태는 fixture가 결정합니다.
class _Commands implements LiarsPokerCommandService {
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
  List<GameRoomPlayer> get players => [];
  @override
  GameRoomMetadata? get selectedGame => null;
  @override
  Stream<bool> watchServerConnection() => Stream.multi((c) => c.add(true));
}
