import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'auth_service_exception.dart';

/// Auth 갱신만 한 번 재시도합니다. 네트워크 실패/일반 명령 재시도와 분리합니다.
class AuthenticatedCallable {
  const AuthenticatedCallable({required this.auth, required this.functions});
  final FirebaseAuth auth;
  final FirebaseFunctions functions;

  Future<HttpsCallableResult<T>> call<T>(
    String name, [
    Map<String, dynamic>? data,
  ]) async {
    final user = auth.currentUser;
    if (user == null) {
      throw const AuthServiceException('unauthenticated', '로그인이 필요합니다.');
    }
    for (var attempt = 0; ; attempt++) {
      if (auth.currentUser?.uid != user.uid) {
        throw const AuthServiceException('unauthenticated', '로그인 상태가 변경되었습니다.');
      }
      try {
        return await functions.httpsCallable(name).call<T>(data);
      } on FirebaseFunctionsException catch (error) {
        if (error.code != 'unauthenticated' || attempt > 0) rethrow;
        if (auth.currentUser?.uid != user.uid) {
          throw const AuthServiceException(
            'unauthenticated',
            '로그인 상태가 변경되었습니다.',
          );
        }
        await user.getIdToken(true);
      }
    }
  }
}
