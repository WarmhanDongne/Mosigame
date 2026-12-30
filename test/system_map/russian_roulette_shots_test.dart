// 시스템 맵 '러시안 룰렛' 화면 단계 캡처입니다(이슈 #343).
// 실제 RussianRouletteTabletScreen·RussianRoulettePhoneScreen을 6명 fixture로 띄워
// 선택 → 공개 → 회전 → 발사 → 결과 → 종료를 한 흐름으로 진행하며 단계마다 찍습니다.
// 서버·Firebase에는 연결하지 않습니다(세션 provider를 테스트용으로 교체).
// 실행: tool/system_map_shots/run.sh russian
//
// 시나리오(3라운드): 총구는 헬멧을 겨눔. 헬멧·우유팩이 돌리기 → 2칸 돌아 나(양동이)에게
// 멈춤. 나는 방패 → 막아냄. 이후 마지막 생존자로 내가 우승합니다.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
// ignore: depend_on_referenced_packages
import 'package:firebase_core_platform_interface/test.dart';
import 'package:game_kit/models/game_room_context.dart';
import 'package:game_kit/player_layouts/models/player_layout.dart';
import 'package:game_kit/recovery/models/game_recovery_context.dart';
import 'package:game_russian_roulette/src/phone.dart';
import 'package:game_russian_roulette/src/session.dart';
import 'package:game_russian_roulette/src/tablet.dart';
import 'package:game_russian_roulette/src/timing.dart';
import 'package:project00/platform/theme/platform_theme.dart';

import '../support/firebase_test_bootstrap.dart';
import 'shot_support.dart';

const _me = 'me';
const _uids = [_me, 'p1', 'p2', 'p3', 'p4', 'p5'];
const _names = ['양동이', '헬멧', '우유팩', '팝콘', '연필', '구름'];
const _chars = ['bear', 'elephant', 'penguin', 'cat', 'rabbit', 'fox'];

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

Map<String, dynamic> _players({
  Set<String> eliminated = const {},
  Map<String, int> ranks = const {},
}) => {
  for (var i = 0; i < _uids.length; i++)
    _uids[i]: {
      'nickname': _names[i],
      'characterId': _chars[i],
      'seatIndex': i,
      'status': eliminated.contains(_uids[i]) ? 'eliminated' : 'alive',
      if (ranks[_uids[i]] != null) 'rank': ranks[_uids[i]],
    },
};

const _actions = {
  'p1': 'spin',
  'p2': 'spin',
  _me: 'shield',
  'p3': 'none',
  'p4': 'none',
  'p5': 'none',
};

Map<String, dynamic> _pub(
  String phase, {
  String target = 'p1',
  int choices = 0,
  bool revealed = false,
  bool? blocked,
}) => {
  'status': 'playing',
  'phase': phase,
  // 3라운드: 1라운드 시작 연출·조작 안내를 건너뛴 일반 진행 화면입니다.
  'round': 3,
  'startedAt': 1000,
  'targetUid': target,
  'turnDeadlineAt': DateTime.now().millisecondsSinceEpoch + 17400,
  'choiceCount': choices,
  'spinCount': revealed ? 2 : 0,
  'players': _players(),
  if (revealed) 'revealedActions': _actions,
  'shotBlocked': blocked,
  'eliminatedUid': null,
};

Map<String, dynamic> _finished() => {
  'status': 'finished',
  'phase': 'finished',
  'round': 9,
  'startedAt': 1000,
  'winnerUid': _me,
  'players': _players(
    eliminated: {'p1', 'p2', 'p3', 'p4', 'p5'},
    ranks: {_me: 1, 'p2': 2, 'p1': 3, 'p4': 4, 'p3': 5, 'p5': 6},
  ),
};

/// (단계 이름, 공개 상태, 단계 시작 뒤 찍을 시점 ms)입니다. 시스템 맵 gameGuideShots.russian 순서.
/// 마감 시각(turnDeadlineAt)이 테스트마다 새로 잡히도록 매번 만듭니다.
List<(String, Map<String, dynamic>, int)> _buildPhases() => [
  ('selecting', _pub('selecting', choices: 2), 2000),
  (
    'revealing',
    _pub('revealing', choices: 6, revealed: true),
    // 6명 행동 카드가 모두 뒤집힌 뒤입니다.
    RussianRouletteTiming.revealing(6).inMilliseconds - 300,
  ),
  (
    'rotating',
    _pub('rotating', target: _me, choices: 6, revealed: true),
    // 두 칸 회전 중간 프레임입니다.
    RussianRouletteTiming.rotating(2).inMilliseconds ~/ 2,
  ),
  ('firing', _pub('firing', target: _me, choices: 6, revealed: true), 500),
  (
    'outcome',
    _pub('outcome', target: _me, choices: 6, revealed: true, blocked: true),
    1500,
  ),
  ('finished', _finished(), 3000),
];

/// 휴대폰 캡처 시점 기준입니다(`SYSTEM_MAP_SCAN=1`로 0.2초 간격 프레임을 뽑아 골랐습니다).
/// 공개: 6명 행동이 다 뒤집힌 뒤 '돌리기 N명' 합계 패널이 5.6~6.2초에 올라오므로,
/// 패널이 다 올라온 7초에 찍습니다(태블릿 시점에 찍으면 패널이 반투명으로 나옵니다).
///
/// 회전: 화면 중간(태블릿 시점)에는 '1/2 → 2/2' 숫자가 바뀌는 중이라 겹쳐 보이므로,
/// 휴대폰은 두 번째 칸으로 들어가 숫자가 '2/2'로 바뀐 뒤(끝나기 0.3초 전)를 찍습니다.
final _phoneAt = {
  'revealing': 7000,
  'rotating': RussianRouletteTiming.rotating(2).inMilliseconds - 300,
};

