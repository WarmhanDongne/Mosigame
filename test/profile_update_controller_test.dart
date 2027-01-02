import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart' show User, UserInfo;
// ignore: depend_on_referenced_packages
import 'package:firebase_core_platform_interface/test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/core/constants/room_character.dart';
import 'package:project00/platform/auth/services/auth_service.dart';
import 'package:project00/platform/home/newgui/phone/phone_lobby_connector.dart';
import 'package:project00/platform/home/room/providers/room_provider.dart';
import 'package:game_kit/template_game.dart';
import 'package:project00/platform/profile/providers/profile_update_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/firebase_test_bootstrap.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  TestFirebaseCoreHostApi.setUp(FirebaseTestCore());
  setUpAll(initializeFirebaseAppsForTest);

  final updates = ProfileUpdateController.instance;
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    updates.resetForTest();
  });
  tearDown(updates.resetForTest);

  const offline = AuthServiceException('unavailable', '연결 실패');
  const taken = AuthServiceException('already-exists', '이미 사용 중인 닉네임입니다.');

  PendingProfileUpdate character(String id, {String nickname = '포니'}) =>
      PendingProfileUpdate(
        ownerUid: 'me',
        nickname: nickname,
        nicknameChanged: false,
        profileCharacterId: id,
      );
  PendingProfileUpdate nicknameOnly(String nickname, {String shown = 'cat'}) =>
      PendingProfileUpdate(
        ownerUid: 'me',
        nickname: nickname,
        nicknameChanged: true,
        profileCharacterId: shown,
        characterChanged: false,
      );

  group('재시도 간격', () {
    testWidgets('계속 실패하면 1·2·4·8·16·30초로 늘어난다', (tester) async {
      final auth = _Auth(always: offline);
      final start = tester.binding.clock.now();
      auth.now = () => tester.binding.clock.now().difference(start).inSeconds;
      unawaited(
        updates.save(character('owl'), service: auth).catchError((_) {}),
      );
      for (var i = 0; i < 125; i++) {
        await tester.pump(const Duration(seconds: 1));
      }
      expect(auth.sentAt, [0, 1, 3, 7, 15, 31, 61, 91, 121]);
      expect(updates.isSaving, isTrue);
      updates.clear();
      await tester.pump(const Duration(minutes: 1));
      expect(auth.sentAt, hasLength(9));
    });

    testWidgets('다시 연결되면 저장하고 더 보내지 않는다', (tester) async {
      final auth = _Auth(failures: [offline, offline]);
      unawaited(
        updates.save(character('owl'), service: auth).catchError((_) {}),
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 2));
      expect(updates.status, ProfileUpdateStatus.idle);
      expect(updates.characterIdFor('me'), 'owl');
      await tester.pump(const Duration(minutes: 2));
      expect(auth.sent, hasLength(3));
    });

    testWidgets('서버가 거절한 저장은 다시 보내지 않는다', (tester) async {
      final auth = _Auth(always: taken);
      await expectLater(
        updates.save(nicknameOnly('철수'), service: auth..stored = 'owl'),
        throwsA(taken),
      );
      await tester.pump(const Duration(minutes: 2));
      expect(auth.sent, hasLength(1));
      expect(updates.hasFailed, isTrue);
    });
  });

  group('연속 저장', () {
    testWidgets('저장 중에 다시 고르면 끝난 뒤 이어서 저장한다', (tester) async {
      final auth = _Auth(manual: true);
      final first = updates.save(character('bear'), service: auth);
      var secondDone = false;
      final second = updates
          .save(character('owl'), service: auth)
          .then((_) => secondDone = true);
      await tester.pump();
      expect(auth.sent, ['포니/false/bear']);
      expect(updates.characterIdFor('me'), 'owl');

      auth.finish();
      await first;
      await tester.pump();
      expect(secondDone, isFalse);
      expect(updates.isSaving, isTrue);
      expect(auth.sent, ['포니/false/bear', '포니/false/owl']);

      auth.finish();
      await second;
      expect(updates.status, ProfileUpdateStatus.idle);
      expect(updates.characterIdFor('me'), 'owl');
    });

    testWidgets('기다리는 동안 여러 번 고르면 마지막 것만 보낸다', (tester) async {
      final auth = _Auth(manual: true);
      final saves = [
        for (final id in ['bear', 'bee', 'shark', 'owl'])
          updates.save(character(id), service: auth),
      ];
      await tester.pump();
      auth.finish();
      await tester.pump();
      auth.finish();
      await Future.wait(saves);
      expect(auth.sent, ['포니/false/bear', '포니/false/owl']);
    });

    testWidgets('연결이 끊겨 못 보낸 닉네임을 다음 캐릭터 저장에 함께 보낸다', (tester) async {
      final auth = _Auth(failures: [offline])..stored = 'cat';
      unawaited(
        updates.save(nicknameOnly('철수'), service: auth).catchError((_) {}),
      );
      await tester.pump();
      await updates.save(character('owl'), service: auth);
      expect(auth.sent, ['철수/true/cat', '철수/true/owl']);
      await tester.pump(const Duration(minutes: 1));
      expect(auth.sent, hasLength(2));
    });

    testWidgets('거절된 닉네임은 다음 캐릭터 저장을 막지 않는다', (tester) async {
      final auth = _Auth(failures: [taken])..stored = 'cat';
      final rejected = expectLater(
        updates.save(nicknameOnly('철수'), service: auth),
        throwsA(taken),
      );
      final next = updates.save(character('owl'), service: auth);
      await rejected;
      await next;
      expect(auth.sent, ['철수/true/cat', '포니/false/owl']);
    });

    testWidgets('로그아웃하면 기다리던 저장을 보내지 않는다', (tester) async {
      final auth = _Auth(manual: true);
      unawaited(updates.save(character('bear'), service: auth));
      Object? secondError;
      unawaited(
        updates
            .save(character('owl'), service: auth)
            .catchError((Object error) => secondError = error),
      );
      await tester.pump();
      updates.clear();
      await tester.pump();
      expect(secondError, isA<AuthServiceException>());
      auth.finish();
      await tester.pump(const Duration(minutes: 1));
      expect(auth.sent, hasLength(1));
      expect(updates.pendingFor('me'), isNull);
    });
  });

  group('저장된 캐릭터', () {
    testWidgets('읽지 못하면 기본값으로 굳히지 않고 다음에 다시 읽는다', (tester) async {
      var reads = 0;
      updates.readCharacterForTest = (_) async =>
          ++reads == 1 ? throw StateError('offline') : 'owl';
      await updates.ensureLoaded('me');
      expect(updates.characterIdFor('me'), defaultRoomCharacterId);
      await updates.ensureLoaded('me');
      expect(updates.characterIdFor('me'), 'owl');
      await updates.ensureLoaded('me');
      expect(reads, 2);
    });

    testWidgets('캐릭터를 모른 채 닉네임만 바꾸면 저장된 캐릭터를 유지한다', (tester) async {
      final auth = _Auth()..stored = 'owl';
      await updates.save(nicknameOnly('철수'), service: auth);
      expect(auth.sent, ['철수/true/owl']);
      expect(updates.characterIdFor('me'), 'owl');
    });

    testWidgets('캐릭터를 확인하지 못하면 기본 캐릭터를 보내지 않고 다시 시도한다', (tester) async {
      final auth = _Auth();
      var online = false;
      updates.readCharacterForTest = (_) async =>
          online ? 'owl' : throw StateError('offline');
      unawaited(
        updates.save(nicknameOnly('철수'), service: auth).catchError((_) {}),
      );
      await tester.pump();
      expect(auth.sent, isEmpty);
      online = true;
      await tester.pump(const Duration(seconds: 1));
      expect(auth.sent, ['철수/true/owl']);
      expect(updates.status, ProfileUpdateStatus.idle);
    });

    testWidgets('로비에서 닉네임만 바꿔도 저장된 캐릭터가 남는다', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final auth = _Auth();
      var reads = 0;
      // 로비가 열릴 때는 못 읽고, 저장할 때 연결이 돌아온 상황입니다.
      updates.readCharacterForTest = (_) async =>
          ++reads < 3 ? throw StateError('offline') : 'owl';
      await updates.ensureLoaded('me');
      final rooms = RoomProvider(gameCatalog: const EmptyGameCatalog());
      addTearDown(rooms.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: NewGuiPhoneLobby(
              gameCatalog: const EmptyGameCatalog(),
              roomProvider: rooms,
              authService: auth,
              readUser: _User.new,
              onJoinFinished: () {},
            ),
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(find.byKey(const ValueKey('phone-home-name')));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.enterText(
        find.byKey(const ValueKey('phone-pick-nickname')),
        '철수',
      );
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('phone-pick-done')));
      await tester.pump();
      await tester.pump(const Duration(seconds: 3));
      expect(auth.sent, ['철수/true/owl']);
      await tester.pump(const Duration(seconds: 3));
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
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
  _Auth({this.always, List<Object>? failures, this.manual = false})
    : failures = failures ?? [];

  final Object? always;
  final List<Object> failures;
  final bool manual;
  final List<String> sent = [];
  final List<int> sentAt = [];
  int Function()? now;
  Completer<void>? _pending;

  set stored(String id) =>
      ProfileUpdateController.instance.readCharacterForTest = (_) async => id;

  void finish() => _pending!.complete();

  @override
  Future<void> updateProfile({
    required String nickname,
    required bool nicknameChanged,
    required String profileCharacterId,
  }) async {
    sent.add('$nickname/$nicknameChanged/$profileCharacterId');
    if (now != null) sentAt.add(now!());
    if (manual) return (_pending = Completer<void>()).future;
    if (failures.isNotEmpty) throw failures.removeAt(0);
    if (always != null) throw always!;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
