import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:game_kit/phone/widgets/rotate_hint.dart';
import 'package:project00/platform/home/gamelist/models/game_info.dart';
import 'package:project00/platform/home/gamelist/service/game_list_service.dart';
import 'package:project00/platform/home/phone/screens/phone_room_waiting.dart';
import 'package:project00/platform/home/newgui/common/lobby_strings.dart';
import 'package:project00/platform/home/phone/widgets/phone_flow_transition.dart';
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
      ..selectedGameId = 'yut'
      ..selectedGame = GameInfo.fromJson({
        'id': 'yut',
        'name': '윷놀이',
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

// 실제 글꼴로 그려야 글자 폭이 기기와 같아집니다. 테스트 기본 글꼴은 모든 글자가
// 정사각형이라 영어 문구가 실제보다 두 배 가까이 넓게 잡힙니다.
Future<void> _loadFonts() async {
  final manifest =
      json.decode(await rootBundle.loadString('FontManifest.json')) as List;
  for (final entry in manifest.cast<Map<String, dynamic>>()) {
    final loader = FontLoader(entry['family'] as String);
    for (final font in (entry['fonts'] as List).cast<Map<String, dynamic>>()) {
      loader.addFont(rootBundle.load(font['asset'] as String));
    }
    await loader.load();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  TestFirebaseCoreHostApi.setUp(MockFirebaseApp());
  setUpAll(() async {
    await _loadFonts();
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
              GameInfo.fromJson({'id': 'yut', 'name': '윷놀이'}),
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
            ..selectedGameId = 'yut'
            ..selectedGame = GameInfo.fromJson({'id': 'yut', 'name': '윷놀이'})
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
      ..selectedGameId = 'yut'
      ..selectedGame = GameInfo.fromJson({
        'id': 'yut',
        'name': '윷놀이',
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
    await tester.tap(find.byKey(const ValueKey('phone-room-leave')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('그룹에서 나갈까요?'), findsOneWidget);
    await tester.tap(find.byKey(const Key('platform-confirm-cancel')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('그룹에서 나갈까요?'), findsNothing);
    expect(roomService.leaveCalls, 0);

    await tester.tap(find.byKey(const ValueKey('phone-room-leave')));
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
    expect(find.byKey(const ValueKey('phone-room-leave')), findsOneWidget);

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
    // 실제 홈처럼 종료 안내를 받을 Scaffold를 둡니다.
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: Text('홈'))));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.takeException(), isNull);
  });

  for (final gameId in ['liars_poker', 'final_call', 'eleven', 'yut']) {
    testWidgets('$gameId 자리 배치 대기는 새 로비 화면으로 게임·참여자를 보여 준다', (tester) async {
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
        find.byKey(const ValueKey('new-gui-phone-room-seat')),
        findsOneWidget,
      );
      expect(find.byType(PhoneBackgroundWipe), findsNothing);
      expect(find.text(PhoneLobbyText.seatTitle), findsOneWidget);
      expect(find.text(PhoneLobbyText.findMe), findsOneWidget);
      expect(find.byKey(const ValueKey('phone-find-seat')), findsOneWidget);
      expect(find.byKey(const ValueKey('phone-room-leave')), findsOneWidget);
      expect(find.text('ABCDE'), findsOneWidget);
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
    expect(find.text(PhoneLobbyText.seatTitle), findsOneWidget);
    expect(find.byKey(const ValueKey('phone-find-seat')), findsOneWidget);
    expect(tester.getTopLeft(content).dy, greaterThanOrEqualTo(0));
    expect(tester.getBottomRight(content).dy, lessThanOrEqualTo(320));
    expect(tester.takeException(), isNull);
  });

  testWidgets('고른 게임 대기에서 자리 배치로 가면 같은 화면이 이어져 자리 화면으로 바뀐다', (tester) async {
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final provider = _provider();
    addTearDown(provider.dispose);

    await tester.pumpWidget(_app(provider));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    // 대기 화면은 시즌 장면·배경 전환 없이 짙은 바탕을 스스로 그립니다.
    expect(
      find.byKey(const ValueKey('new-gui-phone-room-wait')),
      findsOneWidget,
    );
    expect(find.byType(PhoneBackgroundWipe), findsNothing);

    provider.roomStatus = 'seating';
    provider.notifyListeners();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.byKey(const ValueKey('new-gui-phone-room-wait')), findsNothing);
    expect(
      find.byKey(const ValueKey('new-gui-phone-room-seat')),
      findsOneWidget,
    );
    expect(find.byType(PhoneBackgroundWipe), findsNothing);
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
    expect(find.text(PhoneLobbyText.seatTitle), findsOneWidget);

    provider
      ..roomStatus = 'playing'
      ..notifyListeners();
    await tester.pump();
    expect(find.text(PhoneLobbyText.startTitle), findsOneWidget);
    expect(find.text('게임 규칙'), findsNothing);
    expect(find.byKey(const ValueKey('phone-room-leave')), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    provider.dispose();
  });

  testWidgets('선택 전후 대기실은 방 코드와 나가기를 유지한다', (tester) async {
    final provider = _provider()
      ..groupGamesLoadStatus = RoomDataLoadStatus.loaded;
    await tester.pumpWidget(
      MaterialApp(
        theme: PlatformTheme.light(),
        home: PhoneRoomWaiting(provider: provider),
      ),
    );
    await tester.pump();
    expect(find.text('ABCDE'), findsOneWidget);
    expect(find.byKey(const ValueKey('phone-room-leave')), findsOneWidget);
    provider
      ..selectedGameId = null
      ..selectedGame = null;
    provider.notifyListeners();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byKey(const ValueKey('phone-room-leave')), findsOneWidget);
    expect(find.text('ABCDE'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    provider.dispose();
  });

  testWidgets('게임을 고르기 전에는 태블릿이 고르는 중이라는 안내를 보여 준다', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final provider = _provider()
      ..selectedGame = null
      ..selectedGameId = null
      ..selectedGameLoadStatus = RoomDataLoadStatus.idle
      ..groupGamesLoadStatus = RoomDataLoadStatus.loaded;
    await tester.pumpWidget(_app(provider));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.byKey(const ValueKey('phone-group-waiting')), findsOneWidget);
    expect(find.text('태블릿에서 게임을 고르고 있어요'), findsOneWidget);
    expect(find.byKey(const ValueKey('phone-selected-game')), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    provider.dispose();
  });

  testWidgets('선택과 해제에 따라 대기 화면이 바뀌고 지난 게임이 남지 않는다', (tester) async {
    final provider = _provider()
      ..selectedGame = null
      ..selectedGameLoadStatus = RoomDataLoadStatus.loading;
    await tester.pumpWidget(_app(provider));
    await tester.pump();
    expect(
      find.byKey(const ValueKey('phone-game-loading-yut')),
      findsOneWidget,
    );

    provider
      ..selectedGame = GameInfo.fromJson({
        'id': 'yut',
        'name': '윷놀이',
        'rules': '규칙',
      })
      ..selectedGameLoadStatus = RoomDataLoadStatus.loaded;
    provider.notifyListeners();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(
      find.byKey(const ValueKey('phone-game-details-yut')),
      findsOneWidget,
    );
    expect(find.text('윷놀이'), findsOneWidget);

    provider
      ..selectedGameId = 'eleven'
      ..selectedGame = GameInfo.fromJson({'id': 'eleven', 'name': '일레븐'});
    provider.notifyListeners();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(
      find.byKey(const ValueKey('phone-game-details-eleven')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('phone-game-details-yut')), findsNothing);

    provider
      ..selectedGameId = null
      ..selectedGame = null
      ..groupGamesLoadStatus = RoomDataLoadStatus.loaded;
    provider.notifyListeners();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byKey(const ValueKey('phone-group-waiting')), findsOneWidget);
    expect(
      find.byKey(const ValueKey('phone-game-details-eleven')),
      findsNothing,
    );
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    provider.dispose();
  });

  testWidgets('고른 게임의 이름·인원·시간은 모든 언어와 좁은 휴대폰에서 넘치지 않는다', (tester) async {
    // 중간에 실패해도 다음 테스트가 다른 언어·크기로 시작하지 않게 되돌립니다.
    addTearDown(() {
      GameLocale.current = const Locale('ko');
      tester.view.reset();
    });
    for (final locale in const <Locale>[
      Locale('ko'),
      Locale('en'),
      Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hans'),
      Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant'),
    ]) {
      for (final width in const <double>[320, 390, 430]) {
        tester.view.physicalSize = Size(width, 844);
        tester.view.devicePixelRatio = 1;
        GameLocale.current = locale;
        final provider = _provider()
          ..selectedGame = GameInfo.fromJson({
            'id': 'yut',
            'name': '윷놀이',
            'localizedNames': {'en': 'Yut Nori', 'zh-Hans': '掷柶游戏'},
            'minPlayers': 2,
            'maxPlayers': 8,
            'playTime': 20,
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
        expect(
          find.byKey(const ValueKey('phone-game-details-yut')),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
        provider.dispose();
      }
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
    await tester.pump();
    provider
      ..selectedGameId = 'yut'
      ..selectedGame = game;
    provider.notifyListeners();
    await tester.pump();
    await tester.pump();
    expect(find.byKey(const ValueKey('phone-group-waiting')), findsNothing);
    expect(
      find.byKey(const ValueKey('phone-game-details-yut')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    provider.dispose();
  });

  testWidgets('대기 화면의 친구들은 실제 입장·퇴장을 반영하고 내가 맨 앞에 선다', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final provider = _provider()
      ..players = [
        _player(1, connected: false),
        _player(0),
        _player(2, role: 'spectator'),
        _player(3, status: 'left'),
      ];
    Finder person(int i) =>
        find.byKey(ValueKey<String>('phone-room-player-player-$i'));
    await tester.pumpWidget(_app(provider));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byKey(const ValueKey('phone-room-code')), findsOneWidget);
    expect(find.text('ABCDE'), findsOneWidget);
    expect(
      tester.getCenter(person(0)).dx,
      lessThan(tester.getCenter(person(1)).dx),
    );
    // 연결이 끊긴 참가자도 남고, 관전자와 나간 사람은 서지 않습니다.
    expect(person(2), findsNothing);
    expect(person(3), findsNothing);
    provider.players = [_player(1), _player(4), _player(5)];
    provider.notifyListeners();
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(person(0), findsNothing);
    expect(person(5), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    provider.dispose();
  });

  testWidgets('여덟 명까지는 좁은 휴대폰에서도 겹치지 않고 모두 보인다', (tester) async {
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final provider = _provider();
    addTearDown(provider.dispose);
    await tester.pumpWidget(_app(provider));
    for (var count = 1; count <= 8; count++) {
      for (final status in const ['waiting', 'seating']) {
        provider
          ..roomStatus = status
          ..players = List.generate(count, _player)
          ..notifyListeners();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        await tester.pump(const Duration(seconds: 1));
        final rects = [
          for (var i = 0; i < count; i++)
            tester.getRect(
              find.byKey(ValueKey<String>('phone-room-player-player-$i')),
            ),
        ];
        for (final (i, rect) in rects.indexed) {
          final where = '$status $count명 중 $i번';
          expect(rect.left, greaterThanOrEqualTo(0), reason: where);
          expect(rect.right, lessThanOrEqualTo(320), reason: where);
          expect(rect.bottom, lessThanOrEqualTo(700), reason: where);
          for (final other in rects.skip(i + 1)) {
            expect(rect.deflate(3).overlaps(other), isFalse, reason: where);
          }
        }
      }
    }
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('설명을 펼치면 규칙이 보이고 닫으면 친구들이 돌아온다', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final provider = _provider()..players = [_player(0)];
    addTearDown(provider.dispose);
    await tester.pumpWidget(_app(provider));
    await tester.pump(const Duration(seconds: 1));
    final rules = find.byKey(const ValueKey('phone-room-rules'));
    expect(rules, findsNothing);
    await tester.tap(find.byKey(const ValueKey('phone-room-guide')));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(rules, findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('phone-room-guide-close')));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(rules, findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
