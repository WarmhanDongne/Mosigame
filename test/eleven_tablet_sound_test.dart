// 일레븐 태블릿이 한 판 동안 소리를 제때 내는지 실제 게임 화면으로 확인합니다.
//
// 서버 상태만 바꿔 넣고, 재생 장치 대신 어떤 소리를 언제 불렀는지 기록합니다.

// ignore: depend_on_referenced_packages
import 'package:firebase_auth_platform_interface/firebase_auth_platform_interface.dart';
// ignore: depend_on_referenced_packages
import 'package:firebase_core_platform_interface/test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_eleven/game_sounds.dart';
import 'package:game_eleven/shared/models/game_state.dart';
import 'package:game_eleven/shared/providers/game_controller.dart';
import 'package:game_eleven/shared/providers/session_provider.dart';
import 'package:game_eleven/shared/services/game_service.dart';
import 'package:game_eleven/shared/services/public_state_mapper.dart';
import 'package:game_eleven/tablet/tablet_board.dart';
import 'package:game_kit/firebase/firebase_backend.dart';
import 'package:game_kit/models/game_room_context.dart';
import 'package:game_kit/recovery/models/game_recovery_context.dart';
import 'package:game_kit/sound/providers/sound_provider.dart';
import 'package:game_kit/sound/services/sound_service.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/firebase_test_bootstrap.dart';

const _roomCode = 'ELVNS';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  TestFirebaseCoreHostApi.setUp(MockFirebaseApp());
  setUpAll(initializeFirebaseAppsForTest);
  setUp(() {
    FirebaseAuthPlatform.instanceFor(
      app: FirebaseBackend.app,
      pluginConstants: {
        'APP_CURRENT_USER': [
          InternalUserInfo(
            uid: 'tablet',
            isAnonymous: false,
            isEmailVerified: true,
          ).encode(),
          <Map<Object?, Object?>>[],
        ],
      },
    );
  });

  testWidgets('시작: 인트로 → 불이 켜질 때 배경음악 → 카드 펼치기', (tester) async {
    final (_, sound) = await _open(tester, _draw());
    expect(sound.preloadedSolo, ElevenSounds.preloadTargets);
    expect(sound.take(), [ElevenSounds.intro]);
    await _run(tester, 3300);
    expect(sound.take(), isEmpty);
    await _run(tester, 400);
    expect(sound.take(), ['bgm ${ElevenSounds.background}']);
    await _run(tester, 1000);
    expect(sound.take(), [ElevenSounds.cardDeal]);
    await _close(tester);
    expect(sound.take(), ['bgm stop']);
  });

  testWidgets('제출: 마감 5초 전 초읽기가 울리다가 카드를 내면 멈추고 밀기로 이어진다', (tester) async {
    final soon = DateTime.now().millisecondsSinceEpoch + 7000;
    final (game, sound) = await _open(tester, _submit('firstSubmit', soon));
    expect(sound.take(), ['bgm ${ElevenSounds.background}']);
    await _run(tester, 2500);
    expect(sound.take(), ['tick ${ElevenSounds.timer}']);

    game.show(_submit('secondSubmit', soon + 60000, color: 'black'));
    await _run(tester, 100);
    expect(sound.take(), ['tick stop']);
    await _run(tester, 5300);
    expect(sound.take(), [
      ElevenSounds.cardPushFirst,
      ElevenSounds.cardPushSecond,
      ElevenSounds.cardPushLast,
      ElevenSounds.cardSlam,
      ElevenSounds.turnWave,
    ]);
    await _close(tester);
  });

  testWidgets('오래 멈췄다 돌아오면 밀린 소리를 한꺼번에 내지 않는다', (tester) async {
    final later = DateTime.now().millisecondsSinceEpoch + 60000;
    final (game, sound) = await _open(tester, _submit('firstSubmit', later));
    game.show(_submit('secondSubmit', later, color: 'black'));
    await _run(tester, 100);
    sound.take();
    await tester.pump(const Duration(seconds: 10));
    expect(sound.take(), isEmpty);
    await _close(tester);
  });
}

Map<String, Object?> _base(String phase) => {
  'status': 'playing',
  'phase': phase,
  'startedAt': 1000,
  'revision': 1,
  'round': 1,
  'players': {
    'a': {'uid': 'a', 'nickname': 'Ann', 'seatIndex': 0},
    'b': {'uid': 'b', 'nickname': 'Bo', 'seatIndex': 1},
  },
  'scores': {'a': 0, 'b': 0},
  'firstUid': 'a',
  'secondUid': 'b',
};

