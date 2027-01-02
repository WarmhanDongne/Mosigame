import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart' show User, UserInfo;
// ignore: depend_on_referenced_packages
import 'package:firebase_core_platform_interface/test.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project00/platform/auth/services/auth_service.dart';
import 'package:project00/platform/home/newgui/common/lobby_canvas.dart';
import 'package:project00/platform/home/newgui/common/lobby_strings.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_settings_pane.dart';
import 'package:project00/platform/theme/lobby_prototype_style.dart';
import 'package:project00/platform/profile/providers/profile_update_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/firebase_test_bootstrap.dart';

const _confirm = ValueKey('phone-settings-confirm');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  TestFirebaseCoreHostApi.setUp(FirebaseTestCore());
  setUpAll(initializeFirebaseAppsForTest);

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    ProfileUpdateController.instance.resetForTest();
    ProfileUpdateController.instance.readCharacterForTest = (_) async => 'owl';
  });
  tearDown(ProfileUpdateController.instance.resetForTest);

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
  }

  Future<void> openSettings(WidgetTester tester, _Auth auth) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => Scaffold(
                    body: LobbyCanvas(
                      design: LobbyProtoStyle.phoneCanvas,
                      builder: (_, _) => SingleChildScrollView(
                        child: PhoneSettingsPane(
                          authService: auth,
                          readUser: _User.new,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              child: const Text('설정 열기'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('설정 열기'));
    await settle(tester);
  }

  Future<void> tapRow(WidgetTester tester, String key) async {
    final row = find.byKey(ValueKey(key));
    await tester.ensureVisible(row);
    await tester.pump();
    await tester.tap(row);
    await settle(tester);
  }

  testWidgets('탈퇴는 취소하면 요청하지 않고, 실패하면 이유를 알린 뒤 설정에 남는다', (tester) async {
    final auth = _Auth();
    await openSettings(tester, auth);

    await tapRow(tester, 'phone-settings-withdraw');
    expect(find.text(PhoneAccountText.withdrawMessage), findsOneWidget);
    await tester.ensureVisible(find.text(PhoneAccountText.cancel));
    await tester.tap(find.text(PhoneAccountText.cancel));
    await settle(tester);
    expect(auth.deletions, 0);

    await tapRow(tester, 'phone-settings-withdraw');
    await tester.ensureVisible(find.text(PhoneAccountText.withdrawConfirm));
    await tester.tap(find.text(PhoneAccountText.withdrawConfirm));
    await settle(tester);
    expect(auth.deletions, 1);
    // 요청 중에는 확인 버튼이 없어 다시 보낼 수 없습니다.
    expect(find.text(PhoneAccountText.withdrawConfirm), findsNothing);

    auth.pending.completeError(
      const AuthServiceException('unavailable', '연결 실패'),
    );
    await settle(tester);
    expect(find.text('연결 실패'), findsOneWidget);
    expect(find.byType(PhoneSettingsPane), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('로그아웃은 한 번만 요청하고, 실패 뒤 다시 누르면 처음으로 돌아간다', (tester) async {
    const channel =
        'dev.flutter.pigeon.firebase_auth_platform_interface.'
        'FirebaseAuthHostApi.signOut';
    final messenger = tester.binding.defaultBinaryMessenger;
    var response = Completer<ByteData?>();
    var calls = 0;
    messenger.setMockMessageHandler(channel, (_) {
      calls++;
      return response.future;
    });
    addTearDown(() => messenger.setMockMessageHandler(channel, null));
    await openSettings(tester, _Auth());

    await tapRow(tester, 'phone-settings-logout');
    expect(find.text(PhoneAccountText.logoutMessage), findsOneWidget);
    await tester.ensureVisible(find.byKey(_confirm));
    await tester.tap(find.byKey(_confirm));
    await settle(tester);
    expect(calls, 1);
    expect(
      find.byKey(const ValueKey('phone-settings-working')),
      findsOneWidget,
    );
    response.complete(
      const StandardMessageCodec().encodeMessage([
        'network-request-failed',
        'test',
        null,
      ]),
    );
    await settle(tester);
    expect(find.byType(PhoneSettingsPane), findsOneWidget);

    response = Completer<ByteData?>()
      ..complete(const StandardMessageCodec().encodeMessage([null]));
    await tester.tap(find.byKey(_confirm));
    await settle(tester);
    expect(calls, 2);
    expect(find.byType(PhoneSettingsPane), findsNothing);
    expect(tester.takeException(), isNull);
  });
}

class _User implements User {
  @override
  String get uid => 'me';
  @override
  String? get displayName => '포니';
  @override
  bool get isAnonymous => false;
  @override
  List<UserInfo> get providerData => const [];
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _Auth implements FirebaseAuthService {
  int deletions = 0;
  final Completer<void> pending = Completer<void>();

  @override
  Future<void> deleteAccount() {
    deletions++;
    return pending.future;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