/// 전환이 끝난 또렷한 화면이어야 하는 단계입니다.
const _tabletStill = {'selecting', 'finished'};
const _phoneStill = {'selecting', 'revealing', 'outcome', 'finished'};

const _private = {'choiceSubmitted': true, 'action': 'shield'};

class _Session extends RussianRouletteSessionController {
  _Session(super.args, this.phases);
  final List<(String, Map<String, dynamic>, int)> phases;

  // 방 코드별 전역 복구 세션 대신 테스트 전용 세션을 씁니다.
  @override
  final recoverySession = GameRecoverySession()
    ..localUsable = true
    ..serverConfirmed = true;

  @override
  RussianRouletteSessionState build() =>
      RussianRouletteSessionState(loading: false, publicState: phases.first.$2);

  void set(Map<String, dynamic> pub, Map<String, dynamic> priv) {
    state = state.copyWith(publicState: pub, privateState: priv);
  }

  // 서버 명령은 보내지 않습니다. 단계는 테스트가 시간에 맞춰 넘깁니다.
  @override
  Future<bool> execute(Future<Object?> Function() command) async => true;

  @override
  void reportScreenReady({required bool assetsReady}) {}
}

class _Room extends Fake implements GameRoomContext {}

/// 화면은 단계 경과를 실제 시계(DateTime.now)로, 총 회전은 프레임 틱으로 잽니다.
/// 실제로 흐른 만큼 16ms씩 프레임을 진행해 두 시계를 맞춥니다.
final _real = Stopwatch();
var _fake = 0;

Future<void> _wait(WidgetTester tester, int ms) async {
  await tester.runAsync(() => Future<void>.delayed(Duration(milliseconds: ms)));
  final target = _real.elapsedMilliseconds;
  while (_fake + 16 <= target) {
    _fake += 16;
    await tester.pump(const Duration(milliseconds: 16));
  }
}

Future<void> _run(WidgetTester tester, {required bool phone}) async {
  await loadSystemMapFonts(tester);
  applySystemMapDevice(
    tester,
    phone ? systemMapPhonePortrait : systemMapTablet,
  );
  _real
    ..reset()
    ..start();
  _fake = 0;
  final uid = phone ? _me : 'controller';
  final room = phone ? 'RP' : 'RT';
  final args = RussianRouletteSessionArgs(
    roomCode: room,
    uid: uid,
    watchPrivate: phone,
  );
  final phases = _buildPhases();
  final session = _Session(args, phases);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        russianRouletteUidProvider.overrideWithValue(uid),
        russianRouletteSessionProvider(args).overrideWith(() => session),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        // 실제 앱(lib/app.dart)과 같은 테마·기본 글꼴입니다.
        theme: PlatformTheme.light(locale: const Locale('ko')),
        // 대화상자 route까지 찍도록 Navigator 전체를 감쌉니다.
        builder: (context, child) =>
            RepaintBoundary(key: systemMapShotKey, child: child),
        home: phone
            ? RussianRoulettePhoneScreen(
                roomCode: room,
                provider: _Room(),
                onExitRoom: () async => true,
              )
            : RussianRouletteTabletScreen(
                roomCode: room,
                provider: _Room(),
                playerLayout: _layout,
              ),
      ),
    ),
  );
  // 첫 화면 진입·이미지 디코드를 기다립니다.
  await _wait(tester, 1500);

  final device = phone ? 'phone' : 'tablet';
  for (final (index, (name, pub, at)) in phases.indexed) {
    if (index > 0) session.set(pub, phone ? _private : const {});
    final realStart = _real.elapsedMilliseconds;
    final fakeStart = _fake;
    await tester.pump();
    var skip = index == 0 ? 0 : (phone ? _phoneAt[name] : null) ?? at;
    // 시점 탐색 모드는 대표 시점보다 넉넉히 흘리며 프레임을 남깁니다.
    if (systemMapScanEnabled && index > 0) skip = at + 3000;
    var scanned = 0;
    // 회전은 틱 시계, 나머지는 실제 시계 기준으로 대표 시점을 잡습니다.
    while ((name == 'rotating'
            ? _fake - fakeStart
            : _real.elapsedMilliseconds - realStart) <
        skip) {
      await _wait(tester, 50);
      final elapsed = _real.elapsedMilliseconds - realStart;
      if (systemMapScanEnabled && elapsed - scanned >= 200) {
        scanned = elapsed - elapsed % 200;
        await scanSystemMapFrame(
          tester,
          'russian_${device}_$name',
          Duration(milliseconds: scanned),
        );
      }
    }
    // 전환이 끝난 프레임이어야 하는 컷은 찍은 뒤 0.4초 동안 멈춰 있는지 확인합니다.
    // 공개·회전·발포처럼 움직임이 곧 내용인 컷은 확인하지 않습니다.
    final still = (phone ? _phoneStill : _tabletStill).contains(name);
    await captureSystemMapShot(
      tester,
      'russian_${device}_$name',
      stillWithin: still ? const Duration(milliseconds: 400) : null,
      maxMotion: !phone && name == 'finished' ? systemMapWinnerMaxMotion : 0.03,
    );
  }
  await tester.pumpWidget(const SizedBox.shrink());
  await _wait(tester, 200);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  TestFirebaseCoreHostApi.setUp(FirebaseTestCore());
  setUpAll(initializeFirebaseAppsForTest);

  testWidgets('러시안 룰렛 시스템 맵 · 태블릿', (tester) async {
    await _run(tester, phone: false);
  });

  testWidgets('러시안 룰렛 시스템 맵 · 휴대폰', (tester) async {
    await _run(tester, phone: true);
  });
}