Map<String, Object?> _draw() => {
  ..._base('drawPick'),
  'draw': {
    'purpose': 'firstPlayer',
    'order': ['a', 'b'],
    'picks': <String, int>{},
    'nextPickerUid': 'a',
  },
};

Map<String, Object?> _submit(String phase, int deadline, {String? color}) => {
  ..._base(phase),
  'turnUid': phase == 'firstSubmit' ? 'a' : 'b',
  'turnDeadlineAt': deadline,
  'currentRound': {'round': 1, 'firstColor': ?color},
};

/// 실제 기기처럼 잘게 나눠 시간을 흘립니다.
Future<void> _run(WidgetTester tester, int milliseconds) async {
  for (var left = milliseconds; left > 0; left -= 50) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

Future<void> _close(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump(const Duration(seconds: 5));
  expect(tester.takeException(), isNull);
}

Future<(_Controller, _Sound)> _open(
  WidgetTester tester,
  Map<String, Object?> public,
) async {
  await tester.binding.setSurfaceSize(const Size(1366, 1024));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  final service = _Service();
  final game = _Controller(service);
  final args = ElevenSessionArgs(
    roomCode: _roomCode,
    uid: 'tablet',
    service: service,
    isController: true,
  );
  final room = _Room();
  final sound = _Sound();
  addTearDown(room.dispose);
  addTearDown(sound.dispose);
  await tester.pumpWidget(
    ChangeNotifierProvider<SoundProvider>.value(
      value: sound,
      child: ProviderScope(
        overrides: [elevenSessionProvider(args).overrideWith(() => game)],
        child: MaterialApp(
          home: ElevenTabletGame(
            roomCode: _roomCode,
            provider: room,
            service: service,
          ),
        ),
      ),
    ),
  );
  // 실제 구독처럼 연결 중이다가 첫 상태가 온다.
  game.show(public);
  await tester.pump();
  return (game, sound);
}

class _Controller extends ElevenController {
  _Controller(ElevenService service)
    : super(
        roomCode: _roomCode,
        uid: 'tablet',
        service: service,
        isController: true,
      );

  @override
  final recoverySession = GameRecoverySession()
    ..localUsable = true
    ..serverConfirmed = true;

  @override
  ElevenGameState build() => ElevenGameState.initial();

  void show(Map<String, Object?> public) => state = state.copyWith(
    loading: false,
    public: ElevenPublicSnapshot.fromValue(public),
  );

  @override
  Future<bool> sendCompletePhase(int revision) async => true;

  @override
  Future<bool> sendTimeout({required int round, required String phase}) async =>
      true;

  @override
  void reportScreenReady({required bool assetsReady}) {}
}

class _Service extends Fake implements ElevenService {}

class _Room extends GameRoomContext {
  @override
  String? get roomCode => _roomCode;
  @override
  List<GameRoomPlayer> get players => const [];
  @override
  GameRoomMetadata? get selectedGame => null;
  @override
  bool get isLeaving => false;
  @override
  Stream<bool> watchServerConnection() => const Stream.empty();
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Prefs implements SharedPreferencesAsync {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// 재생하지 않고 부른 순서만 적습니다.
class _Sound extends SoundProvider {
  _Sound() : super(service: _Silent(), preferences: _Prefs());

  final _calls = <String>[];
  List<String> preloadedSolo = const [];

  /// 지금까지 부른 것을 꺼내고 비웁니다.
  List<String> take() {
    final calls = [..._calls];
    _calls.clear();
    return calls;
  }

  @override
  Future<void> preloadEffects(
    Iterable<String> assetPaths, {
    bool solo = false,
    String? scope,
  }) async {
    if (solo) preloadedSolo = assetPaths.toList();
  }

  @override
  Future<void> playEffect(String assetPath) async => _calls.add(assetPath);

  @override
  Future<void> playSustainedEffect(String assetPath, {Duration? window}) async {
    _calls.add('tick $assetPath');
  }

  @override
  Future<void> stopSustainedEffect() async => _calls.add('tick stop');

  String? _bgm;

  @override
  Future<void> playBgm(String assetPath) async {
    _bgm = assetPath;
    _calls.add('bgm $assetPath');
  }

  @override
  Future<void> stopBgm() async {
    _bgm = null;
    _calls.add('bgm stop');
  }

  /// 실제 재생기처럼 지금 나오는 곡일 때만 멈춥니다.
  @override
  Future<void> stopBgmIfCurrent(String assetPath) async {
    if (_bgm == assetPath) await stopBgm();
  }
}

class _Silent implements SoundService {
  @override
  dynamic noSuchMethod(Invocation invocation) => invocation.isMethod
      ? Future<void>.value()
      : super.noSuchMethod(invocation);
}
