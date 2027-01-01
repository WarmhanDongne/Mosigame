import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart' show User, UserInfo;
// ignore: depend_on_referenced_packages
import 'package:firebase_core_platform_interface/test.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/template_game.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:project00/platform/auth/services/auth_service.dart';
import 'package:project00/platform/home/collection/lobby_birthday.dart';
import 'package:project00/platform/home/collection/lobby_collection_gateway.dart';
import 'package:project00/platform/home/newgui/common/lobby_strings.dart';
import 'package:project00/platform/home/newgui/common/lobby_welcome_strings.dart';
import 'package:project00/platform/home/newgui/phone/phone_collection_session.dart';
import 'package:project00/platform/home/newgui/phone/phone_lobby_connector.dart';
import 'package:project00/platform/home/room/providers/room_provider.dart';
import 'package:project00/platform/profile/providers/profile_update_controller.dart';
import 'package:project00/platform/profile/services/phone_profile_setup.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fake_camera.dart';
import 'support/firebase_test_bootstrap.dart';

const _nickname = ValueKey<String>('phone-profile-nickname');
const _next = ValueKey<String>('phone-profile-next');
const _finish = ValueKey<String>('phone-profile-finish');
const _account = ValueKey<String>('phone-account-sheet');
const _offline = AuthServiceException('unavailable', '연결 실패');
const _taken = AuthServiceException('already-exists', '이미 사용 중인 닉네임입니다.');

