// 로비 1인칭 규칙 연출(lobby cinematic)에 쓸 실제 화면 PNG를 뜹니다.
// 단언 없음. 실행: flutter test test/lobby_shots_test.dart
// 결과: build/lobby_shots/*.png
//
// 시나리오(4명, 3라운드): 총구는 헬멧(오른쪽 위)을 겨눔. 나는 왼쪽 아래.
// 헬멧·우유팩이 돌리기 → 2칸 돌아 나에게 멈춤. 나는 방패 → 막아냄.
// 공개 순서: 헬멧(돌리기) → 우유팩(돌리기) → 나(방패) → 팝콘(아무것도 안 하기)
import 'dart:io';
import 'dart:ui' as ui;

// ignore: depend_on_referenced_packages
import 'package:firebase_core/firebase_core.dart';
// ignore: depend_on_referenced_packages
import 'package:firebase_core_platform_interface/test.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/firebase/firebase_options_test.dart';
import 'package:game_kit/models/game_room_context.dart';
import 'package:game_kit/player_layouts/models/player_layout.dart';
import 'package:game_kit/recovery/models/game_recovery_context.dart';
import 'package:game_russian_roulette/src/phone.dart';
import 'package:game_russian_roulette/src/session.dart';
import 'package:game_russian_roulette/src/tablet.dart';
import 'package:game_russian_roulette/src/timing.dart';

import 'support/lobby_shot_support.dart';

const _out = 'build/lobby_shots_v2';
const _names = ['팝콘', '헬멧', '우유팩', '양동이'];
const _chars = ['cat', 'elephant', 'penguin', 'bear'];
const _uids = ['p0', 'p1', 'p2', 'me'];

Map<String, dynamic> _players() => {
  for (var i = 0; i < 4; i++)
    _uids[i]: {
      'nickname': _names[i],
      'characterId': _chars[i],
      'seatIndex': i,
      'status': 'alive',
    },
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
  'round': 3,
  'startedAt': 1000,
  'targetUid': target,
  'turnDeadlineAt': DateTime.now().millisecondsSinceEpoch + 17400,
  'choiceCount': choices,
  'spinCount': revealed ? 2 : 0,
  'players': _players(),
  if (revealed)
    'revealedActions': {
      'p1': 'spin',
      'p2': 'spin',
      'me': 'shield',
      'p0': 'none',
    },
  'shotBlocked': blocked,
  'eliminatedUid': null,
};

class _Session extends RussianRouletteSessionController {
  _Session(super.args);

  @override
  final recoverySession = GameRecoverySession()
    ..localUsable = true
    ..serverConfirmed = true;

  @override
  RussianRouletteSessionState build() =>
      RussianRouletteSessionState(loading: false, publicState: _pub('selecting'));

  void set(Map<String, dynamic> pub, [Map<String, dynamic>? priv]) {
    state = state.copyWith(publicState: pub, privateState: priv);
  }

  // 서버 명령은 보내지 않습니다. 단계는 테스트가 시간에 맞춰 넘깁니다.
  @override
  Future<bool> execute(Future<Object?> Function() command) async => true;

  @override
  void reportScreenReady({required bool assetsReady}) {}
}

class _Room extends Fake implements GameRoomContext {}

final _layout = PlayerLayoutModel(
  players: [
    for (var i = 0; i < 4; i++)
      PlayerLayoutPlayer(
        uid: 'x$i',
        nickname: 'x',
        characterId: 'frog',
        seatIndex: i,
      ),
  ],
);

final _key = GlobalKey();

