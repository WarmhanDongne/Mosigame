import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/core/constants/room_character.dart';
import 'package:project00/generated/l10n/app_localizations.dart';
import 'package:project00/platform/home/newgui/common/lobby_float_field.dart';
import 'package:project00/platform/home/newgui/common/lobby_float_painter.dart';
import 'package:project00/platform/home/newgui/common/lobby_models.dart';
import 'package:project00/platform/home/newgui/tablet/parts/tablet_lobby_float_layer.dart';
import 'package:project00/platform/home/newgui/tablet/tablet_lobby_prototype.dart';
import 'package:project00/platform/theme/lobby_float_tokens.dart';
import 'package:project00/platform/theme/lobby_prototype_style.dart';
import 'package:project00/platform/theme/platform_theme.dart';

LobbyPlayerView _player(
  String id, {
  int character = 0,
  bool offline = false,
  bool left = false,
}) => LobbyPlayerView(
  id: id,
  name: '사람$id',
  characterAsset: roomCharacters[character].assetPath,
  floatAsset: roomCharacters[character].floatAssetPath,
  offline: offline,
  left: left,
);

const _size = LobbyProtoStyle.tabletCanvas;

LobbyFloatField _field(List<LobbyPlayerView> players) => LobbyFloatField()
  ..sync(players, room: 'A')
  ..configure(size: _size, obstacles: LobbyFloatSpec.joinObstacles(_size));

void _run(LobbyFloatField field, double seconds) {
  for (var t = 0.0; t < seconds; t += 1 / 60) {
    field.advance(1 / 60);
  }
}

const _game = LobbyGameView(
  id: 'final_call',
  name: '파이널콜',
  players: '2–6',
  playTime: 15,
);

Widget _lobby(
  List<LobbyPlayerView> players, {
  ValueChanged<LobbyPlayerView>? onRemove,
}) => MaterialApp(
  locale: const Locale('ko'),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  theme: PlatformTheme.light(),
  home: Scaffold(
    body: TabletLobbyPrototype(
      games: const <LobbyGameView>[_game],
      players: players,
      roomCode: 'K7M2Q',
      startFromBoot: false,
      onRemovePlayer: onRemove,
    ),
  ),
);

