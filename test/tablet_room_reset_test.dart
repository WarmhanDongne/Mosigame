import 'dart:async';

import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:project00/platform/home/gamelist/service/game_list_service.dart';
import 'package:project00/platform/home/room/models/room_player.dart';
import 'package:project00/platform/home/room/providers/room_provider.dart';
import 'package:project00/platform/home/room/services/controller_presence.dart';
import 'package:project00/platform/home/room/services/room_service.dart';
import 'package:project00/platform/home/tablet/widgets/tablet_room_panel.dart';

void main() {
  group('RoomProvider room command guard', () {
    test('초기화 연타는 현재 방을 한 번만 닫는다', () async {
      final closeCompleter = Completer<void>();
      final service = _FakeRoomService(closeCompleter: closeCompleter);
      final provider = _provider(service)..roomCode = 'ABCDE';

      final first = provider.closeRoom();
      final second = provider.closeRoom();

      expect(service.closeCalls, 1);
      expect(provider.isLoading, isTrue);

      closeCompleter.complete();
      await Future.wait([first, second]);

      expect(service.closeCalls, 1);
      expect(provider.roomCode, isNull);
      expect(provider.isLoading, isFalse);
      provider.dispose();
    });

    test('게임 선택 저장은 방 로딩을 켜지 않고 뒤따른 초기화를 순서대로 실행한다', () async {
      final selectionCompleter = Completer<void>();
      final closeCompleter = Completer<void>();
      final service = _FakeRoomService(
        selectionCompleter: selectionCompleter,
        closeCompleter: closeCompleter,
      );
      final provider = _provider(service)..roomCode = 'ABCDE';

      final selection = provider.selectGame('russian_roulette');
      await Future<void>.delayed(Duration.zero);

      expect(provider.isSelectingGame, isTrue);
      expect(provider.isLoading, isFalse);
      expect(service.selectCalls, 1);

      final reset = provider.closeRoom();
      await Future<void>.delayed(Duration.zero);

      expect(provider.isLoading, isTrue);
      expect(service.closeCalls, 0);

      selectionCompleter.complete();
      expect(await selection, isTrue);
      await Future<void>.delayed(Duration.zero);
      expect(service.closeCalls, 1);

      closeCompleter.complete();
      await reset;
      expect(provider.roomCode, isNull);
      provider.dispose();
    });

    // [room create test]
    test('방이 있는 동안에는 새 초대 코드를 만들지 않는다', () async {
      final service = _FakeRoomService();
      final provider = _provider(service)..roomCode = 'ABCDE';

      await provider.createRoom();

      expect(service.createCalls, 0);
      expect(service.closeCalls, 0);
      expect(provider.roomCode, 'ABCDE');
      provider.dispose();
    });

    test('방 생성 재시도는 같은 작업 ID를 재사용한다', () async {
      final service = _FakeRoomService(failFirstCreate: true);
      final provider = _provider(service);

      await provider.createRoom();
      expect(provider.roomCode, isNull);
      await provider.createRoom();

      expect(service.createOperationIds, hasLength(2));
      expect(service.createOperationIds[0], isNotNull);
      expect(service.createOperationIds[1], service.createOperationIds[0]);
      expect(provider.roomCode, 'NEW12');
      provider.dispose();
    });

    //[delete wrong room]
    test('이전 방의 늦은 정리 요청은 현재 방을 지우지 않는다', () {
      final provider = _provider(_FakeRoomService())..roomCode = 'NEW12';

      provider.clearRoom(expectedRoomCode: 'OLD12');

      expect(provider.roomCode, 'NEW12');
      provider.dispose();
    });
  });

  group('TabletRoomPanel Figma state flow', () {
    testWidgets('게임 선택 저장 중에도 초기화 버튼 모양을 활성 상태로 유지한다', (tester) async {
      final selectionCompleter = Completer<void>();
      final service = _FakeRoomService(selectionCompleter: selectionCompleter);
      final provider = _provider(service)
        ..roomCode = 'ABCDE'
        ..players = const [
          RoomPlayer(
            uid: 'one',
            nickname: '친구1',
            characterId: 'burger',
            seatIndex: 0,
            isConnected: true,
            role: 'player',
            status: 'active',
            penaltyAttemptCount: 0,
          ),
        ];
      await _pumpPanel(tester, provider);

      final selection = provider.selectGame('russian_roulette');
      await tester.pump();

      expect(provider.isSelectingGame, isTrue);
      expect(provider.isLoading, isFalse);
      expect(
        tester
            .widget<MosiButton>(find.byKey(const Key('room-reset-button')))
            .onPressed,
        isNotNull,
      );

      selectionCompleter.complete();
      expect(await selection, isTrue);
      await tester.pump();
      provider.dispose();
    });

    testWidgets('room primary action follows the selected game theme', (
      tester,
    ) async {
      final provider = _provider(_FakeRoomService());
      const firstBackground = Color(0xFFE9C44A);
      const firstForeground = Color(0xFF0E0A3D);
      const secondBackground = Color(0xFFE85D68);
      const secondForeground = Color(0xFFFFFFFF);

      await _pumpPanel(
        tester,
        provider,
        startBackground: firstBackground,
        startForeground: firstForeground,
      );
      MosiButton invite() => tester.widget<MosiButton>(
        find.byKey(const Key('room-invite-button')),
      );
      expect(invite().background, firstBackground);
      expect(invite().foreground, firstForeground);

      await _pumpPanel(
        tester,
        provider,
        startBackground: secondBackground,
        startForeground: secondForeground,
      );
      expect(invite().background, secondBackground);
      expect(invite().foreground, secondForeground);
      provider.dispose();
    });

    testWidgets('초대하기는 카드를 하얗게 비우고 점을 돌리다가 방이 생기면 QR로 모은다', (tester) async {
      final create = Completer<String>();
      final provider = _provider(_FakeRoomService(createCompleter: create));
      await _pumpPanel(tester, provider);
      const creating = Key('room-creating-cover');
      expect(find.byKey(creating), findsNothing);

      await tester.tap(find.text('초대하기'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      // 응답이 없는 동안은 몇 초가 지나도 하얀 카드와 로딩 점이 그대로입니다.
      await tester.pump(const Duration(seconds: 3));
      expect(find.byKey(creating), findsOneWidget);
      expect(find.text('방을 만들고 있어요'), findsOneWidget);
      // 하얀 카드는 안쪽 여백까지 포함해 블록 전체 크기입니다.
      expect(
        tester.getSize(find.byKey(creating)),
        tester.getSize(find.byType(MosiBox)),
      );
      // 초대하기에는 무늬 덮개를 쓰지 않습니다.
      expect(find.byKey(const Key('room-panel-reveal')), findsNothing);

      create.complete('NEW12');
      await tester.pump();
      // 방 생성 최소 표시 시간(900ms)과 조립 시작을 기다립니다.
      await tester.pump(const Duration(milliseconds: 1000));
      await tester.pump(const Duration(milliseconds: 300));
      // 방 코드가 먼저 비치지 않고, 조립 연출 중에는 숨겨져 있어야 합니다.
      final codeOpacity = tester.widget<Opacity>(
        find.ancestor(
          of: find.byKey(const Key('room-code-display')),
          matching: find.byType(Opacity),
        ),
      );
      expect(codeOpacity.opacity, 0);

      await tester.pumpAndSettle();
      expect(provider.roomCode, 'NEW12');
      expect(find.byKey(creating), findsNothing);
      expect(find.byKey(const Key('room-qr-logo')), findsOneWidget);
      expect(find.byKey(const Key('room-code-display')), findsOneWidget);
      provider.dispose();
    });

    testWidgets('초기화도 응답이 올 때까지 덮여 있다가 응답이 오면 걷힌다', (tester) async {
      final close = Completer<void>();
      final provider = _provider(_FakeRoomService(closeCompleter: close))
        ..roomCode = 'ABCDE';
      await _pumpPanel(tester, provider);
      expect(find.byKey(const Key('room-panel-reveal')), findsNothing);

      await tester.tap(find.text('초기화'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(seconds: 3));
      expect(find.byKey(const Key('room-panel-reveal')), findsOneWidget);

      close.complete();
      await tester.pumpAndSettle();
      // 닫기가 확인되면 바로 새 방을 만듭니다.
      expect(provider.roomCode, 'NEW12');
      expect(find.byKey(const Key('room-panel-reveal')), findsNothing);
      provider.dispose();
    });

    testWidgets('방 생성 실패는 다시 시도 카드로 보여 주고 재시도 성공 시 지운다', (tester) async {
      final service = _FakeRoomService(failFirstCreate: true);
      final provider = _provider(service);
      await _pumpPanel(tester, provider);
      await tester.tap(find.text('초대하기'));
      await tester.pumpAndSettle();
      expect(provider.roomCode, isNull);
      expect(find.byKey(const Key('room-create-failed-cover')), findsOneWidget);
      expect(find.text('방을 만들지 못했어요'), findsOneWidget);
      expect(
        tester
            .widget<MosiBalancedText>(
              find.byKey(const Key('room-create-error')),
            )
            .data,
        provider.errorMessage,
      );
      await tester.tap(find.byKey(const Key('room-create-retry')));
      await tester.pumpAndSettle();
      expect(provider.roomCode, 'NEW12');
      expect(find.byKey(const Key('room-create-error')), findsNothing);
      expect(find.byKey(const Key('room-create-failed-cover')), findsNothing);
      expect(service.createOperationIds[1], service.createOperationIds[0]);
      provider.dispose();
    });

    testWidgets('연결이 끊긴 참가자만 명단에 상태를 표시한다', (tester) async {
      final service = _FakeRoomService();
      final provider = _provider(service)
        ..roomCode = 'ABCDE'
        ..players = const [
          RoomPlayer(
            uid: 'online-player',
            nickname: '대학원생',
            characterId: 'cat',
            isConnected: true,
            seatIndex: 1,
            role: 'player',
            status: 'active',
            penaltyAttemptCount: 0,
          ),
          RoomPlayer(
            uid: 'offline-player',
            nickname: '학부생',
            characterId: 'shark',
            isConnected: false,
            seatIndex: 0,
            role: 'player',
            status: 'active',
            penaltyAttemptCount: 0,
          ),
        ];

      final semantics = tester.ensureSemantics();
      await _pumpPanel(tester, provider);

      expect(find.text('학부생'), findsOneWidget);
      // 상태는 이름 옆 알약이 아니라 얼굴에 담깁니다. 글자가 없으므로
      // 화면을 읽어 주는 문구로 확인합니다.
      expect(find.bySemanticsLabel('연결 끊김'), findsOneWidget);
      expect(find.text('연결 끊김'), findsNothing);
      // 정상 연결 참가자에게는 아무 상태도 붙이지 않습니다.
      expect(find.text('대학원생'), findsOneWidget);
      expect(find.text('준비 완료'), findsNothing);
      expect(find.bySemanticsLabel('방금 들어옴'), findsNothing);
      semantics.dispose();
      provider.dispose();
    });

    testWidgets('방금 들어온 참가자는 얼굴에만 표시하고 이름 자리를 줄이지 않는다', (tester) async {
      final provider = _provider(_FakeRoomService())
        ..roomCode = 'ABCDE'
        ..players = [
          RoomPlayer(
            uid: 'new-player',
            nickname: '김진성최고',
            characterId: 'frog',
            isConnected: true,
            seatIndex: 0,
            role: 'player',
            status: 'active',
            joinedAt: DateTime.now(),
            penaltyAttemptCount: 0,
          ),
        ];
      final semantics = tester.ensureSemantics();
      await _pumpPanel(tester, provider);
      await tester.pumpAndSettle();

      // NEW 글자 대신 얼굴 표시와 읽어 주는 문구만 남습니다.
      expect(find.text('NEW'), findsNothing);
      expect(find.bySemanticsLabel('방금 들어옴'), findsOneWidget);
      // 상태 칸(82px)이 없어져 이름이 줄 안쪽을 거의 다 씁니다.
      expect(
        tester
            .getSize(find.byKey(const ValueKey('player-nickname-new-player')))
            .width,
        greaterThan(150),
      );
      semantics.dispose();
      provider.dispose();
    });

    testWidgets('연결 상태가 바뀌어도 내보내기 단추와 이름 자리는 그대로다', (tester) async {
      RoomPlayer player(bool connected) => RoomPlayer(
        uid: 'toggle-player',
        nickname: '긴닉네임플레이어',
        characterId: 'frog',
        isConnected: connected,
        seatIndex: 0,
        role: 'player',
        status: 'active',
        penaltyAttemptCount: 0,
      );
      final provider = _provider(_FakeRoomService())
        ..roomCode = 'ABCDE'
        ..players = [player(true)];
      final semantics = tester.ensureSemantics();
      await _pumpPanel(tester, provider);
      await tester.pumpAndSettle();
      final close = find.byTooltip('내보내기');
      final name = find.text('긴닉네임플레이어');
      final closeRect = tester.getRect(close);
      final nameLeft = tester.getRect(name).left;

      provider
        ..players = [player(false)]
        ..notifyListeners();
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('연결 끊김'), findsOneWidget);
      expect(tester.getRect(close), closeRect);
      expect(tester.getRect(name).left, nameLeft);

      provider
        ..players = [player(true)]
        ..notifyListeners();
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('연결 끊김'), findsNothing);
      expect(tester.getRect(close), closeRect);
      semantics.dispose();
      provider.dispose();
    });

    testWidgets('좁은 폭과 큰 글자에서도 끊김 표시가 행 배치를 바꾸지 않는다', (tester) async {
      RoomPlayer player(bool connected) => RoomPlayer(
        uid: 'responsive-player',
        nickname: '아주긴닉네임플레이어',
        characterId: 'frog',
        isConnected: connected,
        seatIndex: 0,
        role: 'player',
        status: 'active',
        penaltyAttemptCount: 0,
      );

      // 실제 태블릿 로비에서 사용하는 패널 최소 폭(약 290px)부터 확인합니다.
      // 250px 이하는 QR/방 코드 헤더 자체의 지원 폭 밖이라 이 행 테스트와 분리합니다.
      for (final width in [290.0, 310.0, 380.0]) {
        for (final textScale in [1.0, 1.4]) {
          final provider = _provider(_FakeRoomService())
            ..roomCode = 'ABCDE'
            ..players = [player(true)];
          await _pumpPanel(
            tester,
            provider,
            width: width,
            textScale: textScale,
          );
          await tester.pumpAndSettle();
          final close = find.byTooltip('내보내기');
          final name = find.text('아주긴닉네임플레이어');
          final closeRect = tester.getRect(close);
          final nameLeft = tester.getRect(name).left;

          provider
            ..players = [player(false)]
            ..notifyListeners();
          await tester.pumpAndSettle();

          expect(tester.getRect(close), closeRect);
          expect(tester.getRect(name).left, nameLeft);
          expect(tester.takeException(), isNull);
          provider.dispose();
        }
      }
    });

    testWidgets('기기 크기별로 참가자 네 명을 스크롤 없이 고정 배치한다', (tester) async {
      RoomPlayer player(int index) => RoomPlayer(
        uid: 'fixed-player-$index',
        nickname: '플레이어$index',
        characterId: 'frog',
        isConnected: true,
        seatIndex: index,
        role: 'player',
        status: 'active',
        penaltyAttemptCount: 0,
      );

      for (final size in const [
        Size(264, 480),
        Size(300, 600),
        Size(310, 800),
      ]) {
        final provider = _provider(_FakeRoomService())
          ..roomCode = 'ABCDE'
          ..players = List.generate(4, player);
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SizedBox(
                width: size.width,
                height: size.height,
                child: TabletRoomPanel(provider: provider, onStart: () {}),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final listFinder = find.byKey(const Key('room-player-list-scroll'));
        final listRect = tester.getRect(listFinder);
        final scrollable = tester.state<ScrollableState>(
          find.descendant(of: listFinder, matching: find.byType(Scrollable)),
        );
        expect(
          scrollable.position.maxScrollExtent,
          0,
          reason:
              '$size viewport=${scrollable.position.viewportDimension} '
              'pixels=${scrollable.position.pixels} '
              'min=${scrollable.position.minScrollExtent}',
        );
        for (var index = 0; index < 4; index += 1) {
          final rowRect = tester.getRect(
            find.byKey(ValueKey('room-player-fixed-player-$index')),
          );
          expect(
            rowRect.top,
            greaterThanOrEqualTo(listRect.top),
            reason: '$size',
          );
          expect(
            rowRect.bottom,
            lessThanOrEqualTo(listRect.bottom),
            reason: '$size',
          );
        }

        final qrFinder = find.descendant(
          of: find.byKey(const Key('active-room-qr-expand')),
          matching: find.byType(RoomQrCard),
        );
        final fourPlayerQrRect = tester.getRect(qrFinder);
        final fourPlayerListRect = tester.getRect(listFinder);

        provider
          ..players = [player(0)]
          ..notifyListeners();
        await tester.pumpAndSettle();

        expect(tester.getRect(qrFinder), fourPlayerQrRect, reason: '$size');
        expect(tester.getRect(listFinder), fourPlayerListRect, reason: '$size');
        expect(tester.takeException(), isNull, reason: '$size');
        await tester.pumpWidget(const SizedBox.shrink());
        provider.dispose();
      }
    });

    testWidgets('참가자는 오른쪽에서 들어오고 퇴장할 때 오른쪽으로 사라진다', (tester) async {
      final provider = _provider(_FakeRoomService())..roomCode = 'ABCDE';
      await _pumpPanel(tester, provider);

      provider.players = const [
        RoomPlayer(
          uid: 'animated-player',
          nickname: '애니메이션 플레이어',
          characterId: 'frog',
          isConnected: true,
          seatIndex: 0,
          role: 'player',
          status: 'active',
          penaltyAttemptCount: 0,
        ),
      ];
      provider.notifyListeners();
      await tester.pump();

      final motionFinder = find.byKey(
        const ValueKey('room-player-motion-animated-player'),
      );
      expect(find.text('애니메이션 플레이어'), findsOneWidget);
      expect(
        tester.widget<Transform>(motionFinder).transform.getTranslation().x,
        greaterThan(0),
      );

      // 들어오는 도중에는 오른쪽에서 왼쪽으로 계속 다가옵니다.
      await tester.pump(const Duration(milliseconds: 120));
      final midway = tester
          .widget<Transform>(motionFinder)
          .transform
          .getTranslation()
          .x;
      expect(midway, greaterThan(0));

      await tester.pump(_playerEntranceTestDuration);
      expect(
        tester.widget<Transform>(motionFinder).transform.getTranslation().x,
        0,
      );

      provider.players = const [];
      provider.notifyListeners();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 130));

      expect(find.text('애니메이션 플레이어'), findsOneWidget);
      expect(
        tester.widget<Transform>(motionFinder).transform.getTranslation().x,
        greaterThan(0),
      );
      expect(find.byKey(const Key('room-waiting-for-players')), findsNothing);

      await tester.pump(const Duration(milliseconds: 130));
      await tester.pump();
      expect(find.text('애니메이션 플레이어'), findsNothing);
      // 마지막 참가자가 나가면 QR 카드는 그대로 두고 '기다리는 중' 안내로 돌아갑니다.
      expect(find.byKey(const Key('room-waiting-for-players')), findsOneWidget);
      provider.dispose();
    });

    testWidgets('새 참가자가 앞에 추가돼도 기존 참가자는 다시 등장하지 않는다', (tester) async {
      RoomPlayer player(String uid) => RoomPlayer(
        uid: uid,
        nickname: uid,
        characterId: 'frog',
        isConnected: true,
        seatIndex: 0,
        role: 'player',
        status: 'active',
        penaltyAttemptCount: 0,
      );
      final provider = _provider(_FakeRoomService())..roomCode = 'ABCDE';
      await _pumpPanel(tester, provider);
      provider
        ..players = [player('existing')]
        ..notifyListeners();
      await tester.pumpAndSettle();
      double offset(String uid) => tester
          .widget<Transform>(find.byKey(ValueKey('room-player-motion-$uid')))
          .transform
          .getTranslation()
          .x;
      expect(offset('existing'), 0);

      provider
        ..players = [player('new'), player('existing')]
        ..notifyListeners();
      await tester.pump();
      expect(offset('existing'), 0);
      // 새 슬롯의 높이가 0인 첫 프레임에는 Sliver가 자식을 아직 배치하지 않습니다.
      await tester.pump(const Duration(milliseconds: 16));
      expect(offset('new'), greaterThan(0));
      await tester.pump(const Duration(milliseconds: 120));
      expect(offset('existing'), 0);
      expect(offset('new'), greaterThan(0));
      await tester.pumpAndSettle();
      provider.notifyListeners();
      await tester.pump();
      expect(offset('existing'), 0);
      expect(offset('new'), 0);
      await tester.pumpWidget(const SizedBox.shrink());
      provider.dispose();
    });

    testWidgets('내보내기는 해당 참가자만 로딩하고 초기화를 실행하지 않는다', (tester) async {
      final removeCompleter = Completer<void>();
      final service = _FakeRoomService(removeCompleter: removeCompleter);
      final provider = _provider(service)
        ..roomCode = 'ABCDE'
        ..players = const [
          RoomPlayer(
            uid: 'player-1',
            nickname: '플레이어1',
            characterId: 'frog',
            isConnected: true,
            seatIndex: 0,
            role: 'player',
            status: 'active',
            penaltyAttemptCount: 0,
          ),
        ];
      await _pumpPanel(tester, provider);

      await tester.tap(find.byTooltip('내보내기'));
      await tester.pump();

      expect(service.removeCalls, 1);
      expect(service.closeCalls, 0);
      expect(provider.isLoading, isFalse);
      expect(provider.isRemovingPlayer('player-1'), isTrue);
      expect(find.byType(MosiLoadingDots), findsOneWidget);

      await tester.tap(find.text('초기화'));
      await tester.pump();
      expect(service.closeCalls, 0);

      removeCompleter.complete();
      await tester.pumpAndSettle();
      expect(provider.isRemovingPlayer('player-1'), isFalse);
      provider.dispose();
    });

    testWidgets('초대 모드 초기화는 기존 방을 닫고 새 방을 만든다', (tester) async {
      final service = _FakeRoomService();
      final provider = _provider(service)..roomCode = 'ABCDE';
      await _pumpPanel(tester, provider);

      expect(find.byKey(const Key('room-waiting-for-players')), findsOneWidget);
      expect(find.text('초기화'), findsOneWidget);

      await tester.tap(find.text('초기화'));
      await tester.pump();
      expect(service.closeCalls, 1);

      await tester.pumpAndSettle();
      expect(service.createCalls, 1);
      expect(provider.roomCode, 'NEW12');
      // 구성원 없음 화면을 거치지 않고 새 방 QR이 나옵니다.
      expect(find.text('초대하기'), findsNothing);
      expect(find.byKey(const Key('room-qr-logo')), findsOneWidget);
      provider.dispose();
    });

    testWidgets('구성원 참여 후 초기화도 기존 방을 닫고 새 방을 만든다', (tester) async {
      final service = _FakeRoomService();
      final provider = _provider(service)
        ..roomCode = 'ABCDE'
        ..players = const [
          RoomPlayer(
            uid: 'player-1',
            nickname: '플레이어1',
            characterId: 'frog',
            isConnected: true,
            seatIndex: 0,
            role: 'player',
            status: 'active',
            penaltyAttemptCount: 0,
          ),
        ];
      await _pumpPanel(tester, provider);

      expect(find.text('1 / 8'), findsOneWidget);

      await tester.tap(find.text('초기화'));
      await tester.pumpAndSettle();

      expect(service.closeCalls, 1);
      expect(service.createCalls, 1);
      expect(provider.roomCode, 'NEW12');
      expect(provider.players, isEmpty);
      provider.dispose();
    });

    testWidgets('구성원 참여 후 작은 QR을 누르면 전체 화면 안내를 연다', (tester) async {
      final service = _FakeRoomService();
      final provider = _provider(service)
        ..roomCode = 'ABCDE'
        ..players = const [
          RoomPlayer(
            uid: 'player-1',
            nickname: '플레이어1',
            characterId: 'frog',
            isConnected: true,
            seatIndex: 0,
            role: 'player',
            status: 'active',
            penaltyAttemptCount: 0,
          ),
        ];
      await _pumpPanel(tester, provider);

      await tester.tap(find.byKey(const Key('active-room-qr-expand')));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('full-screen-room-qr-overlay')),
        findsOneWidget,
      );
      expect(find.text('참여 QR'), findsNothing);
      expect(find.text('ABCDE'), findsNWidgets(2));
      for (final text in ['JOIN ROOM', '방 코드', 'QR을 스캔하거나 방 코드를 입력하세요.']) {
        final style = DefaultTextStyle.of(
          tester.element(find.text(text)),
        ).style;
        expect(style.decoration, isNot(TextDecoration.underline), reason: text);
      }
      expect(
        tester.getSize(find.byKey(const Key('full-screen-room-qr'))).width,
        greaterThan(92),
      );
      expect(service.createCalls, 0);
      expect(service.closeCalls, 0);

      await tester.tap(find.byTooltip('QR 전체화면 닫기'));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('full-screen-room-qr-overlay')),
        findsNothing,
      );
      provider.dispose();
    });

    // 시안은 참가자 유무와 관계없이 같은 크기의 QR 하나를 둡니다. 그래서
    // 초대 상태에서도 QR을 눌러 크게 볼 수 있습니다.
    testWidgets('구성원이 없을 때도 초대 QR을 눌러 확대할 수 있다', (tester) async {
      final service = _FakeRoomService();
      final provider = _provider(service)..roomCode = 'ABCDE';
      await _pumpPanel(tester, provider);

      expect(find.byKey(const Key('active-room-qr-expand')), findsNothing);
      await tester.tap(find.byKey(const Key('invite-room-qr-expand')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('full-screen-room-qr-overlay')),
        findsOneWidget,
      );
      expect(service.createCalls, 0);
      expect(service.closeCalls, 0);
      provider.dispose();
    });
  });
}

