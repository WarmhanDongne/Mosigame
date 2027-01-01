import 'package:flutter_test/flutter_test.dart';
import 'package:project00/platform/auth/services/auth_service.dart';
import 'package:project00/platform/home/collection/lobby_birthday.dart';
import 'package:project00/platform/home/collection/lobby_collection_controller.dart';
import 'package:project00/platform/home/collection/lobby_collection_gateway.dart';
import 'package:project00/platform/home/collection/lobby_progress.dart';
import 'package:project00/platform/home/newgui/phone/phone_collection_session.dart';
import 'package:project00/platform/profile/providers/profile_update_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 서버가 저장한 뒤 답만 끊겼거나, 서버가 거절했을 때의 뒷정리를 확인합니다.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final updates = ProfileUpdateController.instance;
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    updates.resetForTest();
  });
  tearDown(updates.resetForTest);

  const birthday = LobbyBirthday(12, 30);

  for (final (saved, expected) in [
    (true, LobbyBirthdaySave.done),
    (false, LobbyBirthdaySave.failed),
  ]) {
    test('생일 답이 끊기면 서버 값을 다시 읽어 판단한다 (저장됨=$saved)', () async {
      final collection = _Collection(
        saved ? const LobbyCollection(birthday: birthday) : null,
      );
      final session = PhoneCollectionSession(
        gateway: const _Gateway(),
        collection: collection,
      );
      addTearDown(session.dispose);
      expect(await session.saveBirthday(birthday), expected);
      expect(collection.reads, 1);
    });
  }

  test('서버가 거절한 이름과 캐릭터는 화면에 남기지 않는다', () async {
    final save = updates.save(
      const PendingProfileUpdate(
        ownerUid: 'me',
        nickname: '이미있는이름',
        nicknameChanged: true,
        profileCharacterId: 'owl',
      ),
      service: _Auth(),
    );
    expect(updates.pendingFor('me')?.nickname, '이미있는이름');
    await expectLater(save, throwsA(isA<AuthServiceException>()));
    expect(updates.pendingFor('me'), isNull);
    expect(updates.hasFailed, isTrue);
  });
}

class _Collection extends LobbyCollectionController {
  _Collection(this.server);

  final LobbyCollection? server;
  int reads = 0;

  @override
  Future<void> reload() async {
    reads++;
    if (server case final next?) value = next;
  }
}

base class _Gateway extends DisabledLobbyCollectionGateway {
  const _Gateway();
}

class _Auth implements FirebaseAuthService {
  @override
  Future<void> updateProfile({
    required String nickname,
    required bool nicknameChanged,
    required String profileCharacterId,
  }) async =>
      throw const AuthServiceException('already-exists', '이미 사용 중인 닉네임입니다.');

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
