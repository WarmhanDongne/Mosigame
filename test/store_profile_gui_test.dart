import 'dart:async';
// ignore: depend_on_referenced_packages
import 'package:firebase_core_platform_interface/test.dart';
// ignore: depend_on_referenced_packages
import 'package:firebase_auth_platform_interface/firebase_auth_platform_interface.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:game_kit/mosi_ui/mosi_game_art.dart';
import 'package:game_kit/mosi_ui/mosi_game_modal.dart';
import 'package:game_kit/models/game_room_context.dart';
import 'package:game_kit/firebase/firebase_backend.dart';
import 'package:game_kit/sound/providers/sound_provider.dart';
import 'package:game_kit/tablet/widgets/game_settings_dialog.dart';
import 'package:project00/platform/auth/services/auth_service.dart';
import 'package:project00/platform/home/gamelist/models/game_info.dart';
import 'package:project00/platform/home/gamelist/provider/game_list_provider.dart';
import 'package:project00/platform/home/gamelist/service/game_list_service.dart';
import 'package:project00/platform/home/store/screens/tablet_store_screen.dart';
import 'package:project00/platform/home/store/screens/tablet_store_game_detail.dart';
import 'package:project00/platform/home/store/store_motion.dart';
import 'package:project00/platform/profile/providers/profile_update_controller.dart';
import 'package:project00/platform/profile/widgets/phone_profile_menu.dart';
import 'package:project00/platform/profile/widgets/tablet_profile.dart';
import 'package:project00/platform/theme/platform_paints.dart';
import 'package:project00/platform/theme/platform_theme.dart';
import 'package:project00/platform/theme/seasonal_theme_schedule.dart';
import 'package:project00/platform/theme/special_day_theme.dart';
import 'package:project00/platform/theme/special_day_theme_widgets.dart';
import 'package:project00/platform/widgets/platform_popover.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'support/firebase_test_bootstrap.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  TestFirebaseCoreHostApi.setUp(_FirebaseCore());
  setUpAll(initializeFirebaseAppsForTest);
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    ProfileUpdateController.instance.resetForTest();
  });

  testWidgets('공용 프로필 메뉴는 닉네임 실패 초안을 보존하고 자동 재시도한다', (tester) async {
    final auth = _Auth();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: PhoneProfileMenu(authService: auth)),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('닉네임'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '빠른적용');
    await tester.tap(find.text('저장'));
    await tester.pump();

    expect(auth.profileUpdates, 1);
    expect(ProfileUpdateController.instance.pendingFor(null)?.nickname, '빠른적용');
    expect(ProfileUpdateController.instance.isSaving, isTrue);

    auth.profileUpdate.completeError(
      const AuthServiceException('unavailable', '연결 실패'),
    );
    await tester.pump();
    expect(ProfileUpdateController.instance.isSaving, isTrue);
    expect(find.textContaining('연결 실패'), findsOneWidget);
    expect(find.byType(SnackBar), findsOneWidget);
    expect(find.byType(SnackBarAction), findsNothing);

    auth.profileUpdate = Completer<void>();
    await tester.pump(const Duration(seconds: 1));
    expect(auth.profileUpdates, 2);
    auth.profileUpdate.complete();
    await tester.pumpAndSettle();
    expect(ProfileUpdateController.instance.status, ProfileUpdateStatus.idle);
    expect(tester.takeException(), isNull);
  });

  testWidgets('공용 프로필 메뉴는 로그아웃 중 중복 요청을 막고 실패 후 재시도한다', (tester) async {
    final messenger = tester.binding.defaultBinaryMessenger;
    const channel =
        'dev.flutter.pigeon.firebase_auth_platform_interface.FirebaseAuthHostApi.signOut';
    var response = Completer<ByteData?>();
    var calls = 0;
    messenger.setMockMessageHandler(channel, (_) {
      calls++;
      return response.future;
    });
    addTearDown(() => messenger.setMockMessageHandler(channel, null));
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () =>
                  showPhoneProfileMenu(context, authService: _Auth()),
              child: const Text('프로필 열기'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('프로필 열기'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('로그아웃'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('로그아웃').last);
    await tester.pump(const Duration(milliseconds: 700));
    expect(calls, 1);
    response.complete(
      const StandardMessageCodec().encodeMessage([
        'network-request-failed',
        'test',
        null,
      ]),
    );
    await tester.pumpAndSettle();
    expect(find.text('로그아웃하지 못했습니다. 잠시 후 다시 시도해주세요.'), findsOneWidget);

    response = Completer<ByteData?>();
    await tester.tap(find.text('로그아웃').last);
    await tester.pump(const Duration(milliseconds: 700));
    expect(calls, 2);
    response.complete(const StandardMessageCodec().encodeMessage([null]));
    await tester.pumpAndSettle();
    expect(find.byType(PhoneProfileMenu), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('프로필 모달은 열릴 때 원형 진입 애니메이션을 재생하지 않는다', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () =>
                  showPhoneProfileMenu(context, authService: _Auth()),
              child: const Text('프로필 열기'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('프로필 열기'));
    await tester.pump();

    expect(find.byType(PhoneProfileMenu), findsOneWidget);
    expect(find.byKey(const Key('mosi-ripple-reveal')), findsNothing);
  });

  testWidgets('시즌 프로필 모달은 기존 로비를 유지하고 언어 모달 배리어만 덧댄다', (tester) async {
    final christmas = SpecialDayThemeData.fromMap({
      'id': 'christmas',
      'enabled': true,
      'colors': SeasonalThemeSchedule.palette['christmas'],
    });
    late Color expectedBarrier;

    await tester.pumpWidget(
      SpecialDayThemeScope(
        data: christmas,
        child: MaterialApp(
          theme: PlatformTheme.light(specialDayTheme: christmas),
          home: Scaffold(
            body: SeasonalScene(
              scene: 'lobby',
              phone: true,
              child: Builder(
                builder: (context) {
                  expectedBarrier = PlatformPaints.resolve(
                    MosiColorTheme.of(context),
                    PlatformPaints.navyAlpha8C,
                  );
                  return TextButton(
                    onPressed: () =>
                        showPhoneProfileMenu(context, authService: _Auth()),
                    child: const Text('기존 로비 요소'),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );

    expect(find.byType(SeasonalScene), findsOneWidget);
    await tester.tap(find.text('기존 로비 요소'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('기존 로비 요소'), findsOneWidget);
    expect(find.byType(SeasonalScene), findsOneWidget);
    expect(find.byType(PhoneProfileMenu), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (widget) => widget is ColoredBox && widget.color == expectedBarrier,
      ),
      findsOneWidget,
    );
    expect(expectedBarrier.a, lessThan(1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('공용 프로필 메뉴는 탈퇴 취소와 길게 눌러 탈퇴를 구분한다', (tester) async {
    final auth = _Auth();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: PhoneProfileMenu(authService: auth)),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('회원탈퇴'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('취소'));
    await tester.pumpAndSettle();
    expect(auth.deletions, 0);

    await tester.tap(find.text('회원탈퇴'));
    await tester.pumpAndSettle();
    final gesture = await tester.startGesture(
      tester.getCenter(find.text('꾹 눌러 탈퇴')),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1600));
    await gesture.up();
    await tester.pump();
    expect(auth.deletions, 1);
    auth.pending.completeError(
      const AuthServiceException('unavailable', '연결 실패'),
    );
    await tester.pumpAndSettle();
    expect(find.text('연결 실패'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('휴대폰 프로필 메뉴는 키보드가 올라와도 저장 버튼에 접근한다', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(
            size: Size(390, 844),
            viewInsets: EdgeInsets.only(bottom: 310),
          ),
          child: Scaffold(body: PhoneProfileMenu(authService: _Auth())),
        ),
      ),
    );
    await tester.tap(find.bySemanticsLabel('닉네임'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('저장'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('휴대폰 프로필 메뉴에서 닉네임·로그아웃·회원탈퇴로 이동한다', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: PhoneProfileMenu(authService: _Auth())),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('로그아웃'), findsOneWidget);
    expect(find.text('회원탈퇴'), findsOneWidget);
    expect(find.bySemanticsLabel('닉네임'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('닉네임'));
    await tester.pumpAndSettle();
    expect(find.text('새 닉네임'), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('게스트 프로필의 닉네임 편집 버튼은 초록색이고 아바타 편집 배지는 없다', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    FirebaseAuthPlatform.instanceFor(
      app: FirebaseBackend.app,
      pluginConstants: {
        'APP_CURRENT_USER': [
          InternalUserInfo(
            uid: 'guest-profile',
            isAnonymous: true,
            isEmailVerified: false,
          ).encode(),
          <Map<Object?, Object?>>[],
        ],
      },
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: PhoneProfileMenu(authService: _Auth())),
      ),
    );
    await tester.pumpAndSettle();

    BoxDecoration decoration(String key) =>
        tester.widget<Container>(find.byKey(ValueKey(key))).decoration!
            as BoxDecoration;
    expect(decoration('profile-pencil-badge').color, MosiColors.lime);
    expect(find.byKey(const Key('profile-camera-badge')), findsNothing);
    expect(find.byKey(const Key('profile-character-badge')), findsNothing);

    final label = find.byKey(const Key('guest-account-link-label'));
    expect(label, findsOneWidget);
    expect(find.byType(Divider), findsNothing);

    BoxDecoration menuRowDecoration(Key key) =>
        tester
                .widget<Container>(
                  find
                      .descendant(
                        of: find.byKey(key),
                        matching: find.byType(Container),
                      )
                      .first,
                )
                .decoration!
            as BoxDecoration;
    expect(
      menuRowDecoration(const Key('guest-account-link-row')).border,
      isNull,
    );
    expect(menuRowDecoration(const Key('profile-logout-row')).border, isNull);

    final decoratedAncestors = find.ancestor(
      of: label,
      matching: find.byType(DecoratedBox),
    );
    // 말풍선과 메뉴 행의 일반 배경은 유지하되, 글자만 감싸는 노란 gradient
    // span은 없습니다.
    final labelGradients = decoratedAncestors
        .evaluate()
        .map((element) => (element.widget as DecoratedBox).decoration)
        .whereType<BoxDecoration>()
        .map((decoration) => decoration.gradient)
        .whereType<Gradient>();
    expect(labelGradients, isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets('태블릿 프로필 버튼도 같은 말풍선 프로필 메뉴를 연다', (tester) async {
    tester.view.physicalSize = const Size(1024, 768);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Align(alignment: Alignment.topRight, child: Profile()),
        ),
      ),
    );
    await tester.tap(find.byType(Profile));
    await tester.pumpAndSettle();

    expect(find.byType(PhoneProfileMenu), findsOneWidget);
    expect(find.text('로그아웃'), findsOneWidget);
    expect(find.text('회원탈퇴'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('왼쪽 줄 프로필 고리 버튼은 언어와 같은 방향(오른쪽 옆)으로 말풍선을 연다', (tester) async {
    tester.view.physicalSize = const Size(1180, 820);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Padding(
            padding: EdgeInsets.all(32),
            child: Align(
              alignment: Alignment.bottomLeft,
              child: ProfileAvatarButton(),
            ),
          ),
        ),
      ),
    );
    final button = tester.getRect(find.byType(ProfileAvatarButton));
    expect(button.size, const Size.square(84));
    await tester.tap(find.byType(ProfileAvatarButton));
    await tester.pumpAndSettle();

    expect(find.byType(PhoneProfileMenu), findsOneWidget);
    expect(find.text('로그아웃'), findsOneWidget);
    final bubble = tester.getRect(find.byType(PlatformPopoverBubble));
    expect(bubble.left, greaterThan(button.right));
    expect(bubble.bottom, moreOrLessEquals(button.bottom));
    expect(
      tester
          .widget<PlatformPopoverBubble>(find.byType(PlatformPopoverBubble))
          .tail,
      PlatformPopoverTail.left,
    );
    expect(tester.takeException(), isNull);
  });

  for (final owned in [true, false]) {
    testWidgets('상점 실제 보유=$owned를 표시하고 선택 게임 ID를 선반으로 반환한다', (tester) async {
      final games = GameProvider(service: _Games())
        ..games = [
          GameInfo.fromJson({
            'id': 'final_call',
            'name': '파이널콜',
            'isOwned': owned,
            'storeVisible': true,
          }),
        ];
      addTearDown(games.dispose);
      String? returned;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () async {
                  returned = await Navigator.of(context).push<String>(
                    PageRouteBuilder<String>(
                      transitionDuration: const Duration(milliseconds: 480),
                      pageBuilder: (_, _, _) =>
                          TabletStoreScreen(gameProvider: games),
                    ),
                  );
                },
                child: const Text('상점 열기'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('상점 열기'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('₩3,900'), findsNothing);
      await tester.tap(find.byKey(const ValueKey('store-book-final_call')));
      await tester.pump();
      expect(find.text(owned ? '보유 중' : '무료'), findsOneWidget);
      await tester.tap(find.text('선반에서 하기'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(returned, 'final_call');
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('유료 미보유 게임은 상점에 보이지만 비과금 게이트웨이가 소유권을 주지 않는다', (tester) async {
    final games = GameProvider(service: _Games(), scope: GameListScope.store)
      ..games = [
        GameInfo.fromJson({
          'id': 'paid_game',
          'name': '유료 게임',
          'accessType': 'paid',
          'enabled': true,
          'storeVisible': true,
          'storeProductIds': {
            'appStore': 'mosigame.game.paid',
            'googlePlay': 'mosigame_game_paid',
          },
        }),
      ];
    addTearDown(games.dispose);

    await tester.pumpWidget(
      MaterialApp(home: TabletStoreScreen(gameProvider: games)),
    );
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('유료 게임'), findsWidgets);
    expect(find.text('구매 준비 중'), findsWidgets);
    await tester.tap(find.widgetWithText(MosiButton, '구매 준비 중'));
    await tester.pump();

    expect(find.text('결제 기능은 준비 중이에요. 곧 열어 드릴게요.'), findsOneWidget);
    expect(games.games.single.isOwned, isFalse);
    expect(tester.takeException(), isNull);
  });

  for (final size in [
    const Size(800, 600),
    const Size(1024, 768),
    const Size(1194, 834),
    const Size(600, 900),
  ]) {
    testWidgets('상점 $size는 바깥 빈 띠 없이 채우고 로비 머리줄 위치·버튼 높이를 유지한다', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final games = GameProvider(service: _Games())
        ..games = [
          GameInfo.fromJson({'id': 'liars_poker', 'name': '라이어스 포커'}),
        ];
      addTearDown(games.dispose);
      await tester.pumpWidget(
        MaterialApp(home: TabletStoreScreen(gameProvider: games)),
      );
      await tester.pump(const Duration(milliseconds: 500));
      final floor = find.byWidgetPredicate(
        (widget) =>
            widget is Container &&
            widget.decoration is BoxDecoration &&
            (widget.decoration as BoxDecoration).color == MosiColors.violet,
      );
      final floorRect = tester.getRect(floor);
      expect(floorRect.left, 0);
      expect(floorRect.right, size.width);
      expect(floorRect.bottom, size.height);
      final backRect = tester.getRect(find.widgetWithText(MosiButton, '선반'));
      final restoreRect = tester.getRect(
        find.widgetWithText(MosiButton, '구매 내역 복원'),
      );
      final inset = size.width < 1000 ? 16.0 : 32.0;
      expect(backRect.left, inset);
      expect(backRect.height, 44);
      expect(restoreRect.right, size.width - inset);
      expect(restoreRect.top, backRect.top);
      expect(tester.getCenter(find.text('모시 서점')).dx, size.width / 2);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  testWidgets('상점의 알려진 게임 소개도 Firestore 값을 사용한다', (tester) async {
    final games = GameProvider(service: _Games())
      ..games = [
        GameInfo.fromJson({
          'id': 'liars_poker',
          'name': '라이어스',
          'description': 'Firestore에서 읽은 짧은 소개',
          'storeVisible': true,
        }),
      ];
    addTearDown(games.dispose);
    await tester.pumpWidget(
      MaterialApp(home: TabletStoreScreen(gameProvider: games)),
    );
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Firestore에서 읽은 짧은 소개'), findsOneWidget);
    expect(find.text('카드를 내고, 거짓말이다 싶으면 LIAR를 외치세요.'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('상점은 결제·알림 신청·음악 재생을 완료한 것처럼 표시하지 않는다', (tester) async {
    final games = GameProvider(service: _Games())
      ..games = [
        GameInfo.fromJson({
          'id': 'liars_poker',
          'name': '라이어스 포커',
          'storeVisible': true,
        }),
        GameInfo.fromJson({'id': 'mafia', 'name': '마피아', 'storeVisible': true}),
      ];
    addTearDown(games.dispose);
    await tester.pumpWidget(
      MaterialApp(home: TabletStoreScreen(gameProvider: games)),
    );
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.byKey(const ValueKey('store-book-soon')));
    await tester.pump();
    expect(find.text('공개 준비 중'), findsOneWidget);
    expect(find.text('곧 새로운 게임이 이 매대에 진열될 거예요. 조금만 기다려 주세요!'), findsOneWidget);
    // '곧 나올 게임' 자리에는 상세 버튼이 없습니다.
    expect(find.widgetWithText(MosiButton, '자세히 보기'), findsNothing);
    await tester.tap(find.text('공개 준비 중'));
    await tester.pump();
    expect(find.text('알림 켜짐'), findsNothing);
    expect(find.textContaining('알림 신청은 준비'), findsOneWidget);

    // 현재 상세 진입은 윷놀이·번들에만 제공하며, 마피아 예고편은 열지 않습니다.
    await tester.tap(find.byKey(const ValueKey('store-book-mafia')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.widgetWithText(MosiButton, '자세히 보기'), findsNothing);
    expect(find.byType(TabletStoreGameDetail), findsNothing);
    expect(find.byType(TabletStoreMafiaDetail), findsNothing);
    expect(find.text('선반에서 하기'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // 나중에 쓸 마피아 상세도 음악을 재생 중인 것처럼 보이지 않습니다.
    await tester.pumpWidget(
      const MaterialApp(home: TabletStoreMafiaDetail(game: null)),
    );
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('배경 음악 · 준비 중'), findsOneWidget);
    expect(find.text('배경 음악 · 재생 중'), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  for (final id in ['yut', 'strategy_yut', 'strategy_yut_edition']) {
    testWidgets('$id 상세는 설명만 열며 미보유 상품을 구매 처리하지 않는다', (tester) async {
      final game = GameInfo.fromJson({
        'id': id,
        'name': id,
        'storeVisible': true,
        'enabled': false,
        'accessType': 'paid',
      });
      final games = GameProvider(service: _Games())..games = [game];
      addTearDown(games.dispose);
      await tester.pumpWidget(
        MaterialApp(home: TabletStoreScreen(gameProvider: games)),
      );
      await tester.pump(const Duration(milliseconds: 500));
      expect(game.isOwned, isFalse);
      expect(find.byType(TabletStoreGameDetail), findsNothing);
      final details = find.widgetWithText(MosiButton, '자세히 보기');
      expect(details, findsOneWidget);
      expect(tester.widget<MosiButton>(details).onPressed, isNotNull);
      await tester.tap(details);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(TabletStoreGameDetail), findsOneWidget);
      expect(
        tester
            .widget<TabletStoreGameDetail>(find.byType(TabletStoreGameDetail))
            .game,
        same(game),
      );
      expect(game.isOwned, isFalse);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });
  }

  testWidgets('상점은 storeVisible이 true인 게임만 order 순서로 진열하고 끝에 곧 나올 게임을 둔다', (
    tester,
  ) async {
    final games = GameProvider(service: _Games())
      ..games = [
        GameInfo.fromJson({
          'id': 'mafia',
          'name': '마피아',
          'order': 2,
          'storeVisible': true,
        }),
        GameInfo.fromJson({
          'id': 'holdem',
          'name': '홀덤',
          'genres': ['카드', '베팅'],
          'localizedGenres': {
            'ko': ['카드', '베팅'],
            'en': ['Cards', 'Betting'],
          },
          'order': 1,
          'storeVisible': true,
        }),
        GameInfo.fromJson({
          'id': 'final_call',
          'name': '파이널콜',
          'order': 0,
          'storeVisible': false,
        }),
        GameInfo.fromJson({'id': 'liars_poker', 'name': '라이어스 포커', 'order': 0}),
      ];
    addTearDown(games.dispose);
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        home: TabletStoreScreen(gameProvider: games),
      ),
    );
    await tester.pump(const Duration(milliseconds: 800));
    final books = find.byWidgetPredicate(
      (widget) =>
          widget.key is ValueKey<String> &&
          (widget.key! as ValueKey<String>).value.startsWith('store-book-'),
    );
    final order =
        books
            .evaluate()
            .map((element) => element.widget.key! as ValueKey<String>)
            .toList()
          ..sort(
            (a, b) => tester
                .getCenter(find.byKey(a))
                .dx
                .compareTo(tester.getCenter(find.byKey(b)).dx),
          );
    expect(order.map((key) => key.value), [
      'store-book-holdem',
      'store-book-mafia',
      'store-book-soon',
    ]);
    // 처음에는 맨 앞 책(홀덤)을 고르고 계산대에 그 게임을 보여 줍니다.
    expect(find.text('홀덤'), findsOneWidget);
    expect(find.text('Cards'), findsOneWidget);
    expect(find.text('Betting'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('상점 등장 시간축에서 간판이 먼저 내려오고 책은 차례로 등장한다', (tester) async {
    final games = GameProvider(service: _Games())
      ..games = [
        for (final (id, name) in const [
          ('liars_poker', '라이어스 포커'),
          ('mafia', '마피아'),
          ('final_call', '파이널콜'),
        ])
          GameInfo.fromJson({'id': id, 'name': name, 'storeVisible': true}),
      ];
    addTearDown(games.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => Navigator.of(context).push(
                PageRouteBuilder<void>(
                  transitionDuration: const Duration(milliseconds: 480),
                  pageBuilder: (_, _, _) =>
                      TabletStoreScreen(gameProvider: games),
                ),
              ),
              child: const Text('상점'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('상점'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));
    double opacity(StoreEntrance entry) => tester
        .widget<Opacity>(
          find
              .descendant(
                of: find.byWidget(entry),
                matching: find.byType(Opacity),
              )
              .first,
        )
        .opacity;
    final entries = tester
        .widgetList<StoreEntrance>(find.byType(StoreEntrance))
        .toList();
    final lamp = entries.firstWhere((w) => w.offset.dy == -110);
    final first = entries.firstWhere((w) => w.start == .15);
    final last = entries.firstWhere((w) => w.start > .38 && w.start < .4);
    expect(opacity(lamp), greaterThan(opacity(first)));
    expect(opacity(first), greaterThan(opacity(last)));
    await tester.pump(const Duration(milliseconds: 400));
    expect(opacity(last), 1);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('음소거 후 설정을 닫았다 열어도 이전 음량으로 복원한다', (tester) async {
    tester.view.physicalSize = const Size(1194, 834);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final sound = _Sound();
    final room = _Room();
    addTearDown(sound.dispose);
    addTearDown(room.dispose);
    await tester.pumpWidget(
      ChangeNotifierProvider<SoundProvider>.value(
        value: sound,
        child: MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showDialog<void>(
                  context: context,
                  builder: (_) => TabletGameSettingsDialog(provider: room),
                ),
                child: const Text('설정 열기'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('설정 열기'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('모두 음소거'));
    await tester.pump();
    expect(sound.masterVolume, 0);
    // 공용 설정판에는 오른쪽 위 X가 없고 '계속하기'로 닫습니다.
    expect(find.byType(MosiSquareCloseButton), findsNothing);
    await tester.tap(find.text('계속하기'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('설정 열기'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('소리 다시 켜기'));
    await tester.pump();
    expect(sound.masterVolume, 30);
    expect(tester.takeException(), isNull);
  });

  for (final (id, name) in [
    ('liars_poker', '라이어스 포커'),
    ('final_call', '파이널콜'),
    ('mafia', '마피아'),
    ('holdem', '텍사스 홀덤'),
    ('russian_roulette', '러시안 룰렛'),
  ]) {
    testWidgets('$name 설정에 책 커버를 게임 포스터로 표시한다', (tester) async {
      tester.view.physicalSize = const Size(1194, 834);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final sound = _Sound();
      final room = _Room(game: GameInfo.fromJson({'id': id, 'name': name}));
      addTearDown(sound.dispose);
      addTearDown(room.dispose);
      await tester.pumpWidget(
        ChangeNotifierProvider<SoundProvider>.value(
          value: sound,
          child: MaterialApp(
            home: Scaffold(body: TabletGameSettingsDialog(provider: room)),
          ),
        ),
      );

      final cover = tester.widget<MosiGameCover>(find.byType(MosiGameCover));
      expect(cover.gameId, id);
      expect(cover.width, 170);
      if (id == 'holdem') {
        // 표지는 그림 파일 없이 코드로 그립니다.
        final art = find.byKey(const Key('holdem-cardbox-cover'));
        expect(art, findsOneWidget);
        expect(
          find.descendant(of: art, matching: find.byType(Image)),
          findsNothing,
        );
        expect(
          find.descendant(of: art, matching: find.byType(CustomPaint)),
          findsWidgets,
        );
      }
      expect(tester.takeException(), isNull);
    });
  }
}

class _FirebaseCore extends FirebaseTestCore {
  @override
  Future<List<CoreInitializeResponse>> initializeCore() async {
    final apps = await super.initializeCore();
    apps.single.options.storageBucket = 'test.appspot.com';
    return apps;
  }
}

class _Auth implements FirebaseAuthService {
  int deletions = 0;
  Completer<void> pending = Completer<void>();
  int profileUpdates = 0;
  int profileDocuments = 0;
  Completer<void> profileUpdate = Completer<void>();
  Completer<void> profileDocument = Completer<void>();

  @override
  Future<void> updateDisplayName(String displayName) {
    profileUpdates++;
    return profileUpdate.future;
  }

  @override
  Future<void> updateProfile({
    required String nickname,
    required bool nicknameChanged,
    required String profileCharacterId,
  }) {
    profileUpdates++;
    return profileUpdate.future;
  }

  @override
  Future<void> createUserDocument() {
    profileDocuments++;
    return profileDocument.future;
  }

  @override
  Future<void> deleteAccount() {
    deletions++;
    return pending.future;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Games implements GameService {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Sound extends SoundProvider {
  _Sound() : super(preferences: _Preferences());
  double volume = 30;
  @override
  double get masterVolume => volume;
  @override
  void setMasterVolume(double value) {
    volume = value;
    notifyListeners();
  }
}

class _Room extends GameRoomContext {
  _Room({this.game});

  final GameRoomMetadata? game;

  @override
  String? get roomCode => null;
  @override
  GameRoomMetadata? get selectedGame => game;
  @override
  List<GameRoomPlayer> get players => [];
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Preferences implements SharedPreferencesAsync {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
