// 일레븐 태블릿 결과 화면의 HOME·설정 '게임 종료'가 서버 종료를 확정한 뒤
// 게임 화면을 닫고 방으로 돌아가는지 확인합니다(#344).
//
// 예전에는 끝난 게임이면 서버 호출 없이 `maybePop()`만 해서 휴대폰은 결과
// 화면에 남고, 태블릿도 위에 쌓인 라우트 때문에 게임 화면에 갇혔습니다.
import 'dart:async';

// ignore: depend_on_referenced_packages
import 'package:firebase_auth_platform_interface/firebase_auth_platform_interface.dart';
// ignore: depend_on_referenced_packages
import 'package:firebase_core_platform_interface/test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_eleven/shared/models/game_state.dart';
import 'package:game_eleven/shared/providers/game_controller.dart';
import 'package:game_eleven/shared/providers/session_provider.dart';
import 'package:game_eleven/shared/services/game_service.dart';
import 'package:game_eleven/shared/services/public_state_mapper.dart';
import 'package:game_eleven/tablet/tablet_board.dart';
import 'package:game_eleven/tablet/widgets/noir_board.dart';
import 'package:game_kit/firebase/firebase_backend.dart';
import 'package:game_kit/models/game_room_context.dart';
import 'package:game_kit/recovery/models/game_recovery_context.dart';
import 'package:game_kit/sound/providers/sound_provider.dart';
import 'package:game_kit/sound/services/sound_service.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/firebase_test_bootstrap.dart';

const _roomCode = 'ELVNX';
const _lobbyLabel = 'room lobby';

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

  for (final reason in ['winner', 'draw']) {
    testWidgets('result HOME ends on the server then returns, $reason', (
      tester,
    ) async {
      final game = await _openGame(tester, finishReason: reason);
      _board(tester).onHome();
      await tester.pump();
      expect(game.endCalls, 1);
      await tester.pumpAndSettle();
      expect(find.text(_lobbyLabel), findsOneWidget);
      expect(find.byType(ElevenTabletGame), findsNothing);
      await _dispose(tester);
    });
  }

  testWidgets('result HOME stays on the result when the server end fails', (
    tester,
  ) async {
    final game = await _openGame(tester, endSucceeds: false);
    _board(tester).onHome();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(game.endCalls, 1);
    expect(find.byType(ElevenTabletGame), findsOneWidget);

    // 실패 뒤 다시 누르면 다시 보냅니다(잠김 없음).
    game.endSucceeds = true;
    _board(tester).onHome();
    await tester.pump();
    expect(game.endCalls, 2);
    await tester.pumpAndSettle();
    expect(find.byType(ElevenTabletGame), findsNothing);
    await _dispose(tester);
  });

  testWidgets('settings end game on a finished result also returns', (
    tester,
  ) async {
    final game = await _openGame(tester);
    await tester.tap(find.text('메뉴'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('설정'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('게임 끝내기'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('끝내기'));
    await tester.pump();
    expect(game.endCalls, 1);
    await tester.pumpAndSettle();
    expect(find.text(_lobbyLabel), findsOneWidget);
    expect(find.byType(ElevenTabletGame), findsNothing);
    await _dispose(tester);
  });
}

ElevenTabletBoardView _board(WidgetTester tester) =>
    tester.widget<ElevenTabletBoardView>(find.byType(ElevenTabletBoardView));

Future<void> _dispose(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump(const Duration(seconds: 5));
  expect(tester.takeException(), isNull);
}

Future<_Controller> _openGame(
  WidgetTester tester, {
  String finishReason = 'winner',
  bool endSucceeds = true,
}) async {
  // 상판 캐릭터는 계속 숨 쉬므로 pumpAndSettle이 끝나도록 동작 줄이기로 연다.
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  await tester.binding.setSurfaceSize(const Size(1366, 1024));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  final service = _Service();
  final game = _Controller(service, finishReason: finishReason)
    ..endSucceeds = endSucceeds;
  final args = ElevenSessionArgs(
    roomCode: _roomCode,
    uid: 'tablet',
    service: service,
    isController: true,
  );
  final room = _Room();
  final sound = SoundProvider(service: _Sound(), preferences: _Prefs());
  addTearDown(room.dispose);
  addTearDown(sound.dispose);
  await tester.pumpWidget(
    ChangeNotifierProvider<SoundProvider>.value(
      value: sound,
      child: ProviderScope(
        overrides: [elevenSessionProvider(args).overrideWith(() => game)],
        child: MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: TextButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => ElevenTabletGame(
                        roomCode: _roomCode,
                        provider: room,
                        service: service,
                      ),
                    ),
                  ),
                  child: const Text(_lobbyLabel),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text(_lobbyLabel));
  await tester.pumpAndSettle(const Duration(milliseconds: 100));
  expect(find.byType(ElevenTabletGame), findsOneWidget);
  return game;
}

class _Controller extends ElevenController {
  _Controller(ElevenService service, {required this.finishReason})
    : super(
        roomCode: _roomCode,
        uid: 'tablet',
        service: service,
        isController: true,
      );

  final String finishReason;
  bool endSucceeds = true;
  int endCalls = 0;

  @override
  final recoverySession = GameRecoverySession()
    ..localUsable = true
    ..serverConfirmed = true;

  @override
  ElevenGameState build() => ElevenGameState.initial().copyWith(
    loading: false,
    public: ElevenPublicSnapshot.fromValue({
      'status': 'finished',
      'phase': 'finished',
      'startedAt': 1000,
      'revision': 5,
      'round': 11,
      'players': {
        'a': {'uid': 'a', 'nickname': 'Ann', 'seatIndex': 0},
        'b': {'uid': 'b', 'nickname': 'Bo', 'seatIndex': 1},
      },
      'scores': finishReason == 'draw' ? {'a': 5, 'b': 5} : {'a': 6, 'b': 4},
      'firstUid': 'a',
      'secondUid': 'b',
      if (finishReason == 'winner') 'winnerUid': 'a',
      'finishReason': finishReason,
      'finishDetail': 'allRounds',
    }),
  );

  @override
  Future<bool> endGame() async {
    endCalls++;
    // 실제 서버처럼 성공하면 수동 종료로 바뀐 상태가 내려옵니다.
    if (endSucceeds) {
      state = state.copyWith(
        public: ElevenPublicSnapshot.fromValue({
          'status': 'finished',
          'phase': 'finished',
          'revision': 6,
          'round': 11,
          'players': {
            'a': {'uid': 'a', 'nickname': 'Ann', 'seatIndex': 0},
            'b': {'uid': 'b', 'nickname': 'Bo', 'seatIndex': 1},
          },
          'finishReason': 'manual',
        }),
      );
    }
    return endSucceeds;
  }

  @override
  Future<bool> restartGame() async => false;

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

/// 효과음·배경음악 명령을 모두 아무 일 없이 끝냅니다(전부 `Future<void>`).
class _Sound implements SoundService {
  @override
  dynamic noSuchMethod(Invocation invocation) => invocation.isMethod
      ? Future<void>.value()
      : super.noSuchMethod(invocation);
}