/// 처음 정한 프로필이 서버에 늦게 닿거나 끊겨도 다시 묻지 않는지 확인합니다.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  TestFirebaseCoreHostApi.setUp(FirebaseTestCore());
  setUpAll(initializeFirebaseAppsForTest);

  final updates = ProfileUpdateController.instance;
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    updates.resetForTest();
    updates.readCharacterForTest = (_) async => null;
  });
  tearDown(updates.resetForTest);

  late FakeCamera camera;
  final realCamera = MobileScannerPlatform.instance;
  setUp(() => MobileScannerPlatform.instance = camera = FakeCamera());
  tearDown(() {
    MobileScannerPlatform.instance = realCamera;
    return camera.captures.close();
  });

  Future<void> frames(WidgetTester tester, [int ms = 900]) async {
    for (var passed = 0; passed <= ms; passed += 100) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<_Gateway> open(
    WidgetTester tester,
    _Auth auth, {
    bool requireSetup = false,
    LobbyBirthdaySave birthday = LobbyBirthdaySave.done,
  }) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final rooms = RoomProvider(gameCatalog: const EmptyGameCatalog());
    addTearDown(rooms.dispose);
    final gateway = _Gateway(birthday);
    final user = _User();
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ko'),
        home: Scaffold(
          key: UniqueKey(),
          body: NewGuiPhoneLobby(
            gameCatalog: const EmptyGameCatalog(),
            roomProvider: rooms,
            authService: auth,
            requireProfileSetup: requireSetup,
            readUser: () => user,
            collection: PhoneCollectionSession(gateway: gateway),
            onJoinFinished: () {},
          ),
        ),
      ),
    );
    await frames(tester);
    return gateway;
  }

  Future<void> enterName(WidgetTester tester, String name) async {
    await tester.enterText(find.byKey(_nickname), name);
    await tester.pump();
    await tester.tap(find.byKey(_next));
    await frames(tester);
  }

  Future<void> setUpProfile(WidgetTester tester, String name) async {
    await enterName(tester, name);
    await tester.tap(find.byKey(_finish));
    await frames(tester);
  }

  String typed(WidgetTester tester) =>
      tester.widget<TextField>(find.byKey(_nickname)).controller!.text;

  Future<void> tapProfile(WidgetTester tester) async {
    await tester.tap(find.bySemanticsLabel(PhoneLobbyText.editProf).first);
    await frames(tester);
  }

  testWidgets('저장이 끝나지 않았어도 오른쪽 위를 누르면 내 정보가 열린다', (tester) async {
    final auth = _Auth(saveGate: Completer<void>());
    await open(tester, auth, requireSetup: true);
    await setUpProfile(tester, '팝콘');
    // 다음을 누를 때 한 번 확인하고, 마칠 때 캐릭터와 함께 저장합니다.
    expect(auth.sent, ['팝콘', '팝콘']);

    await tapProfile(tester);
    expect(find.byKey(_nickname), findsNothing);
    expect(find.byKey(_account), findsOneWidget);
    auth.saveGate!.complete();
    await frames(tester);
  });

  testWidgets('연결이 끊겨도 다시 묻지 않고, 이어지면 저장한다', (tester) async {
    final auth = _Auth(answers: <Object?>[null, _offline, _offline]);
    await open(tester, auth, requireSetup: true);
    await setUpProfile(tester, '팝콘');
    expect(await PhoneProfileSetup.needsSetup(_User()), isFalse);

    await frames(tester, 4000);
    expect(auth.sent, ['팝콘', '팝콘', '팝콘', '팝콘']);
    expect(await PhoneProfileSetup.pending('me'), isNull);
    expect(await PhoneProfileSetup.needsSetup(_User()), isFalse);
  });

  testWidgets('저장 전에 앱을 꺼도 다음에 이름과 생일을 이어서 보낸다', (tester) async {
    await PhoneProfileSetup.remember(
      'me',
      const PhoneProfileDraft(
        nickname: '팝콘',
        characterId: 'cat',
        birthday: LobbyBirthday(3, 14),
      ),
    );
    final auth = _Auth();
    final gateway = await open(tester, auth);
    await frames(tester);
    expect(find.byKey(_nickname), findsNothing);
    expect(auth.sent, ['팝콘']);
    expect(gateway.birthdays, const <LobbyBirthday>[LobbyBirthday(3, 14)]);
    expect(await PhoneProfileSetup.pending('me'), isNull);
  });

  testWidgets('생일만 못 보냈으면 다음에는 생일만 보낸다', (tester) async {
    await PhoneProfileSetup.remember(
      'me',
      const PhoneProfileDraft(
        nickname: '팝콘',
        characterId: 'cat',
        birthday: LobbyBirthday(3, 14),
      ),
    );
    final auth = _Auth();
    await open(tester, auth, birthday: LobbyBirthdaySave.failed);
    await frames(tester);
    final left = await PhoneProfileSetup.pending('me');
    expect(left?.profileSaved, isTrue);
    expect(left?.birthday, const LobbyBirthday(3, 14));

    final gateway = await open(tester, auth);
    await frames(tester);
    expect(auth.sent, ['팝콘']);
    expect(gateway.birthdays, hasLength(1));
    expect(await PhoneProfileSetup.pending('me'), isNull);
  });

  testWidgets('이미 쓰는 닉네임이면 캐릭터로 넘어가지 않고 다시 정하게 한다', (tester) async {
    final auth = _Auth(answers: <Object?>[_taken]);
    await open(tester, auth, requireSetup: true);
    await enterName(tester, '팝콘');
    expect(find.byKey(_finish), findsNothing);
    expect(find.text(PhoneNicknameText.taken), findsOneWidget);
    expect(typed(tester), '팝콘');

    await setUpProfile(tester, '팝콘둘');
    expect(auth.sent, ['팝콘', '팝콘둘', '팝콘둘']);
    expect(find.byKey(_nickname), findsNothing);
  });

  testWidgets('처음에는 닉네임이 비어 있고 적어야만 넘어간다', (tester) async {
    final auth = _Auth();
    await open(tester, auth, requireSetup: true);
    expect(typed(tester), isEmpty);

    for (final name in <String>['', '  ', '팝']) {
      await enterName(tester, name);
      expect(find.byKey(_finish), findsNothing);
      expect(find.text(PhoneLobbyText.pShort), findsOneWidget);
    }
    expect(auth.sent, isEmpty);

    await enterName(tester, '팝콘');
    expect(find.byKey(_finish), findsOneWidget);
  });

  testWidgets('확인하는 동안 여러 번 눌러도 한 번만 묻고, 글자를 고칠 수 없다', (tester) async {
    final auth = _Auth(checkGate: Completer<void>());
    await open(tester, auth, requireSetup: true);
    await enterName(tester, '팝콘');
    expect(find.text(PhoneNicknameText.checking), findsOneWidget);
    expect(tester.widget<TextField>(find.byKey(_nickname)).readOnly, isTrue);
    await tester.tap(find.byKey(_next));
    await tester.pump();
    expect(auth.sent, ['팝콘']);

    auth.checkGate!.complete();
    await frames(tester);
    expect(find.byKey(_finish), findsOneWidget);
  });

  testWidgets('닉네임을 확인하지 못하면 알리고, 다시 누르면 넘어간다', (tester) async {
    final auth = _Auth(answers: <Object?>[_offline]);
    await open(tester, auth, requireSetup: true);
    await enterName(tester, '팝콘');
    expect(find.byKey(_finish), findsNothing);
    expect(find.text(PhoneNicknameText.unreachable), findsOneWidget);

    await tester.tap(find.byKey(_next));
    await frames(tester);
    expect(find.byKey(_finish), findsOneWidget);
    expect(auth.sent, ['팝콘', '팝콘']);
  });

  testWidgets('다 정할 때까지 닫기 단추도 뒤로 가기도 창을 닫지 못한다', (tester) async {
    final exits = <String>[];
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'SystemNavigator.pop') exits.add(call.method);
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );
    final auth = _Auth();
    await open(tester, auth, requireSetup: true);
    expect(find.bySemanticsLabel(PhoneLobbyText.close), findsNothing);
    await tester.binding.handlePopRoute();
    await tester.tapAt(const Offset(4, 4));
    await frames(tester);
    expect(find.byKey(_nickname), findsOneWidget);

    // 캐릭터를 고르던 중이면 닉네임으로만 돌아갑니다. 이름이 그대로면 다시 묻지 않습니다.
    await enterName(tester, '팝콘');
    expect(find.bySemanticsLabel(PhoneLobbyText.close), findsNothing);
    await tester.binding.handlePopRoute();
    await frames(tester);
    expect(typed(tester), '팝콘');
    await tester.tap(find.byKey(_next));
    await frames(tester);
    expect(find.byKey(_finish), findsOneWidget);
    expect(auth.sent, ['팝콘']);
    expect(exits, isEmpty);
  });

  testWidgets('캐릭터를 고르기 전에 앱을 끄면 적던 이름부터 이어서 정한다', (tester) async {
    await open(tester, _Auth(), requireSetup: true);
    await enterName(tester, '팝콘');
    // 서버에는 이미 이름이 생겼지만 설정은 끝나지 않았습니다.
    final named = _User(displayName: '팝콘');
    expect(await PhoneProfileSetup.needsSetup(named), isTrue);

    final auth = _Auth();
    await open(tester, auth, requireSetup: true);
    expect(typed(tester), '팝콘');
    await tester.tap(find.byKey(_next));
    await frames(tester);
    await tester.tap(find.byKey(_finish));
    await frames(tester);
    expect(await PhoneProfileSetup.needsSetup(named), isFalse);
  });

  testWidgets('마지막 저장을 서버가 거절해도 닫을 수 없는 창으로 다시 연다', (tester) async {
    final auth = _Auth(answers: <Object?>[null, _taken]);
    await open(tester, auth, requireSetup: true);
    await setUpProfile(tester, '팝콘');
    expect(typed(tester), '팝콘');
    expect(find.text(PhoneNicknameText.taken), findsOneWidget);
    expect(find.bySemanticsLabel(PhoneLobbyText.close), findsNothing);
  });
}

