import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/mosi_ui/mosi_text.dart';
import 'package:game_kit/sound/providers/sound_provider.dart';
import 'package:project00/generated/l10n/app_localizations.dart';
import 'package:project00/platform/home/collection/lobby_progress.dart';
import 'package:project00/platform/home/newgui/common/lobby_controls.dart';
import 'package:project00/platform/home/newgui/common/lobby_game_cover.dart';
import 'package:project00/platform/home/newgui/common/lobby_models.dart';
import 'package:project00/platform/home/newgui/common/lobby_sphere.dart';
import 'package:project00/platform/home/newgui/common/lobby_start_state.dart';
import 'package:project00/platform/home/newgui/common/lobby_welcome_strings.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_enter_button.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_home_stage.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_scanner_view.dart';
import 'package:project00/platform/home/newgui/phone/phone_lobby_prototype.dart';
import 'package:project00/platform/auth/widgets/first_launch_guide.dart';
import 'package:project00/platform/home/newgui/tablet/parts/tablet_lobby_language_panel.dart';
import 'package:project00/platform/home/newgui/tablet/tablet_lobby_controller.dart';
import 'package:project00/platform/home/newgui/tablet/parts/tablet_lobby_store_layers.dart';
import 'package:project00/platform/home/newgui/tablet/tablet_lobby_prototype.dart';
import 'package:project00/platform/sound/lobby_music.dart';
import 'package:project00/platform/theme/lobby_prototype_style.dart';
import 'package:project00/platform/theme/platform_theme.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget _app(Widget child) => MaterialApp(
  locale: const Locale('ko'),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  theme: PlatformTheme.light(),
  home: Scaffold(body: child),
);

const _games = <LobbyGameView>[
  LobbyGameView(
    id: 'final_call',
    name: '파이널콜',
    players: '2–6',
    playTime: 15,
    description: '설명',
  ),
  LobbyGameView(
    id: 'liars_poker',
    name: '라이어스',
    players: '2–6',
    playTime: 15,
    description: '설명',
  ),
];

