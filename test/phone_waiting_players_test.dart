import 'dart:async';

import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
// ignore: depend_on_referenced_packages
import 'package:firebase_auth_platform_interface/firebase_auth_platform_interface.dart';
// ignore: depend_on_referenced_packages
import 'package:firebase_core_platform_interface/test.dart';
import 'package:game_kit/firebase/firebase_backend.dart';
import 'package:game_kit/core/layout/app_orientation.dart';
import 'package:game_kit/localization/game_locale.dart';
import 'package:game_kit/models/game_room_context.dart';
import 'package:game_kit/template_game.dart';
import 'package:game_kit/tutorial/game_tutorial.dart';
import 'package:project00/platform/home/phone/widgets/phone_profile.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project00/platform/home/phone/widgets/phone_room_participant_list.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:game_kit/mosi_ui/mosi_game_art.dart';
import 'package:game_kit/phone/widgets/rotate_hint.dart';
import 'package:project00/platform/home/gamelist/models/game_info.dart';
import 'package:project00/platform/home/gamelist/service/game_list_service.dart';
import 'package:project00/platform/home/phone/screens/phone_room_waiting.dart';
import 'package:project00/platform/home/phone/widgets/phone_flow_transition.dart';
import 'package:project00/platform/home/phone/widgets/phone_game_info.dart';
import 'package:project00/platform/home/room/models/room_player.dart';
import 'package:project00/platform/home/room/providers/room_provider.dart';
import 'package:project00/platform/home/room/services/player_room_session_store.dart';
import 'package:project00/platform/home/room/services/room_service.dart';
import 'package:project00/platform/home/room/services/room_leave_intent.dart';
import 'package:project00/platform/theme/platform_theme.dart';
import 'package:project00/platform/theme/platform_paints.dart';
import 'package:project00/platform/theme/seasonal_theme_schedule.dart';
import 'package:project00/platform/theme/special_day_theme.dart';
import 'package:project00/platform/theme/special_day_theme_widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:project00/firebase_bootstrap.dart';

class _Rooms extends Fake implements RoomService {
  Completer<void>? leaveGate;
  Object? leaveError;
  int leaveCalls = 0;
  int gameStatusWatchCalls = 0;
  StreamController<String?>? gameStatusController;

  @override
  Stream<bool> watchServerConnection() =>
      Stream.multi((sink) => sink.add(true));
  @override
  Stream<String?> watchGameStatus(String roomCode) {
    gameStatusWatchCalls++;
    return gameStatusController?.stream ?? const Stream.empty();
  }

  @override
  Future<void> leaveRoom(String roomCode) async {
    leaveCalls++;
    await leaveGate?.future;
    final error = leaveError;
    if (error != null) throw error;
  }
}

class _Games extends Fake implements GameService {}

class _GameCatalog implements GameCatalog {
  static final game = _PhoneTestGame();

  @override
  Iterable<TemplateGame> get games => [game];

  @override
  TemplateGame? find(String id) => id == game.id ? game : null;
}

class _PhoneTestGame extends Fake implements TemplateGame {
  @override
  String get id => 'phone_test';

  @override
  int get requiredAssetVersion => 0;

  @override
  GameTutorial? get tutorial => null;

  @override
  GameTutorial? get firstPlayTutorial => tutorial;

  @override
  PhoneGameOrientation get phoneOrientation =>
      PhoneGameOrientation.portraitOnly;

  @override
  Widget buildPhoneScreen({
    required String roomCode,
    required GameRoomContext provider,
    required Future<bool> Function() onExitRoom,
  }) => const Scaffold(body: Center(child: Text('게임 화면')));
}

class _FinalCallTestGame extends _PhoneTestGame {
  @override
  String get id => 'final_call';

  @override
  PhoneGameOrientation get phoneOrientation =>
      PhoneGameOrientation.landscapeOnly;
}

class _FinalCallCatalog implements GameCatalog {
  static final game = _FinalCallTestGame();

  @override
  Iterable<TemplateGame> get games => [game];

  @override
  TemplateGame? find(String id) => id == game.id ? game : null;
}

class _ForegroundProvider extends RoomProvider {
  _ForegroundProvider({required super.service, required super.gameService});

  int _revision = 0;

  @override
  int get foregroundRefreshRevision => _revision;

  void completeForegroundRecovery() {
    _revision++;
    notifyListeners();
  }
}

RoomPlayer _player(
  int index, {
  bool connected = true,
  String role = 'player',
  String status = 'active',
}) => RoomPlayer(
  uid: 'player-$index',
  nickname: '친구$index',
  characterId: 'frog',
  isConnected: connected,
  seatIndex: index,
  role: role,
  status: status,
  penaltyAttemptCount: 0,
);
RoomProvider _provider({GameCatalog gameCatalog = const EmptyGameCatalog()}) =>
    RoomProvider(
        service: _Rooms(),
        gameService: _Games(),
        gameCatalog: gameCatalog,
      )
      ..roomCode = 'ABCDE'
      ..roomStatus = 'waiting'
      ..selectedGameId = 'holdem'
      ..selectedGame = GameInfo.fromJson({
        'id': 'holdem',
        'name': '홀덤',
        'description': '게임 설명',
        'rules': '게임 규칙',
      })
      ..selectedGameLoadStatus = RoomDataLoadStatus.loaded;

