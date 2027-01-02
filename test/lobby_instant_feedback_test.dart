import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project00/platform/home/collection/lobby_collection_controller.dart';
import 'package:project00/platform/home/collection/lobby_collection_gateway.dart';
import 'package:project00/platform/home/collection/lobby_progress.dart';
import 'package:project00/platform/home/newgui/common/lobby_canvas.dart';
import 'package:project00/platform/home/newgui/common/lobby_collection_strings.dart';
import 'package:project00/platform/home/newgui/common/lobby_game_cover.dart';
import 'package:project00/platform/home/newgui/common/lobby_models.dart';
import 'package:project00/platform/home/newgui/common/phone_home_strings.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_challenge_pane.dart';
import 'package:project00/platform/home/newgui/phone/phone_collection_session.dart';
import 'package:project00/platform/theme/lobby_prototype_style.dart';
import 'package:project00/platform/home/newgui/tablet/parts/tablet_lobby_seat_parts.dart';
import 'package:project00/platform/home/newgui/tablet/tablet_lobby_prototype.dart';
import 'package:project00/platform/home/newgui/tablet/tablet_lobby_seat_skin.dart';
import 'package:game_kit/player_layouts/player_layout_editor.dart';
import 'package:game_kit/player_layouts/player_layout_model.dart';
import 'package:project00/platform/home/room/services/room_view_service.dart';
import 'package:project00/preview/new_gui_tablet_lobby_preview.dart';

/// 누른 것이 서버를 기다리지 않고 바로 보이는지 확인합니다.
void main() {
  const claim = ValueKey<String>('phone-challenge-claim-firstWin');

  Future<(_Gateway, _Collection)> openChallenges(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final gateway = _Gateway();
    final collection = _Collection();
    final session = PhoneCollectionSession(
      gateway: gateway,
      collection: collection,
    );
    addTearDown(session.dispose);
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ko'),
        home: Scaffold(
          body: LobbyCanvas(
            design: LobbyProtoStyle.phoneCanvas,
            builder: (_, _) => SingleChildScrollView(
              child: ValueListenableBuilder<LobbyCollection>(
                valueListenable: collection,
                builder: (_, value, _) => PhoneChallengePane(
                  collection: value,
                  onClaim: session.actions(uid: null, nickname: '나').onClaim,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    return (gateway, collection);
  }

  testWidgets('해금하기는 서버 답이 오기 전에 바로 풀린다', (tester) async {
    final (gateway, collection) = await openChallenges(tester);
    await tester.tap(find.byKey(claim));
    await tester.pump();

    expect(gateway.requests, 1);
    expect(gateway.answer.isCompleted, isFalse);
    expect(find.byKey(claim), findsNothing);
    expect(find.text(PhoneHomeText.claimed), findsOneWidget);

    gateway.answer.complete(LobbyCollectionResult.done);
    await tester.pump(const Duration(seconds: 5));
    expect(find.text(PhoneHomeText.claimed), findsOneWidget);
    expect(collection.reads, 0, reason: '성공하면 다시 읽느라 기다리지 않습니다.');
  });

  testWidgets('저장하지 못하면 다시 잠그고 알려 준다', (tester) async {
    final (gateway, _) = await openChallenges(tester);
    await tester.tap(find.byKey(claim));
    await tester.pump();
    gateway.answer.complete(LobbyCollectionResult.failed);
    await tester.pump();
    await tester.pump();
    expect(find.byKey(claim), findsOneWidget);
    expect(find.text(LobbyChallengeText.claimFailed), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('답만 끊겼고 서버에 저장됐으면 풀린 채로 둔다', (tester) async {
    final (gateway, collection) = await openChallenges(tester);
    collection.saved = true;
    await tester.tap(find.byKey(claim));
    await tester.pump();
    gateway.answer.complete(LobbyCollectionResult.failed);
    await tester.pump();
    await tester.pump();
    expect(find.text(PhoneHomeText.claimed), findsOneWidget);
    expect(find.text(LobbyChallengeText.claimFailed), findsNothing);
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('태블릿에서 고른 뒤 밀어서 넘겨도 휴대폰 설명을 닫으라고 하지 않는다', (tester) async {
    tester.view.physicalSize = const Size(1194, 834);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final views = <RoomGameView>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TabletLobbyPrototype(
            games: previewLobbyGames,
            storeGames: previewStoreGames,
            players: const <LobbyPlayerView>[],
            roomCode: 'K7M2Q',
            selectedGameId: previewLobbyGames.first.id,
            startFromBoot: false,
            onViewGame: views.add,
          ),
        ),
      ),
    );
    Future<void> run(int frames) async {
      for (var i = 0; i < frames; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    await run(10);
    final other = find
        .byWidgetPredicate(
          (widget) => widget is LobbyGameCover && !widget.selected,
        )
        .hitTestable();
    await tester.tap(other.first);
    await run(30);
    expect(views.last.detail, isTrue);

    final from = views.length;
    final drag = await tester.startGesture(const Offset(600, 420));
    for (var i = 0; i < 10; i++) {
      await drag.moveBy(const Offset(-30, 0));
      await run(3);
    }
    await drag.up();
    // 가운데에 게임이 없으면 5초 뒤 가까운 게임을 데려옵니다.
    await run(160);
    expect(views.length, greaterThan(from), reason: '다른 게임으로 넘어가야 합니다.');
    expect(views.skip(from).every((view) => view.detail), isTrue);
  });

  testWidgets('내 자리 보기를 누르면 태블릿의 그 캐릭터만 크게 뛴다', (tester) async {
    tester.view.physicalSize = const Size(1194, 834);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final waving = ValueNotifier<Set<String>>(const <String>{});
    addTearDown(waving.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: PlayerLayoutEditor(
          skin: LobbySeatSkin(game: previewLobbyGames.first, waving: waving),
          initialLayout: PlayerLayoutModel(
            players: [
              for (var i = 0; i < 4; i++)
                PlayerLayoutPlayer(
                  uid: 'p$i',
                  nickname: '참가자$i',
                  characterId: 'frog',
                  seatIndex: i,
                ),
            ],
          ),
          onPrepare: (_) async => false,
          onComplete: (_) {},
          onCancel: () async => true,
        ),
      ),
    );
    await tester.pump();
    List<String> calling() => <String>[
      for (final card in tester.widgetList<LobbySeatCard>(
        find.byType(LobbySeatCard),
      ))
        if (card.calling) card.player.id,
    ];
    double width() => tester.getRect(find.text('참가자1')).width;
    final before = width();
    expect(calling(), isEmpty);
    waving.value = const <String>{'p1'};
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(calling(), <String>['p1']);
    expect(width(), greaterThan(before * 1.2));
    waving.value = const <String>{};
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(width(), closeTo(before, .5));
  });
}

final class _Gateway extends DisabledLobbyCollectionGateway {
  final Completer<LobbyCollectionResult> answer =
      Completer<LobbyCollectionResult>();
  int requests = 0;

  @override
  Future<LobbyCollectionResult> claim(LobbyChallenge challenge) {
    requests++;
    return answer.future;
  }
}

class _Collection extends LobbyCollectionController {
  _Collection() {
    value = _ready;
  }

  static const LobbyCollection _ready = LobbyCollection(
    record: LobbyPlayRecord(plays: 1, wins: 1),
  );

  /// 서버에 이미 저장됐는지입니다.
  bool saved = false;
  int reads = 0;

  @override
  Future<bool> refresh(String? uid) async {
    if (!value.unlocked.contains('icepop')) return true;
    reads++;
    value = saved ? _ready.copyWith(unlocked: const {'icepop'}) : _ready;
    return true;
  }
}