Future<void> _shot(WidgetTester tester, String name, double ratio) async {
  final boundary =
      _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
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

/// 실제 시계(DateTime.now)와 테스트 시계를 같이 흘려 보냅니다.
/// 화면이 단계 경과는 DateTime.now로, 총 회전은 틱(한 틱 최대 50ms)으로 재므로
/// 실제로 흐른 만큼 16ms씩 나눠 프레임을 진행합니다.
final _real = Stopwatch();
var _fake = 0;

Future<void> _wait(WidgetTester tester, int ms) async {
  if (!_real.isRunning) _real.start();
  await tester.runAsync(() => Future<void>.delayed(Duration(milliseconds: ms)));
  final target = _real.elapsedMilliseconds;
  while (_fake + 16 <= target) {
    _fake += 16;
    await tester.pump(const Duration(milliseconds: 16));
  }
}

Future<void> _run(
  WidgetTester tester, {
  required String prefix,
  required bool phone,
  required double ratio,
}) async {
  await loadSweepFonts(tester);
    await _loadIconFont(tester);
  addTearDown(tester.view.reset);
  applySweepDevice(
    tester,
    phone
        ? const SweepDevice(
            'iPhone 14',
            Size(390, 844),
            padding: EdgeInsets.only(top: 47, bottom: 34),
          )
        : const SweepDevice(
            'iPad Pro 11',
            Size(1194, 834),
            padding: EdgeInsets.only(top: 24, bottom: 20),
          ),
  );
  _real
    ..reset()
    ..start();
  _fake = 0;
  final uid = phone ? 'me' : 'controller';
  final args = RussianRouletteSessionArgs(
    roomCode: 'LOBBY',
    uid: uid,
    watchPrivate: phone,
  );
  final session = _Session(args);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        russianRouletteUidProvider.overrideWithValue(uid),
        russianRouletteSessionProvider(args).overrideWith(() => session),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: sweepTheme(),
        home: RepaintBoundary(
          key: _key,
          child: phone
              ? RussianRoulettePhoneScreen(
                  roomCode: 'LOBBY',
                  provider: _Room(),
                  onExitRoom: () async => true,
                )
              : RussianRouletteTabletScreen(
                  roomCode: 'LOBBY',
                  provider: _Room(),
                  playerLayout: _layout,
                ),
        ),
      ),
    ),
  );
  for (var i = 0; i < 10; i++) {
    await _wait(tester, 200);
  }
  // ① 선택: 총구는 헬멧. 아무도 아직 안 고름.
  await _shot(tester, '${prefix}_1_select', ratio);
  if (phone) {
    // ② 내가 방패를 고름(제출 완료 화면).
    session.set(_pub('selecting', choices: 1), {
      'choiceSubmitted': true,
      'action': 'shield',
    });
    for (var i = 0; i < 5; i++) {
      await _wait(tester, 200);
    }
    await _shot(tester, '${prefix}_2_chosen', ratio);
  }
  session.set(_pub('selecting', choices: 3), {
    if (phone) 'choiceSubmitted': true,
    if (phone) 'action': 'shield',
  });
  await _wait(tester, 400);
  if (!phone) await _shot(tester, '${prefix}_2_chosen', ratio);

  final phases = <(String, Map<String, dynamic>, int)>[
    (
      'reveal',
      _pub('revealing', choices: 4, revealed: true),
      RussianRouletteTiming.revealing(4).inMilliseconds,
    ),
    (
      'rotate',
      _pub('rotating', target: 'me', choices: 4, revealed: true),
      RussianRouletteTiming.rotating(2).inMilliseconds,
    ),
    (
      'fire',
      _pub('firing', target: 'me', choices: 4, revealed: true),
      RussianRouletteTiming.firingHold.inMilliseconds,
    ),
    (
      'outcome',
      _pub(
        'outcome',
        target: 'me',
        choices: 4,
        revealed: true,
        blocked: true,
      ),
      RussianRouletteTiming.outcome(blocked: true).inMilliseconds,
    ),
  ];
  for (final (index, (name, pub, length)) in phases.indexed) {
    session.set(pub, {
      if (phone) 'choiceSubmitted': true,
      if (phone) 'action': 'shield',
    });
    final realStart = _real.elapsedMilliseconds;
    final fakeStart = _fake;
    await tester.pump();
    while (_real.elapsedMilliseconds - realStart < length ||
        _fake - fakeStart < length) {
      // 회전은 틱 시계, 나머지는 실제 시계로 진행되므로 그 기준으로 이름을 붙입니다.
      final ms = name == 'rotate'
          ? _fake - fakeStart
          : _real.elapsedMilliseconds - realStart;
      final at = ms.toString().padLeft(5, '0');
      await _shot(tester, '${prefix}_${index + 3}_${name}_$at', ratio);
      await _wait(tester, 60);
    }
  }
  await tester.pumpWidget(const SizedBox.shrink());
  await _wait(tester, 100);
}


/// 테스트 환경에는 머티리얼 아이콘 글꼴이 없어 네모로 그려지므로 SDK에서 직접 읽습니다.
Future<void> _loadIconFont(WidgetTester tester) => tester.runAsync(() async {
  final root = Platform.environment['FLUTTER_ROOT'];
  if (root == null) return;
  final file = File('$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  if (!file.existsSync()) return;
  final loader = FontLoader('MaterialIcons')
    ..addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())));
  await loader.load();
});

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  TestFirebaseCoreHostApi.setUp(MockFirebaseApp());
  setUpAll(() async {
    await Firebase.initializeApp();
    await Firebase.initializeApp(
      name: 'mosigame-test',
      options: TestFirebaseOptions.currentPlatform,
    );
  });

  testWidgets('러시안룰렛 로비 연출 · 휴대폰', (tester) async {
    await _run(tester, prefix: 'rr_phone', phone: true, ratio: 1.5);
  });

  testWidgets('러시안룰렛 로비 연출 · 태블릿', (tester) async {
    await _run(tester, prefix: 'rr_tablet', phone: false, ratio: .6);
  });
}