const _storeGames = <LobbyGameView>[
  LobbyGameView(
    id: 'liars_poker',
    name: '라이어스',
    players: '2–6',
    playTime: 15,
    description: '설명',
    price: '₩1,000',
  ),
  LobbyGameView(
    id: 'final_call',
    name: '파이널콜',
    players: '2–6',
    playTime: 15,
    description: '설명',
    price: '₩2,000',
  ),
  LobbyGameView(
    id: 'russian_roulette',
    name: '러시안 룰렛',
    players: '5–11',
    playTime: 20,
    description: '설명',
    price: '₩3,000',
  ),
  LobbyGameView(
    id: 'yut',
    name: '윷놀이',
    players: '2–4',
    playTime: 20,
    description: '설명',
    price: '₩4,000',
  ),
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('구체 계산', () {
    test('고른 표지는 앞쪽에 또렷하게 놓인다', () {
      final tiles = LobbySphereGeometry.tiles(
        motion: const LobbySphereMotion(blank: false),
        slotCount: 6,
        selected: 0,
      );
      final covers = tiles.where((tile) => tile.index != null);
      expect(covers, isNotEmpty);
      final selected = covers.firstWhere((tile) => tile.selected);
      expect(selected.opacity, greaterThan(0.9));
    });

    test('빈 화면에서는 표지를 숨긴다', () {
      final tiles = LobbySphereGeometry.tiles(
        motion: const LobbySphereMotion(),
        slotCount: 6,
        selected: 0,
      );
      expect(tiles.every((tile) => tile.index == null), isTrue);
    });

    test('로비를 돌린 뒤 상점에 들어가도 네 게임 표지가 모두 선택 가능하다', () {
      final tiles = LobbySphereGeometry.tiles(
        motion: const LobbySphereMotion(
          rotationX: -90,
          rotationY: 90,
          store: true,
          storeX: -9,
          storeY: 9,
          blank: false,
        ),
        slotCount: _storeGames.length,
        selected: 0,
      );
      final covers = tiles.where((tile) => tile.index != null).toList();

      expect(covers.map((tile) => tile.index).toSet(), <int>{0, 1, 2, 3});
      expect(covers.every((tile) => tile.opacity > .6), isTrue);
    });
  });

  group('태블릿 로비 흐름', () {
    test('방 코드 단추와 게임 고르기로 두 화면을 오간다', () {
      final controller = TabletLobbyController(
        vsync: const TestVSync(),
        reduceMotion: true,
        startFromBoot: false,
      );
      addTearDown(controller.dispose);
      expect(controller.phase, TabletLobbyPhase.lobby);
      controller.openJoin();
      expect(controller.phase, TabletLobbyPhase.join);
      controller.closeJoin();
      expect(controller.phase, TabletLobbyPhase.lobby);
    });

    test('드래그 뒤 QR 화면은 빈 판을 중앙에 맞추고 돌아오면 위치를 복원한다', () {
      final controller = TabletLobbyController(
        vsync: const TestVSync(),
        reduceMotion: true,
        startFromBoot: false,
      );
      addTearDown(controller.dispose);
      controller.select(3);
      controller.dragStart(Offset.zero);
      controller.dragUpdate(const Offset(73, 0));
      controller.dragEnd();
      final before = controller.motion;

      controller.openJoin();
      expect(controller.phase, TabletLobbyPhase.join);
      expect(
        controller.motion.rotationY % LobbySphereGeometry.gridStepDegrees,
        closeTo(0, .001),
      );
      expect(controller.motion.latitude, 0);

      controller.closeJoin();
      expect(controller.phase, TabletLobbyPhase.lobby);
      expect(controller.motion.rotationY, closeTo(before.rotationY, .001));
      expect(controller.motion.latitude, closeTo(before.latitude, .001));
    });

    test('상점·언어·이용 설명은 로비로 돌아온다', () {
      final controller = TabletLobbyController(
        vsync: const TestVSync(),
        reduceMotion: true,
        startFromBoot: false,
      );
      addTearDown(controller.dispose);
      controller.openStore();
      expect(controller.phase, TabletLobbyPhase.store);
      controller.closeStore();
      expect(controller.phase, TabletLobbyPhase.lobby);

      controller.openLang();
      expect(controller.phase, TabletLobbyPhase.lang);
      controller.closeLang();
      expect(controller.phase, TabletLobbyPhase.lobby);
    });

    test('상점의 다른 게임을 고르면 같은 모션으로 해당 표지가 중앙에 온다', () {
      final controller = TabletLobbyController(
        vsync: const TestVSync(),
        reduceMotion: true,
        startFromBoot: false,
        storeCount: _storeGames.length,
      );
      addTearDown(controller.dispose);
      controller.openStore();

      controller.pickStore(1);

      expect(controller.phase, TabletLobbyPhase.store);
      expect(controller.storeSelected, 1);
      expect(controller.motion.storeX, -LobbySphereGeometry.storeAngles[1][0]);
      expect(controller.motion.storeY, -LobbySphereGeometry.storeAngles[1][1]);
    });
  });

  testWidgets('새 태블릿 로비는 고른 게임과 시작 버튼을 보여 준다', (tester) async {
    tester.view.physicalSize = const Size(2388, 1668);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      _app(
        TabletLobbyPrototype(
          games: _games,
          // 캐릭터 그림은 테스트 자산이 없으므로 참여자 없이 확인합니다.
          players: const <LobbyPlayerView>[],
          roomCode: 'K7M2Q',
          selectedGameId: 'final_call',
          startFromBoot: false,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.byKey(const ValueKey('lobby-start')), findsOneWidget);
    expect(find.byKey(const ValueKey('lobby-see-info')), findsOneWidget);
    expect(find.byKey(const ValueKey('lobby-menu-store')), findsOneWidget);
    expect(find.byKey(const ValueKey('lobby-room-code')), findsOneWidget);
  });

  group('게임 설명 전체 보기', () {
    const button = ValueKey('lobby-detail-tutorial');
    const games = <LobbyGameView>[
      LobbyGameView(
        id: 'final_call',
        name: '파이널콜',
        players: '2–6',
        playTime: 15,
        hasTutorial: true,
      ),
      LobbyGameView(id: 'yut', name: '윷놀이', players: '2–4', playTime: 20),
    ];

    Future<List<String>> pumpLobby(
      WidgetTester tester, {
      required String selected,
      Size size = const Size(1194, 834),
    }) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final opened = <String>[];
      await tester.pumpWidget(
        _app(
          TabletLobbyPrototype(
            games: games,
            storeGames: games,
            players: const <LobbyPlayerView>[],
            roomCode: 'K7M2Q',
            selectedGameId: selected,
            startFromBoot: false,
            onOpenTutorial: (game) => opened.add(game.id),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 400));
      return opened;
    }

    Future<void> settle(WidgetTester tester) async {
      for (var frame = 0; frame < 40; frame++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    for (final size in const <Size>[
      Size(1194, 834),
      Size(1366, 1024),
      Size(960, 600),
    ]) {
      testWidgets('설명 보기에서 누르면 고른 게임으로 한 번 연다 · ${size.width.toInt()}폭', (
        tester,
      ) async {
        final opened = await pumpLobby(
          tester,
          selected: 'final_call',
          size: size,
        );
        // 설명 보기로 들어가기 전에는 누를 수 없습니다.
        expect(find.byKey(button).hitTestable(), findsNothing);

        await tester.tap(find.byKey(const ValueKey('lobby-see-info')));
        await settle(tester);
        expect(find.byKey(button).hitTestable(), findsOneWidget);
        expect(
          tester
              .getRect(find.byKey(button))
              .overlaps(
                tester.getRect(find.byKey(const ValueKey('lobby-detail-back'))),
              ),
          isFalse,
        );
        await tester.tap(find.byKey(button));
        await tester.pump();
        expect(opened, <String>['final_call']);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('튜토리얼이 없는 게임에는 버튼이 없다', (tester) async {
      await pumpLobby(tester, selected: 'yut');
      await settle(tester);
      await tester.tap(find.byKey(const ValueKey('lobby-see-info')));
      await settle(tester);
      expect(
        find.byKey(const ValueKey('lobby-detail-back')).hitTestable(),
        findsOneWidget,
      );
      expect(find.byKey(button), findsNothing);
    });

    testWidgets('상점 설명에는 버튼이 없다', (tester) async {
      await pumpLobby(tester, selected: 'final_call');
      await tester.tap(find.byKey(const ValueKey('lobby-menu-store')));
      await settle(tester);
      tester
          .widget<TabletLobbyStoreLayer>(find.byType(TabletLobbyStoreLayer))
          .onDetail();
      await settle(tester);
      expect(
        find.byKey(const ValueKey('lobby-detail-back')).hitTestable(),
        findsOneWidget,
      );
      expect(find.byKey(button), findsNothing);
    });
  });

  testWidgets('이용 설명은 첫 실행 안내를 다시 보여 주고 로비로 돌아온다', (tester) async {
    tester.view.physicalSize = const Size(1194, 834);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      _app(
        MediaQuery(
          data: const MediaQueryData(
            size: Size(1194, 834),
            disableAnimations: true,
          ),
          child: TabletLobbyPrototype(
            games: _games,
            players: const <LobbyPlayerView>[],
            roomCode: 'K7M2Q',
            selectedGameId: 'final_call',
            startFromBoot: false,
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.byKey(const ValueKey('lobby-menu-privacy')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('lobby-menu-how')));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(FirstLaunchGuide), findsOneWidget);
    tester.widget<FirstLaunchGuide>(find.byType(FirstLaunchGuide)).onFinished();
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(FirstLaunchGuide), findsNothing);
    expect(find.byKey(const ValueKey('lobby-menu-how')), findsOneWidget);
  });

  testWidgets('이용 설명을 보고 돌아올 때까지 로비 음악이 끊기지 않는다', (tester) async {
    tester.view.physicalSize = const Size(1194, 834);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final sound = _MusicLog();
    await tester.pumpWidget(
      ChangeNotifierProvider<SoundProvider>.value(
        value: sound,
        child: _app(
          MediaQuery(
            data: const MediaQueryData(
              size: Size(1194, 834),
              disableAnimations: true,
            ),
            child: LobbyMusic(
              track: LobbyTracks.lobby,
              child: TabletLobbyPrototype(
                games: _games,
                players: const <LobbyPlayerView>[],
                roomCode: 'K7M2Q',
                selectedGameId: 'final_call',
                startFromBoot: false,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(sound.calls, ['play ${LobbyTracks.lobby}']);

    await tester.tap(find.byKey(const ValueKey('lobby-menu-how')));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(FirstLaunchGuide), findsOneWidget);
    expect(sound.calls, ['play ${LobbyTracks.lobby}']);

    tester.widget<FirstLaunchGuide>(find.byType(FirstLaunchGuide)).onFinished();
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(find.byType(FirstLaunchGuide), findsNothing);
    expect(sound.calls, ['play ${LobbyTracks.lobby}']);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets('태블릿 언어판은 스크롤 없이 네 언어를 모두 보여 준다', (tester) async {
    tester.view.physicalSize = const Size(1366, 1024);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      _app(
        MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: TabletLobbyPrototype(
            games: _games,
            players: const <LobbyPlayerView>[],
            roomCode: 'K7M2Q',
            selectedGameId: 'final_call',
            startFromBoot: false,
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('lobby-menu-language')));
    await tester.pump();

    final panel = find.byType(TabletLobbyLanguagePanel);
    expect(panel, findsOneWidget);
    expect(
      find.descendant(of: panel, matching: find.byType(Scrollable)),
      findsNothing,
    );
    expect(
      find.descendant(of: panel, matching: find.byType(LobbyLanguageTile)),
      findsNWidgets(LobbyLanguageOption.all.length),
    );
    for (final option in LobbyLanguageOption.all) {
      expect(find.text(option.label), findsOneWidget);
    }

    final lastTile = find
        .descendant(of: panel, matching: find.byType(LobbyLanguageTile))
        .last;
    final panelRect = tester.getRect(panel);
    expect((panelRect.width - panelRect.height).abs(), lessThan(1));
    expect(
      tester.getRect(lastTile).bottom,
      lessThanOrEqualTo(panelRect.bottom),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('상점에서 다른 게임 카드를 누르면 구매 패널도 함께 바뀐다', (tester) async {
    tester.view.physicalSize = const Size(1366, 1024);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      _app(
        MediaQuery(
          data: const MediaQueryData(),
          child: TabletLobbyPrototype(
            games: _games,
            storeGames: _storeGames,
            players: const <LobbyPlayerView>[],
            roomCode: 'K7M2Q',
            selectedGameId: 'final_call',
            startFromBoot: false,
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('lobby-menu-store')));
    // 쉬던 시계는 누른 다음 프레임부터 셉니다.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1200));
    expect(find.text('₩1,000'), findsNWidgets(2));
    expect(find.text('₩2,000'), findsOneWidget);

    final finalCall = find.byWidgetPredicate(
      (widget) => widget is LobbyGameCover && widget.game.id == 'final_call',
    );
    expect(finalCall, findsOneWidget);
    final before = tester.getCenter(finalCall);
    await tester.tap(finalCall);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    final moving = tester.getCenter(finalCall);
    await tester.pump(const Duration(milliseconds: 1400));
    final settled = tester.getCenter(finalCall);

    expect(moving, isNot(before));
    expect(settled, isNot(moving));
    expect(find.text('₩2,000'), findsNWidgets(2));
    expect(find.text('₩1,000'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('휴대폰 방 코드 화면은 다섯 자리를 채워야 입장할 수 있다', (tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    var submitted = '';
    await tester.pumpWidget(
      _app(
        PhoneLobbyPrototype(
          step: PhoneLobbyStep.home,
          view: PhoneHomeView.code,
          onSubmitCode: (code) => submitted = code,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));

    final enter = find.byKey(const ValueKey('phone-code-enter'));
    expect(enter, findsOneWidget);
    await tester.tap(enter);
    await tester.pump();
    expect(submitted, isEmpty);

    await tester.enterText(find.byType(TextField).last, 'K7M2Q');
    await tester.pump();
    expect(find.text('방을 찾았어요'), findsNothing);
    await tester.tap(enter);
    await tester.pump();
    expect(submitted, 'K7M2Q');
  });

  testWidgets('입장하기 버튼은 상태마다 글자가 바뀌고 준비됐을 때만 눌린다', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    var submitted = 0;
    Future<void> show(
      PhoneEnterStatus status, {
      String? error,
      bool checkCode = false,
    }) async {
      await tester.pumpWidget(
        _app(
          PhoneLobbyPrototype(
            step: PhoneLobbyStep.home,
            view: PhoneHomeView.code,
            enterStatus: status,
            enterError: error,
            enterCheckCode: checkCode,
            onSubmitCode: (_) => submitted++,
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
    }

    final enter = find.byKey(const ValueKey('phone-code-enter'));
    await show(PhoneEnterStatus.idle);
    expect(find.text('5글자 더 입력해요'), findsOneWidget);
    await tester.enterText(find.byType(TextField).last, 'K7M2Q');
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('입장하기'), findsOneWidget);
    expect(find.text('입장하기를 누르면 방을 찾아요'), findsOneWidget);

    for (final (status, label, message) in const [
      (PhoneEnterStatus.preparing, '잠시만 기다려 주세요', '참여하던 방이 있는지 확인하고 있어요'),
      (PhoneEnterStatus.finding, '입장하는 중', '방을 찾는 중이에요'),
      (PhoneEnterStatus.joining, '입장하는 중', '방을 찾았어요'),
      (PhoneEnterStatus.success, '입장했어요', '방을 찾았어요'),
    ]) {
      await show(status);
      expect(find.text(label), findsOneWidget, reason: '$status');
      expect(find.text(message), findsOneWidget, reason: '$status');
      await tester.tap(enter, warnIfMissed: false);
    }

    await show(PhoneEnterStatus.error, error: '없는 방', checkCode: true);
    expect(find.text('코드를 다시 확인해 주세요'), findsOneWidget);
    expect(find.text('없는 방'), findsOneWidget);
    await tester.tap(enter);
    await show(PhoneEnterStatus.error, error: '연결 실패');
    expect(find.text('입장하지 못했어요'), findsOneWidget);
    expect(submitted, 0);

    // 버튼이 돌아온 뒤에도 이유는 남고 다시 누를 수 있습니다.
    await show(PhoneEnterStatus.idle, error: '연결 실패');
    expect(find.text('연결 실패'), findsOneWidget);
    await tester.tap(enter);
    expect(submitted, 1);
  });

  testWidgets('휴대폰 프로필 닉네임은 바깥 입력 박스만 표시한다', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      _app(
        const PhoneLobbyPrototype(
          step: PhoneLobbyStep.home,
          nickname: '사용자',
          showProfile: true,
        ),
      ),
    );
    await tester.pump();
    expect(find.byIcon(Icons.casino_outlined), findsNothing);

    final fieldFinder = find.byKey(const ValueKey('phone-profile-nickname'));
    expect(fieldFinder, findsOneWidget);
    await tester.tap(fieldFinder);
    await tester.pump();

    final field = tester.widget<TextField>(fieldFinder);
    final decoration = field.decoration!;
    expect(decoration.filled, isFalse);
    expect(decoration.contentPadding, EdgeInsets.zero);
    expect(decoration.border, InputBorder.none);
    expect(decoration.enabledBorder, InputBorder.none);
    expect(decoration.focusedBorder, InputBorder.none);
    expect(decoration.disabledBorder, InputBorder.none);
    expect(decoration.errorBorder, InputBorder.none);
    expect(decoration.focusedErrorBorder, InputBorder.none);

    final frame = tester.widget<Container>(
      find.byKey(const ValueKey('phone-profile-nickname-frame')),
    );
    final frameDecoration = frame.decoration! as BoxDecoration;
    expect(frameDecoration.color, LobbyProtoStyle.surface);
    expect(
      (frameDecoration.border! as Border).top.color,
      LobbyProtoStyle.primary,
    );
    expect(tester.takeException(), isNull);
  });

  group('한 화면에서 바뀌는 휴대폰 로비', () {
    Future<void> show(
      WidgetTester tester, {
      Size size = const Size(390, 844),
      PhoneHomeActions actions = const PhoneHomeActions(),
      LobbyCollection collection = const LobbyCollection(),
      Future<String?> Function(String, String)? onSave,
    }) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      var view = PhoneHomeView.home;
      await tester.pumpWidget(
        _app(
          StatefulBuilder(
            builder: (context, setState) => PhoneLobbyPrototype(
              step: PhoneLobbyStep.home,
              view: view,
              onView: (next) => setState(() => view = next),
              nickname: '진성',
              characterId: 'cat',
              games: <LobbyGameView>[_games.first.asOwned(), _storeGames.first],
              collection: collection,
              characterPrices: const <String, String>{'eiffel': '₩1,900'},
              actions: actions,
              onSaveCharacter: onSave,
            ),
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 1));
    }

    Future<void> settle(WidgetTester tester) async {
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1100));
      await tester.pump(const Duration(milliseconds: 1300));
    }

    Finder word(int i) => find.byKey(ValueKey<String>('phone-home-word-$i'));
    const block = ValueKey<String>('phone-home-enter');
    const close = ValueKey<String>('phone-home-close');

    testWidgets('상점을 누르면 글자가 제목으로 커지고 입장 칸은 아래에 작게 남는다', (tester) async {
      await show(tester);
      final before = tester.getRect(find.byKey(block));
      double size() => tester
          .getRect(
            find.descendant(of: word(0), matching: find.byType(MosiText)),
          )
          .height;
      final small = size();
      // 첫 화면 맨 위에는 상점, 게임, 도전과제 순서로 놓입니다.
      final x = <double>[
        for (final i in const <int>[0, 2, 1]) tester.getTopLeft(word(i)).dx,
      ];
      expect(x[0], lessThan(x[1]));
      expect(x[1], lessThan(x[2]));
      await tester.tap(word(0));
      await settle(tester);
      expect(size(), greaterThan(small * 1.5));
      final after = tester.getRect(find.byKey(block));
      expect(after.top, greaterThan(before.top));
      expect(after.height, lessThan(before.height));
      expect(find.byKey(const ValueKey('phone-store-eiffel')), findsOneWidget);

      // 옆 글자를 누르면 바로 옮겨 가고, 닫으면 처음 자리로 돌아옵니다.
      await tester.tap(word(1));
      await settle(tester);
      expect(find.byKey(const ValueKey('phone-store-eiffel')), findsNothing);
      expect(
        find.byKey(const ValueKey('phone-challenge-firstWin')),
        findsOneWidget,
      );
      await tester.tap(find.byKey(close));
      await settle(tester);
      expect(tester.getRect(find.byKey(block)), before);
      expect(tester.takeException(), isNull);
    });

    testWidgets('입장을 누르면 그 칸이 카메라로 커지고, 방 코드로도 이어진다', (tester) async {
      await show(tester);
      await tester.tap(find.byKey(block));
      await settle(tester);
      expect(find.byType(PhoneScannerArt), findsOneWidget);
      expect(tester.getSize(find.byKey(block)).height, greaterThan(500));
      await tester.tap(find.byKey(const ValueKey('phone-home-code')));
      await settle(tester);
      expect(find.byType(PhoneScannerArt), findsNothing);
      expect(find.byKey(const ValueKey('phone-code-field')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('게임을 누르면 설명이 펼쳐지고 없는 게임은 거기서 산다', (tester) async {
      final bought = <String>[];
      await show(
        tester,
        actions: PhoneHomeActions(
          onBuyGame: (game) async {
            bought.add(game.id);
            return LobbyCollectionResult.unavailable;
          },
        ),
      );
      await tester.tap(word(2));
      await settle(tester);
      await tester.tap(find.byKey(const ValueKey('phone-game-final_call')));
      await settle(tester);
      final guide = LobbyGameGuide.of('final_call')!;
      for (final line in <String>[guide.start, guide.turn, guide.win]) {
        expect(find.text(line), findsOneWidget);
      }
      const buy = ValueKey('phone-game-detail-buy');
      expect(find.byKey(buy), findsNothing);
      await tester.tap(find.byKey(const ValueKey('phone-game-detail-back')));
      await settle(tester);

      await tester.tap(find.byKey(const ValueKey('phone-game-liars_poker')));
      await settle(tester);
      await tester.tap(find.byKey(buy));
      await tester.pump();
      expect(bought, <String>['liars_poker']);
      await settle(tester);

      // 뒤로 가기는 설명, 목록 순서로 닫습니다.
      await tester.binding.handlePopRoute();
      await settle(tester);
      expect(find.byKey(const ValueKey('phone-game-detail')), findsNothing);
      await tester.binding.handlePopRoute();
      await settle(tester);
      expect(find.byKey(const ValueKey('phone-game-final_call')), findsNothing);
      await tester.pump(const Duration(seconds: 5));
      expect(tester.takeException(), isNull);
    });

    testWidgets('캐릭터를 눌러 이름과 함께 바꾸고, 저장하지 못하면 까닭을 보여 준다', (tester) async {
      final saved = <String>[];
      String? answer = '이미 있는 이름';
      await show(
        tester,
        size: const Size(320, 568),
        onSave: (nickname, character) async {
          saved.add('$nickname/$character');
          return answer;
        },
      );
      await tester.tap(find.byKey(const ValueKey('phone-home-character')));
      await settle(tester);
      await tester.tap(find.byKey(const ValueKey('phone-pick-bear')));
      await settle(tester);
      expect(find.text('사르르'), findsOneWidget);

      const field = ValueKey('phone-pick-nickname');
      const done = ValueKey('phone-pick-done');
      await tester.enterText(find.byKey(field), '가');
      await tester.tap(find.byKey(done));
      await settle(tester);
      expect(saved, isEmpty);

      await tester.enterText(find.byKey(field), '철수');
      await tester.tap(find.byKey(done));
      await settle(tester);
      expect(saved, <String>['철수/bear']);
      expect(find.text('이미 있는 이름'), findsOneWidget);

      answer = null;
      await tester.tap(find.byKey(done));
      await settle(tester);
      expect(find.byKey(field), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('도전과제는 받을 수 있는 것이 먼저이고 한 번만 요청한다', (tester) async {
      final gate = Completer<LobbyCollectionResult>();
      var claims = 0;
      await show(
        tester,
        collection: const LobbyCollection(
          record: LobbyPlayRecord(plays: 12, bestStreak: 1),
        ),
        actions: PhoneHomeActions(
          onClaim: (challenge) {
            claims++;
            expect(challenge, LobbyChallenge.regular);
            return gate.future;
          },
        ),
      );
      expect(
        find.byKey(const ValueKey('phone-home-challenge-dot')),
        findsOneWidget,
      );
      await tester.tap(word(1));
      await settle(tester);
      double top(String name) => tester
          .getTopLeft(find.byKey(ValueKey<String>('phone-challenge-$name')))
          .dy;
      expect(top('regular'), lessThan(top('firstWin')));
      const claim = ValueKey('phone-challenge-claim-regular');
      await tester.tap(find.byKey(claim));
      await tester.pump();
      await tester.tap(find.byKey(claim), warnIfMissed: false);
      await tester.pump();
      expect(claims, 1);
      gate.complete(LobbyCollectionResult.done);
      await tester.pump(const Duration(seconds: 5));
      expect(tester.takeException(), isNull);
    });
  });

  group('시작 버튼 인원 상태', () {
    test('0명은 기다림, 최소 미만은 부족, 범위 안은 시작, 넘치면 초과다', () {
      LobbyStartState at(int count) => LobbyStartState.evaluate(
        playerCount: count,
        minPlayers: 5,
        maxPlayers: 11,
      );
      expect(at(0).kind, LobbyStartKind.waiting);
      expect(at(3).kind, LobbyStartKind.short);
      expect(at(3).needed, 2);
      expect(at(5).kind, LobbyStartKind.ready);
      expect(at(11).kind, LobbyStartKind.ready);
      expect(at(12).kind, LobbyStartKind.over);
      expect(at(12).extra, 1);
    });

    test('정해진 인원만 되는 게임은 그 수에서만 시작한다', () {
      LobbyStartState at(int count) => LobbyStartState.evaluate(
        playerCount: count,
        minPlayers: 2,
        maxPlayers: 8,
        supportedCounts: const <int>[4],
      );
      expect(at(3).kind, LobbyStartKind.short);
      expect(at(3).needed, 1);
      expect(at(4).kind, LobbyStartKind.ready);
      expect(at(5).kind, LobbyStartKind.over);
      expect(at(5).maxPlayers, 4);
    });

    test('최소·최대가 없으면 인원 표기를 읽는다', () {
      final state = LobbyStartState.forGame(_games.first, 1);
      expect(state.kind, LobbyStartKind.short);
      expect(state.minPlayers, 2);
      expect(state.maxPlayers, 6);
    });
  });

  Future<List<LobbyGameView>> pumpLobby(
    WidgetTester tester, {
    required int playerCount,
    LobbyGameView game = const LobbyGameView(
      id: 'russian_roulette',
      name: '러시안 룰렛',
      players: '5–11',
      playTime: 20,
      minPlayers: 5,
      maxPlayers: 11,
    ),
  }) async {
    tester.view.physicalSize = const Size(2388, 1668);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final started = <LobbyGameView>[];
    await tester.pumpWidget(
      _app(
        TabletLobbyPrototype(
          games: <LobbyGameView>[game],
          players: const <LobbyPlayerView>[],
          playerCount: playerCount,
          roomCode: 'K7M2Q',
          selectedGameId: game.id,
          startFromBoot: false,
          onStartGame: started.add,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));
    return started;
  }

  testWidgets('아무도 없으면 기다림 버튼이고 누르면 QR 안내가 뜬다', (tester) async {
    final started = await pumpLobby(tester, playerCount: 0);
    expect(find.text('참가자를 기다려요'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('lobby-start')));
    await tester.pump(const Duration(milliseconds: 400));
    expect(started, isEmpty);
    expect(find.text('휴대폰으로 태블릿의 QR을 찍어 들어와요'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('인원이 모자라면 남은 수를 보여 주고 시작하지 않는다', (tester) async {
    final started = await pumpLobby(tester, playerCount: 3);
    expect(find.text('2명 더 필요해요'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('lobby-start')));
    await tester.pump(const Duration(milliseconds: 400));
    expect(started, isEmpty);
    expect(find.text('2명이 더 들어와야 시작할 수 있어요'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('인원이 넘치면 빠져야 할 수와 최대 인원을 보여 준다', (tester) async {
    final started = await pumpLobby(tester, playerCount: 12);
    expect(find.text('1명이 빠져야 해요'), findsOneWidget);
    expect(find.text('이 게임은 최대 11명'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('lobby-start')));
    await tester.pump(const Duration(milliseconds: 400));
    expect(started, isEmpty);
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('인원이 맞으면 시작 버튼을 눌러 게임을 시작한다', (tester) async {
    final started = await pumpLobby(tester, playerCount: 6);
    expect(find.text('시작'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('lobby-start')));
    await tester.pump(const Duration(milliseconds: 400));
    expect(started.single.id, 'russian_roulette');
    expect(tester.takeException(), isNull);
  });
}

/// 배경음악을 틀고 멈춘 순서만 적어 둡니다.
class _MusicLog extends SoundProvider {
  _MusicLog() : super(preferences: _NoPreferences());

  final calls = <String>[];

  @override
  Future<void> playBgm(String assetPath) async => calls.add('play $assetPath');

  @override
  Future<void> stopBgm() async => calls.add('stop');

  @override
  Future<void> stopBgmIfCurrent(String assetPath) async =>
      calls.add('stop $assetPath');

  @override
  Future<void> playEffect(String assetPath) async {}

  @override
  Future<void> stopSustainedEffect() async {}
}

class _NoPreferences implements SharedPreferencesAsync {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