class _User implements User {
  _User({this.displayName});

  @override
  final String? displayName;
  @override
  String get uid => 'me';
  @override
  bool get isAnonymous => true;
  @override
  List<UserInfo> get providerData => const <UserInfo>[];
  @override
  Future<void> reload() async {}
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _Auth implements FirebaseAuthService {
  _Auth({this.checkGate, this.saveGate, List<Object?>? answers})
    : answers = answers ?? <Object?>[];

  /// 닉네임 확인(첫 요청)과 그 뒤 저장을 붙잡아 둡니다.
  final Completer<void>? checkGate;
  final Completer<void>? saveGate;

  /// 요청 순서대로 던질 오류입니다. null이거나 다 쓰면 성공합니다.
  final List<Object?> answers;
  final List<String> sent = <String>[];

  @override
  Future<void> updateProfile({
    required String nickname,
    required bool nicknameChanged,
    required String profileCharacterId,
  }) async {
    sent.add(nickname);
    await (sent.length == 1 ? checkGate : saveGate)?.future;
    final error = answers.isEmpty ? null : answers.removeAt(0);
    if (error != null) throw error;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

base class _Gateway extends DisabledLobbyCollectionGateway {
  _Gateway(this.result);

  final LobbyBirthdaySave result;
  final List<LobbyBirthday> birthdays = <LobbyBirthday>[];

  @override
  Future<LobbyBirthdaySave> saveBirthday(LobbyBirthday? birthday) async {
    if (birthday != null) birthdays.add(birthday);
    return result;
  }
}