void main() {
  group('떠다니는 자리', () {
    test('여덟 명이 떠다녀도 QR·제목·버튼과 화면 밖을 피한다', () {
      final field = _field(<LobbyPlayerView>[
        for (var i = 0; i < 8; i++) _player('$i', character: i),
      ]);
      addTearDown(field.dispose);
      final obstacles = LobbyFloatSpec.joinObstacles(_size);
      for (var i = 0; i < 60; i++) {
        _run(field, .5);
        for (final floater in field.floaters) {
          expect((Offset.zero & _size).contains(floater.position), isTrue);
          expect(
            obstacles.any((rect) => rect.contains(floater.position)),
            isFalse,
          );
        }
      }
    });

    test('톡 치면 손가락 반대쪽으로 밀려난다', () {
      final field = _field(<LobbyPlayerView>[_player('a')]);
      addTearDown(field.dispose);
      final floater = field.floaters.single;
      final before = floater.position;
      field.poke(floater, before - const Offset(30, 0));
      _run(field, .2);
      expect(floater.position.dx, greaterThan(before.dx + 20));
    });

    test('잡으면 손가락을 따라오고 놓으면 다시 떠다닌다', () {
      final field = _field(<LobbyPlayerView>[_player('a')]);
      addTearDown(field.dispose);
      final floater = field.floaters.single;
      field.grab(floater, floater.position);
      for (var i = 0; i < 60; i++) {
        field
          ..drag(const Offset(600, 200), 1 / 60)
          ..advance(1 / 60);
      }
      expect((floater.position - const Offset(600, 200)).distance, lessThan(2));
      expect(field.poseOf(floater).row, LobbyFloatSpec.rowArmsUp);
      field.release();
      expect(floater.held, isFalse);
    });
  });

  group('나간 사람과 연결이 끊긴 사람', () {
    test('방에서 나가면 잠깐 작아진 뒤 사라진다', () {
      final field = _field(<LobbyPlayerView>[_player('a'), _player('b')]);
      addTearDown(field.dispose);
      field.sync(<LobbyPlayerView>[_player('b')], room: 'A');
      expect(field.present.map((f) => f.player.id), <String>['b']);
      _run(field, LobbyFloatSpec.leaveSeconds + .1);
      expect(field.floaters.map((f) => f.player.id), <String>['b']);
    });

    test('연결만 끊기면 회색으로 남고, 돌아오면 색이 돌아온다', () {
      final field = _field(<LobbyPlayerView>[_player('a')]);
      addTearDown(field.dispose);
      field.sync(<LobbyPlayerView>[_player('a', offline: true)], room: 'A');
      _run(field, 2);
      expect(field.poseOf(field.floaters.single).gray, greaterThan(.95));

      field.sync(<LobbyPlayerView>[_player('a')], room: 'A');
      _run(field, 2);
      expect(field.poseOf(field.floaters.single).gray, lessThan(.05));
    });

    test('사라지는 중에 다시 들어오면 그대로 남는다', () {
      final field = _field(<LobbyPlayerView>[_player('a')]);
      addTearDown(field.dispose);
      field.sync(const <LobbyPlayerView>[], room: 'A');
      _run(field, .1);
      field.sync(<LobbyPlayerView>[_player('a')], room: 'A');
      _run(field, 1);
      expect(field.present.single.player.id, 'a');
    });

    test('방이 바뀌면 앞 방 사람을 치운다', () {
      final field = _field(<LobbyPlayerView>[_player('a')]);
      addTearDown(field.dispose);
      field.sync(const <LobbyPlayerView>[], room: 'B');
      expect(field.floaters, isEmpty);
    });
  });

  testWidgets('입장 화면에서만 이름표에 내보내기가 붙고, 나간 사람은 사라진다', (tester) async {
    tester.view.physicalSize = _size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    // 숨은 자리 배치 층에도 같은 이름이 있어 떠다니는 이름표만 찾습니다.
    Finder tag(String name) => find.descendant(
      of: find.byType(TabletLobbyFloatLayer),
      matching: find.text(name),
    );
    final removed = <String>[];
    await tester.pumpWidget(
      _lobby(<LobbyPlayerView>[
        _player('a'),
        _player('b', character: 1),
      ], onRemove: (player) => removed.add(player.id)),
    );
    await tester.pump(const Duration(milliseconds: 600));
    expect(tag('사람a'), findsOneWidget);
    expect(find.bySemanticsLabel('사람a 내보내기'), findsNothing);

    await tester.tap(find.byKey(const ValueKey('lobby-room-code')));
    for (var i = 0; i < 80; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    await tester.tap(find.bySemanticsLabel('사람a 내보내기'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('내보내기'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(removed, <String>['a']);

    await tester.pumpWidget(
      _lobby(<LobbyPlayerView>[_player('b', character: 1)]),
    );
    await tester.pump(const Duration(milliseconds: 400));
    expect(tag('사람a'), findsNothing);
    expect(tag('사람b'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  group('큰 캐릭터 그림', () {
    final player = _player('a');
    final provider = AssetImage(player.floatAsset!);

    setUp(() => imageCache.clear());
    tearDown(() => imageCache.clear());

    /// 그림이 메모리에 남아 있는지입니다.
    Future<bool> kept(WidgetTester tester) async {
      final key = await tester.runAsync(
        () => provider.obtainKey(ImageConfiguration.empty),
      );
      final status = imageCache.statusForKey(key!);
      return status.live || status.keepAlive || status.pending;
    }

    /// 그림 파일을 실제로 읽을 시간을 줍니다.
    Future<void> load(WidgetTester tester, bool Function() ready) async {
      for (var i = 0; i < 50 && !ready(); i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump();
      }
      expect(ready(), isTrue);
    }

    LobbyFloatImages lobbyImages(WidgetTester tester) => tester
        .widget<TabletLobbyFloatLayer>(find.byType(TabletLobbyFloatLayer))
        .images;

    testWidgets('게임이 로비를 덮으면 놓고, 돌아오면 다시 보인다', (tester) async {
      tester.view.physicalSize = _size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(_lobby(<LobbyPlayerView>[player]));
      final images = lobbyImages(tester);
      await load(tester, () => images.imageOf(player) != null);
      expect(await kept(tester), isTrue);

      final navigator = tester.state<NavigatorState>(find.byType(Navigator));
      navigator.push(
        PageRouteBuilder<void>(
          pageBuilder: (_, _, _) => const ColoredBox(color: Color(0xFF000000)),
        ),
      );
      await tester.pump();
      expect(images.imageOf(player), isNotNull, reason: '아직 로비가 보이는 중');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump();
      expect(images.imageOf(player), isNull);
      expect(await kept(tester), isFalse, reason: '보관함에도 남지 않는다');

      navigator.pop();
      await tester.pump();
      await load(tester, () => images.imageOf(player) != null);
      expect(tester.takeException(), isNull);
    });

    testWidgets('창처럼 로비가 비치는 화면이 뜨면 놓지 않는다', (tester) async {
      tester.view.physicalSize = _size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(_lobby(<LobbyPlayerView>[player]));
      final images = lobbyImages(tester);
      await load(tester, () => images.imageOf(player) != null);
      showDialog<void>(
        context: tester.element(find.byType(TabletLobbyPrototype)),
        builder: (_) => const SizedBox.shrink(),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(images.imageOf(player), isNotNull);
    });

    testWidgets('같은 그림을 쓰는 화면이 남아 있으면 함께 쓰다가 마지막에 놓는다', (tester) async {
      final lobby = LobbyFloatImages();
      final seat = LobbyFloatImages();
      lobby.sync(<LobbyPlayerView>[player], ImageConfiguration.empty);
      seat.sync(<LobbyPlayerView>[player], ImageConfiguration.empty);
      await load(
        tester,
        () => lobby.imageOf(player) != null && seat.imageOf(player) != null,
      );
      expect(lobby.imageOf(player)!.isCloneOf(seat.imageOf(player)!), isTrue);

      lobby.sync(const <LobbyPlayerView>[], ImageConfiguration.empty);
      await tester.pump();
      expect(lobby.imageOf(player), isNull);
      expect(await kept(tester), isTrue);

      // 로비가 다시 보이면 새로 읽지 않고 남아 있는 그림을 바로 씁니다.
      lobby.sync(<LobbyPlayerView>[player], ImageConfiguration.empty);
      expect(lobby.imageOf(player)!.isCloneOf(seat.imageOf(player)!), isTrue);

      lobby.dispose();
      seat.dispose();
      await tester.pump();
      expect(await kept(tester), isFalse);
    });
  });
}