Widget _app(RoomProvider provider) => MaterialApp(
  theme: PlatformTheme.light(),
  home: PhoneRoomWaiting(
    provider: provider,
    headerForTesting: const SizedBox(height: 72),
  ),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  TestFirebaseCoreHostApi.setUp(MockFirebaseApp());
  setUpAll(() async {
    await Firebase.initializeApp();
    if (FirebaseBackend.isTest) await initializeFirebaseBackend();
  });
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    RoomLeaveIntent.resetForTesting();
    FirebaseAuthPlatform.instanceFor(
      app: FirebaseBackend.app,
      pluginConstants: {
        'APP_CURRENT_USER': [
          InternalUserInfo(
            uid: 'player-0',
            isAnonymous: true,
            isEmailVerified: false,
          ).encode(),
          <Map<Object?, Object?>>[],
        ],
      },
    );
  });

  testWidgets('시즌 테마에서도 게임 선택 안내 태블릿 전체는 검정색을 유지한다', (tester) async {
    final christmas = SpecialDayThemeData.fromMap({
      'id': 'christmas',
      'enabled': true,
      'colors': SeasonalThemeSchedule.palette['christmas'],
    });
    await tester.pumpWidget(
      SpecialDayThemeScope(
        data: christmas,
        child: MaterialApp(
          theme: PlatformTheme.light(specialDayTheme: christmas),
          home: PhoneWaitingTabletPickingHero(
            title: '게임 고르는 중…',
            message: '고르면 시작 화면으로 바뀌어요',
            games: [
              GameInfo.fromJson({'id': 'holdem', 'name': '홀덤'}),
            ],
          ),
        ),
      ),
    );
    await tester.pump();

    final frame = tester.widget<Container>(
      find.byKey(const Key('phone-waiting-tablet-frame')),
    );
    final frameDecoration = frame.decoration! as BoxDecoration;
    final screen = tester.widget<Container>(
      find.byKey(const Key('phone-waiting-tablet-screen')),
    );
    final screenDecoration = screen.decoration! as BoxDecoration;
    final shadow = frameDecoration.boxShadow!.single;

    expect(frameDecoration.color, PlatformPaints.waitingTabletFrame);
    expect(screenDecoration.color, PlatformPaints.waitingTabletScreen);
    expect(shadow.color, PlatformPaints.waitingTabletShadow);
    expect(frameDecoration.color, isNot(Color(christmas.primary!)));
    expect(screenDecoration.color, isNot(Color(christmas.primary!)));
    expect(shadow.color, isNot(Color(christmas.primary!)));
    expect(tester.takeException(), isNull);
  });

  testWidgets('참가자 요약은 빈 원 없이 입장한 사람 수만큼 얼굴만 표시한다', (tester) async {
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        theme: PlatformTheme.light(),
        home: Scaffold(
          body: PhoneWaitingParticipantSummary(
            players: [_player(0)],
            myUid: 'player-0',
          ),
        ),
      ),
    );
    await tester.pump();

    expect(
      find.byKey(const ValueKey('phone-waiting-participant-player-0')),
      findsOneWidget,
    );
    expect(find.byType(MosiFace), findsOneWidget);

    await tester.pumpWidget(
      MaterialApp(
        theme: PlatformTheme.light(),
        home: Scaffold(
          body: PhoneWaitingParticipantSummary(
            players: List.generate(8, _player),
            myUid: 'player-0',
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.byType(MosiFace), findsNWidgets(8));
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'foreground recovery reopens the waiting-room game status stream',
    (tester) async {
      final rooms = _Rooms();
      final provider =
          _ForegroundProvider(service: rooms, gameService: _Games())
            ..roomCode = 'ABCDE'
            ..roomStatus = 'waiting'
            ..selectedGameId = 'holdem'
            ..selectedGame = GameInfo.fromJson({'id': 'holdem', 'name': '홀덤'})
            ..selectedGameLoadStatus = RoomDataLoadStatus.loaded;
      addTearDown(provider.dispose);

      await tester.pumpWidget(_app(provider));
      await tester.pump();
      expect(rooms.gameStatusWatchCalls, 1);

      provider.completeForegroundRecovery();
      await tester.pump();
      expect(rooms.gameStatusWatchCalls, 2);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('그룹 나가기는 확인 팝업 뒤 진행 카드를 열고 실패 복귀 뒤 같은 요청을 재시도한다', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(() async {
      RoomLeaveIntent.resetForTesting();
      await PlayerRoomSessionStore.instance.clear();
    });
    final roomService = _Rooms()
      ..leaveGate = Completer<void>()
      ..leaveError = StateError('offline');
    final provider = RoomProvider(service: roomService, gameService: _Games())
      ..roomCode = 'ABCDE'
      ..roomStatus = 'waiting'
      ..selectedGameId = 'holdem'
      ..selectedGame = GameInfo.fromJson({
        'id': 'holdem',
        'name': '홀덤',
        'description': '게임 설명',
        'rules': '게임 규칙',
      })
      ..selectedGameLoadStatus = RoomDataLoadStatus.loaded;
    addTearDown(provider.dispose);

    await tester.pumpWidget(
      MaterialApp(
        theme: PlatformTheme.light(),
        home: PhoneRoomWaiting(provider: provider),
      ),
    );
    await tester.pump();

    // 머무르기를 고르면 아무 요청도 보내지 않습니다.
    await tester.tap(find.text('그룹 나가기'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('그룹에서 나갈까요?'), findsOneWidget);
    await tester.tap(find.byKey(const Key('platform-confirm-cancel')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('그룹에서 나갈까요?'), findsNothing);
    expect(roomService.leaveCalls, 0);

    await tester.tap(find.text('그룹 나가기'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.byKey(const Key('platform-confirm-ok')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(roomService.leaveCalls, 1);
    // 팝업이 닫히지 않고 같은 카드가 진행 카드로 바뀝니다.
    expect(
      find.byKey(const ValueKey('platform-confirm-pending')),
      findsOneWidget,
    );
    expect(find.text('그룹에서 나갈까요?'), findsNothing);
    expect(find.text('그룹에서 나가는 중이에요'), findsOneWidget);
    // 대기실 위에 두 번째 진행 카드나 전체 화면 덮개를 띄우지 않습니다.
    expect(find.byKey(const Key('phone-room-leaving')), findsNothing);
    expect(
      find.byKey(const Key('phone-room-leaving-background')),
      findsNothing,
    );

    roomService.leaveGate!.complete();
    await tester.pump(const Duration(milliseconds: 260));
    await tester.pump(const Duration(milliseconds: 260));
    expect(find.byKey(const Key('phone-room-leave-failed')), findsOneWidget);
    expect(find.text('그룹에서 나가지 못했어요'), findsOneWidget);
    expect(find.text('대기실로 돌아가기'), findsOneWidget);
    expect(find.text('다시 시도'), findsOneWidget);

    roomService
      ..leaveGate = Completer<void>()
      ..leaveError = null;
    await tester.tap(find.text('다시 시도'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(roomService.leaveCalls, 2);
    // 실패 뒤 다시 시도는 팝업이 없으므로 대기실 위에 진행 카드를 띄웁니다.
    expect(find.byKey(const Key('phone-room-leaving')), findsOneWidget);
    expect(find.text('그룹에서 나가는 중이에요'), findsOneWidget);
    roomService.leaveGate!.complete();
    await tester.pump(const Duration(milliseconds: 260));
    await tester.pump();
    expect(provider.roomCode, isNull);
    expect(find.byKey(const Key('phone-room-leave-failed')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('강퇴되면 최상단 배경 전환으로 화면을 덮은 뒤 홈으로 돌아간다', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final provider = _provider();
    addTearDown(provider.dispose);

    await tester.pumpWidget(
      MaterialApp(
        theme: PlatformTheme.light(),
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.of(context).push<void>(
                PhoneFlowRoute<void>(
                  builder: (_) => PhoneRoomWaiting(provider: provider),
                ),
              ),
              child: const Text('홈'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('홈'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    provider
      ..roomCode = null
      ..wasKicked = true
      ..notifyListeners();
    await tester.pump();
    expect(
      find.byKey(const Key('phone-room-forced-exit-overlay')),
      findsOneWidget,
    );
    expect(find.text('방에서 나왔어요'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 180));
    expect(
      find.byKey(const Key('phone-room-leaving-background')),
      findsOneWidget,
    );
    expect(find.text('그룹 나가기'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 220));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('홈'), findsOneWidget);
    expect(
      find.byKey(const Key('phone-room-forced-exit-overlay')),
      findsNothing,
    );
    expect(find.text('방에서 추방되었습니다.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('게임 중 강퇴되면 5초 안내를 표시한 뒤 같은 방에 복귀하지 않고 홈으로 간다', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final gameStatus = StreamController<String?>.broadcast();
    addTearDown(gameStatus.close);
    final roomService = _Rooms()..gameStatusController = gameStatus;
    final provider =
        RoomProvider(
            service: roomService,
            gameService: _Games(),
            gameCatalog: _GameCatalog(),
          )
          ..roomCode = 'ABCDE'
          ..roomStatus = 'playing'
          ..selectedGameId = 'phone_test'
          ..selectedGame = GameInfo.fromJson({
            'id': 'phone_test',
            'name': '테스트 게임',
          })
          ..selectedGameLoadStatus = RoomDataLoadStatus.loaded;
    addTearDown(provider.dispose);

    await tester.pumpWidget(
      MaterialApp(
        theme: PlatformTheme.light(),
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.of(context).push<void>(
                PhoneFlowRoute<void>(
                  builder: (_) => PhoneRoomWaiting(provider: provider),
                ),
              ),
              child: const Text('홈'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('홈'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    gameStatus.add('playing');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('게임 화면'), findsOneWidget);

    provider
      ..roomCode = null
      ..wasKicked = true
      ..notifyListeners();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1));
    expect(find.byKey(const Key('phone-game-kick-notice')), findsOneWidget);
    expect(find.text('게임에서 나왔어요'), findsOneWidget);
    expect(find.text('방장이 이 게임에서 내보냈어요'), findsOneWidget);
    expect(find.text('5초 뒤 자동으로 이동해요'), findsOneWidget);

    await tester.pump(const Duration(seconds: 4));
    expect(find.text('게임 화면'), findsOneWidget);
    expect(find.text('1초 뒤 자동으로 이동해요'), findsOneWidget);

    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('홈'), findsOneWidget);
    expect(find.text('게임 화면'), findsNothing);
    expect(find.byKey(const Key('phone-game-kick-notice')), findsNothing);
    expect(provider.wasKicked, isFalse);
    expect(provider.roomCode, isNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('강퇴 안내가 dispose와 종료 처리를 동시에 만나도 Overlay를 한 번만 제거한다', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final provider = _provider();
    addTearDown(provider.dispose);

    await tester.pumpWidget(
      MaterialApp(
        theme: PlatformTheme.light(),
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.of(context).push<void>(
                PhoneFlowRoute<void>(
                  builder: (_) => PhoneRoomWaiting(provider: provider),
                ),
              ),
              child: const Text('홈'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('홈'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    provider
      ..roomCode = null
      ..wasKicked = true
      ..notifyListeners();
    await tester.pump();
    expect(
      find.byKey(const Key('phone-room-forced-exit-overlay')),
      findsOneWidget,
    );

    // 라우트 dispose가 먼저 Overlay를 제거해도, 진행 중인 종료 작업의 finally가
    // 같은 엔트리를 다시 제거하지 않아야 합니다.
    await tester.pumpWidget(const MaterialApp(home: Text('홈')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.takeException(), isNull);
  });

  for (final gameId in ['liars_poker', 'final_call', 'mafia', 'holdem']) {
    testWidgets('$gameId 자리 배치 대기는 테이블 면 색을 공유하고 자리 찾기·상단 프로필을 숨긴다', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final provider =
          _provider(
              gameCatalog: gameId == 'final_call'
                  ? _FinalCallCatalog()
                  : const EmptyGameCatalog(),
            )
            ..roomStatus = 'seating'
            ..selectedGameId = gameId
            ..selectedGame = GameInfo.fromJson({'id': gameId, 'name': gameId});
      await tester.pumpWidget(
        MaterialApp(
          theme: PlatformTheme.light(),
          home: PhoneRoomWaiting(provider: provider),
        ),
      );
      await tester.pump();
      if (gameId == 'final_call') {
        expect(find.byType(PhoneRotateLandscapeHint), findsOneWidget);
        expect(
          find.byKey(const Key('phone-seating-portrait-content')),
          findsNothing,
        );
        await tester.pump(const Duration(milliseconds: 2400));
      }
      expect(
        tester
            .widget<PhoneBackgroundWipe>(find.byType(PhoneBackgroundWipe))
            .color,
        MosiSeatTheme.of(gameId).table,
      );
      expect(
        tester.widget<Scaffold>(find.byType(Scaffold)).backgroundColor,
        Colors.transparent,
      );
      expect(find.text('태블릿에서 내 자리 찾기'), findsNothing);
      expect(find.byType(PhoneProfile), findsNothing);
      expect(find.text('그룹 나가기'), findsOneWidget);
      expect(find.text('ABCDE'), findsOneWidget);
      final roomCodeBadge = tester.widget<AnimatedContainer>(
        find.byKey(const ValueKey('phone-room-code-badge')),
      );
      expect((roomCodeBadge.decoration! as BoxDecoration).boxShadow, isNull);
      expect(find.byType(MosiFace), findsOneWidget);
      expect(find.textContaining('방장이 완료를 누르면 시작해요'), findsNothing);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      provider.dispose();
    });
  }

  testWidgets('파이널콜 자리 배치는 회전 안내 뒤 낮은 가로 화면에 모두 들어온다', (tester) async {
    tester.view.physicalSize = const Size(568, 320);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final provider = _provider(gameCatalog: _FinalCallCatalog())
      ..roomStatus = 'seating'
      ..selectedGameId = 'final_call'
      ..selectedGame = GameInfo.fromJson({'id': 'final_call', 'name': '파이널 콜'});
    addTearDown(provider.dispose);

    await tester.pumpWidget(_app(provider));
    await tester.pump();

    expect(find.byKey(const Key('phone-seating-rotate-hint')), findsOneWidget);
    expect(find.byType(PhoneRotateLandscapeHint), findsOneWidget);
    expect(
      find.byKey(const Key('phone-seating-landscape-content')),
      findsNothing,
    );

    await tester.pump(const Duration(milliseconds: 2400));
    await tester.pump(const Duration(milliseconds: 400));

    final content = find.byKey(const Key('phone-seating-landscape-content'));
    expect(content, findsOneWidget);
    expect(find.byType(PhoneRotateLandscapeHint), findsNothing);
    expect(find.bySemanticsLabel('태블릿에서 자리를 맞추고 있어요'), findsOneWidget);
    expect(find.byType(MosiFace), findsOneWidget);
    expect(tester.getTopLeft(content).dy, greaterThanOrEqualTo(0));
    expect(tester.getBottomRight(content).dy, lessThanOrEqualTo(320));
    expect(tester.takeException(), isNull);
  });

  testWidgets('게임 소개에서 자리 배치로 갈 때 같은 배경 레이어가 테이블색을 대각선으로 덮는다', (tester) async {
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final provider = _provider();
    addTearDown(provider.dispose);

    await tester.pumpWidget(_app(provider));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    final background = find.byType(PhoneBackgroundWipe);
    final backgroundElement = tester.element(background);

    provider.roomStatus = 'seating';
    provider.notifyListeners();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(tester.element(background), same(backgroundElement));
    expect(
      tester.widget<PhoneBackgroundWipe>(background).color,
      MosiSeatTheme.holdem.table,
    );
    expect(
      tester
          .widget<ColoredBox>(
            find.byKey(const Key('phone-background-wipe-base')),
          )
          .color,
      MosiGameArt.holdem.shelfTheme.ground,
    );
    final reveal = tester.widget<PhoneBackgroundReveal>(
      find.byKey(const Key('phone-background-wipe-reveal')),
    );
    expect(reveal.direction, PhoneBackgroundWipeDirection.topRightToBottomLeft);
    expect(reveal.color, MosiSeatTheme.holdem.table);
    expect(reveal.progress, inExclusiveRange(0, 1));
    expect(
      tester.widget<Scaffold>(find.byType(Scaffold)).backgroundColor,
      Colors.transparent,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('참여자 목록은 내 줄에만 나 표시를 붙인다', (tester) async {
    RoomPlayer player(String uid, String name) => RoomPlayer(
      uid: uid,
      nickname: name,
      characterId: 'frog',
      isConnected: true,
      seatIndex: 0,
      role: 'player',
      status: 'active',
      penaltyAttemptCount: 0,
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PhoneRoomParticipantList(
            players: [player('me', '나의닉'), player('other', '친구')],
            myUid: 'me',
          ),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    final badge = find.byKey(const Key('participant-me-badge'));
    final avatar = find.byKey(const ValueKey('participant-avatar-me'));
    expect(badge, findsOneWidget);
    final avatarRect = tester.getRect(avatar);
    final badgeRect = tester.getRect(badge);
    expect(badgeRect.center.dx, greaterThan(avatarRect.center.dx));
    expect(badgeRect.center.dy, greaterThan(avatarRect.center.dy));
    expect(badgeRect.left, lessThan(avatarRect.right));
    expect(badgeRect.top, lessThan(avatarRect.bottom));
    expect(badgeRect.width, lessThan(avatarRect.width));
    expect(badgeRect.height, lessThan(avatarRect.height));
    expect(tester.takeException(), isNull);
  });

  testWidgets('태블릿에서 시작한 뒤에는 게임 규칙 대신 곧 시작한다는 안내를 보여 준다', (tester) async {
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final provider = _provider()..roomStatus = 'seating';
    await tester.pumpWidget(
      MaterialApp(
        theme: PlatformTheme.light(),
        home: PhoneRoomWaiting(provider: provider),
      ),
    );
    await tester.pump();
    expect(find.bySemanticsLabel('태블릿에서 자리를 맞추고 있어요'), findsOneWidget);

    provider
      ..roomStatus = 'playing'
      ..notifyListeners();
    await tester.pump();
    expect(find.bySemanticsLabel('곧 게임이 시작해요'), findsOneWidget);
    expect(find.text('게임 규칙'), findsNothing);
    expect(find.text('그룹 나가기'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    provider.dispose();
  });

  testWidgets('선택 전후 대기실에서 상단 프로필만 제거하고 방 코드·나가기를 유지한다', (tester) async {
    final provider = _provider()
      ..groupGamesLoadStatus = RoomDataLoadStatus.loaded;
    await tester.pumpWidget(
      MaterialApp(
        theme: PlatformTheme.light(),
        home: PhoneRoomWaiting(provider: provider),
      ),
    );
    await tester.pump();
    expect(find.byType(PhoneProfile), findsNothing);
    expect(find.text('ABCDE'), findsOneWidget);
    provider
      ..selectedGameId = null
      ..selectedGame = null;
    provider.notifyListeners();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(PhoneProfile), findsNothing);
    expect(find.text('그룹 나가기'), findsOneWidget);
    expect(find.text('ABCDE'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    provider.dispose();
  });

  testWidgets('그룹 게임 표지를 누르면 시트가 넓어지며 설명이 열리고 닫기로 돌아온다', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final provider = _provider();
    final game = GameInfo.fromJson({
      'id': 'holdem',
      'name': '홀덤',
      'description': '게임 설명',
      'rules': '게임 규칙',
      'minPlayers': 2,
      'maxPlayers': 8,
      'playTime': 20,
    });
    provider
      ..selectedGame = null
      ..selectedGameId = null
      ..selectedGameLoadStatus = RoomDataLoadStatus.idle
      ..groupGames = [game]
      ..groupGamesLoadStatus = RoomDataLoadStatus.loaded;
    await tester.pumpWidget(_app(provider));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    await tester.tap(find.byKey(const ValueKey('waiting-game-tile-holdem')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(PhoneGameInfoPanel), findsOneWidget);
    expect(find.byKey(const Key('phone-game-info-name')), findsOneWidget);
    expect(find.byKey(const Key('phone-game-info-fit')), findsOneWidget);
    expect(find.byKey(const Key('phone-game-info-how-to')), findsOneWidget);
    expect(find.byType(PhoneWaitingTabletPickingHero), findsOneWidget);
    // 위 그림은 접혀 시트가 넓어집니다.
    final heroAlign = tester.widget<Align>(
      find
          .ancestor(
            of: find.byType(PhoneWaitingTabletPickingHero),
            matching: find.byType(Align),
          )
          .first,
    );
    expect(heroAlign.heightFactor, 0);

    await tester.tap(find.byKey(const Key('phone-game-info-close')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(PhoneGameInfoPanel), findsNothing);
    expect(
      find.byKey(const ValueKey('waiting-game-tile-holdem')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    provider.dispose();
  });

  testWidgets('대기→소개는 헤더를 유지하며 배경과 본문을 점진적으로 바꾼다', (tester) async {
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final provider = _provider();
    final game = provider.selectedGame!;
    provider
      ..selectedGame = null
      ..selectedGameId = null
      ..selectedGameLoadStatus = RoomDataLoadStatus.idle
      ..groupGames = [game]
      ..groupGamesLoadStatus = RoomDataLoadStatus.loaded;
    await tester.pumpWidget(_app(provider));
    // 대기 안내 점은 계속 움직이므로 전환 시간만 진행합니다.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    final header = find.byWidgetPredicate(
      (widget) => widget is SizedBox && widget.height == 72,
    );
    final headerElement = tester.element(header);
    final headerBounds = tester.getRect(header);
    expect(
      tester
          .widget<PhoneBackgroundWipe>(find.byType(PhoneBackgroundWipe))
          .color,
      MosiColors.violet,
    );
    provider
      ..selectedGameId = 'holdem'
      ..selectedGameLoadStatus = RoomDataLoadStatus.loading;
    provider.notifyListeners();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byKey(const ValueKey('phone-group-waiting')), findsOneWidget);
    expect(
      find.byKey(const ValueKey('phone-game-details-holdem')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('phone-game-loading-holdem')),
      findsNothing,
    );
    expect(
      tester
          .widget<PhoneBackgroundWipe>(find.byType(PhoneBackgroundWipe))
          .color,
      MosiGameArt.holdem.shelfTheme.ground,
    );
    expect(
      tester
          .widget<ColoredBox>(
            find.byKey(const Key('phone-background-wipe-base')),
          )
          .color,
      MosiColors.violet,
    );
    final reveal = tester.widget<PhoneBackgroundReveal>(
      find.byKey(const Key('phone-background-wipe-reveal')),
    );
    expect(reveal.direction, PhoneBackgroundWipeDirection.topRightToBottomLeft);
    expect(reveal.color, MosiGameArt.holdem.shelfTheme.ground);
    expect(reveal.progress, inExclusiveRange(0, 1));
    expect(tester.element(header), same(headerElement));
    expect(tester.getRect(header), headerBounds);
    final enteringFade = find
        .ancestor(
          of: find.byKey(const ValueKey('phone-selected-game')),
          matching: find.byType(FadeTransition),
        )
        .first;
    expect(
      tester.widget<FadeTransition>(enteringFade).opacity.value,
      inExclusiveRange(0, 1),
    );
    provider.selectedGame = game;
    provider.selectedGameLoadStatus = RoomDataLoadStatus.loaded;
    provider.notifyListeners();
    // 대기 안내 점은 계속 움직이므로 전환 시간만 진행합니다.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byKey(const ValueKey('phone-group-waiting')), findsNothing);
    expect(
      tester
          .widget<PhoneBackgroundWipe>(find.byType(PhoneBackgroundWipe))
          .color,
      MosiGameArt.holdem.shelfTheme.ground,
    );
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    provider.dispose();
  });

  testWidgets('늦게 받은 설명과 빠른 선택 해제도 부드럽게 바뀌며 지난 내용이 남지 않는다', (tester) async {
    final provider = _provider()
      ..selectedGame = null
      ..selectedGameLoadStatus = RoomDataLoadStatus.loading;
    await tester.pumpWidget(_app(provider));
    await tester.pump();
    expect(
      find.byKey(const ValueKey('phone-game-loading-holdem')),
      findsOneWidget,
    );
    provider
      ..selectedGame = GameInfo.fromJson({
        'id': 'holdem',
        'name': '홀덤',
        'rules': '규칙',
      })
      ..selectedGameLoadStatus = RoomDataLoadStatus.loaded;
    provider.notifyListeners();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(
      find.byKey(const ValueKey('phone-game-loading-holdem')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('phone-game-details-holdem')),
      findsOneWidget,
    );
    provider
      ..selectedGameId = 'mafia'
      ..selectedGame = GameInfo.fromJson({'id': 'mafia', 'name': '마피아'});
    provider.notifyListeners();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    provider
      ..selectedGameId = null
      ..selectedGame = null
      ..groupGamesLoadStatus = RoomDataLoadStatus.loaded;
    provider.notifyListeners();
    // 대기 안내 점은 계속 움직이므로 전환 시간만 진행합니다.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byKey(const ValueKey('phone-group-waiting')), findsOneWidget);
    expect(
      find.byKey(const ValueKey('phone-game-details-holdem')),
      findsNothing,
    );
    expect(
      find.byKey(const ValueKey('phone-game-details-mafia')),
      findsNothing,
    );
    expect(find.byKey(const Key('waiting-players-bar')), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    provider.dispose();
  });

  testWidgets('선택 게임 이름·시간·인원은 모든 언어와 휴대폰 폭에서 크게 한 줄로 보인다', (tester) async {
    final previousLocale = GameLocale.current;
    addTearDown(() => GameLocale.current = previousLocale);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    const cases = [
      (Locale('ko'), Size(320, 700)),
      (Locale('en'), Size(390, 844)),
      (
        Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hans'),
        Size(320, 700),
      ),
      (
        Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant'),
        Size(390, 844),
      ),
    ];

    for (final (locale, size) in cases) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      GameLocale.current = locale;
      final provider = _provider()
        ..selectedGameId = 'russian_roulette'
        ..selectedGame = GameInfo.fromJson({
          'id': 'russian_roulette',
          'name': '러시안 룰렛',
          'localizedNames': {
            'en': 'Russian Roulette',
            'zh-Hans': '俄罗斯轮盘生存游戏',
            'zh-Hant': '俄羅斯輪盤生存遊戲',
          },
          'description': '총의 방향을 바꾸며 마지막 생존자를 가리는 게임입니다.',
          'localizedDescriptions': {
            'en': 'Change the direction and become the final survivor.',
            'zh-Hans': '改变枪口方向，成为最后的生存者。',
            'zh-Hant': '改變槍口方向，成為最後的生存者。',
          },
          'minPlayers': 2,
          'maxPlayers': 8,
          'playTime': 5,
        });
      await tester.pumpWidget(
        MaterialApp(
          locale: locale,
          theme: PlatformTheme.light(),
          home: PhoneRoomWaiting(
            provider: provider,
            headerForTesting: const SizedBox(height: 72),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      final summary = find.byKey(const ValueKey('selected-game-summary'));
      final name = tester.widget<Text>(
        find.byKey(const ValueKey('selected-game-name')),
      );
      final description = tester.widget<MosiBalancedText>(
        find.byKey(const ValueKey('selected-game-description')),
      );
      expect(summary, findsOneWidget);
      expect(name.maxLines, 1);
      expect(name.softWrap, isFalse);
      expect(name.style?.fontSize, 36);
      expect(description.style?.fontSize, 22);
      expect(description.style?.fontWeight, FontWeight.w500);
      expect(description.maxLines, 3);
      expect(
        find.byKey(const ValueKey('phone-game-detail-tutorial')),
        findsNothing,
      );
      for (final key in const [
        ValueKey('selected-game-time'),
        ValueKey('selected-game-player-count'),
      ]) {
        final metric = find.byKey(key);
        expect(metric, findsOneWidget);
        expect(
          tester
              .widget<Text>(
                find.descendant(of: metric, matching: find.byType(Text)),
              )
              .style
              ?.fontSize,
          20,
        );
      }
      expect(find.byIcon(Icons.access_time_rounded), findsOneWidget);
      expect(find.byIcon(Icons.group_rounded), findsOneWidget);
      expect(
        tester.getRect(find.byKey(const ValueKey('selected-game-name'))).right,
        lessThanOrEqualTo(tester.getRect(summary).right),
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      provider.dispose();
    }
  });

  testWidgets('동작 줄이기 설정에서는 선택 전환을 즉시 완료한다', (tester) async {
    final provider = _provider();
    final game = provider.selectedGame;
    provider
      ..selectedGameId = null
      ..selectedGame = null
      ..groupGamesLoadStatus = RoomDataLoadStatus.loaded;
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: PhoneRoomWaiting(
            provider: provider,
            headerForTesting: const SizedBox(height: 72),
          ),
        ),
      ),
    );
    // 대기 안내 점은 계속 움직이므로 전환 시간만 진행합니다.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    provider
      ..selectedGameId = 'holdem'
      ..selectedGame = game;
    provider.notifyListeners();
    await tester.pump();
    await tester.pump();
    expect(find.byKey(const ValueKey('phone-group-waiting')), findsNothing);
    expect(
      find.byKey(const ValueKey('phone-game-details-holdem')),
      findsOneWidget,
    );
    expect(
      tester
          .widget<PhoneBackgroundWipe>(find.byType(PhoneBackgroundWipe))
          .color,
      MosiGameArt.holdem.shelfTheme.ground,
    );
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    provider.dispose();
  });

  testWidgets('선택된 게임 하단은 실제 참가자 입장·퇴장·재연결 상태를 반영한다', (tester) async {
    final provider = _provider()
      ..players = [
        _player(0),
        _player(1, connected: false),
        _player(2, role: 'spectator'),
        _player(3, status: 'left'),
      ];
    await tester.pumpWidget(_app(provider));
    await tester.pump();
    expect(find.text('곧 시작합니다'), findsNothing);
    expect(find.text('함께하는 사람 2', findRichText: true), findsOneWidget);
    expect(find.text('1명 재연결 중'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('waiting-player-player-0')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('waiting-player-player-2')), findsNothing);
    provider.players = [_player(1), _player(4), _player(5)];
    provider.notifyListeners();
    await tester.pump();
    expect(find.text('함께하는 사람 3', findRichText: true), findsOneWidget);
    expect(find.text('1명 재연결 중'), findsNothing);
    expect(find.byKey(const ValueKey('waiting-player-player-0')), findsNothing);
    expect(
      find.byKey(const ValueKey('waiting-player-player-5')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    provider.dispose();
  });
  testWidgets('좁은 휴대폰에서도 목록을 가로 스크롤해 마지막 참가자를 볼 수 있다', (tester) async {
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final provider = _provider()..players = List.generate(12, _player);
    await tester.pumpWidget(_app(provider));
    await tester.pump();
    final footer = find.byKey(const Key('waiting-players-bar'));
    final before = tester.getRect(footer);
    await tester.drag(
      find.byKey(const Key('waiting-players-scroll')),
      const Offset(-800, 0),
    );
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('waiting-player-player-11')).hitTestable(),
      findsOneWidget,
    );
    expect(tester.getRect(footer), before);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    provider.dispose();
  });

  testWidgets('phone player marker follows the selected game theme', (
    tester,
  ) async {
    final provider = _provider()..players = [_player(0)];
    await tester.pumpWidget(_app(provider));
    await tester.pump();

    MosiPill marker() => tester.widget<MosiPill>(
      find.byKey(const Key('waiting-player-me-badge')),
    );
    expect(marker().background, MosiGameArt.holdem.shelfTheme.btnBg);
    expect(marker().color, MosiGameArt.holdem.shelfTheme.btnFg);
    final avatarRect = tester.getRect(
      find.byKey(const ValueKey('waiting-player-avatar-player-0')),
    );
    final markerRect = tester.getRect(
      find.byKey(const Key('waiting-player-me-badge')),
    );
    expect(markerRect.center.dx, greaterThan(avatarRect.center.dx));
    expect(markerRect.center.dy, greaterThan(avatarRect.center.dy));
    expect(markerRect.left, lessThan(avatarRect.right));
    expect(markerRect.top, lessThan(avatarRect.bottom));

    provider
      ..selectedGameId = 'mafia'
      ..selectedGame = GameInfo.fromJson({'id': 'mafia', 'name': 'mafia'});
    provider.notifyListeners();
    await tester.pump();
    expect(marker().background, MosiGameArt.mafia.shelfTheme.btnBg);
    expect(marker().color, MosiGameArt.mafia.shelfTheme.btnFg);
    await tester.pumpWidget(const SizedBox.shrink());
    provider.dispose();
  });
}