const _playerEntranceTestDuration = Duration(milliseconds: 560);

RoomProvider _provider(_FakeRoomService service) =>
    RoomProvider(service: service, gameService: _FakeGameService());

Future<void> _pumpPanel(
  WidgetTester tester,
  RoomProvider provider, {
  Color coverGemColor = MosiColors.navy,
  Color startBackground = MosiColors.lime,
  Color startForeground = MosiColors.navy,
  double width = 310,
  double textScale = 1,
}) {
  return tester.pumpWidget(
    MaterialApp(
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: Scaffold(
        body: SizedBox(
          width: width,
          height: 800,
          child: TabletRoomPanel(
            provider: provider,
            coverGemColor: coverGemColor,
            startBackground: startBackground,
            startForeground: startForeground,
          ),
        ),
      ),
    ),
  );
}

class _FakeRoomService implements RoomService {
  _FakeRoomService({
    this.closeCompleter,
    this.selectionCompleter,
    this.removeCompleter,
    this.createCompleter,
    this.failFirstCreate = false,
  });

  final Completer<void>? closeCompleter;
  final Completer<void>? selectionCompleter;
  final Completer<void>? removeCompleter;
  final Completer<String>? createCompleter;
  final bool failFirstCreate;
  int closeCalls = 0;
  int selectCalls = 0;
  int removeCalls = 0;
  int createCalls = 0;
  final List<String?> createOperationIds = [];

  @override
  Future<void> closeControllerRoom(String roomCode) {
    closeCalls += 1;
    return closeCompleter?.future ?? Future<void>.value();
  }

  @override
  Future<void> selectGame({required String roomCode, String? gameId}) {
    selectCalls += 1;
    return selectionCompleter?.future ?? Future<void>.value();
  }

  @override
  Future<String> createRoom({String? operationId}) async {
    createCalls += 1;
    createOperationIds.add(operationId);
    if (failFirstCreate && createCalls == 1) {
      throw StateError('response lost');
    }
    return createCompleter?.future ?? 'NEW12';
  }

  @override
  Future<void> removePlayer(String roomCode, String userUid) {
    removeCalls += 1;
    return removeCompleter?.future ?? Future<void>.value();
  }

  @override
  Stream<DatabaseEvent> watchRoom(String roomCode) => const Stream.empty();

  @override
  Stream<List<RoomPlayer>> watchRoomPlayers(
    String roomCode, {
    bool observeCurrent = false,
    String? ownUid,
  }) => const Stream.empty();

  @override
  Stream<String?> watchRoomStatus(String roomCode) => const Stream.empty();

  @override
  Stream<ControllerPresence> watchControllerPresence(String roomCode) =>
      const Stream.empty();

  @override
  Stream<bool> watchRoomExists(String roomCode) => const Stream.empty();

  @override
  Stream<bool> watchServerConnection() => const Stream.empty();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeGameService implements GameService {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
