import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project00/platform/auth/services/authenticated_callable.dart';
import 'package:project00/platform/auth/services/auth_service_exception.dart';

void main() {
  test(
    'authentication rejection refreshes once and retries same payload',
    () async {
      final auth = _Auth();
      final functions = _Functions();
      await AuthenticatedCallable(
        auth: auth,
        functions: functions,
      ).call<void>('completeOnboardingProfile', {'nickname': 'test'});
      expect(functions.calls, 2);
      expect(auth.user.refreshes, 1);
      expect(functions.payloads, [
        {'nickname': 'test'},
        {'nickname': 'test'},
      ]);
    },
  );
  test('network failures are not automatically retried', () async {
    final auth = _Auth();
    final functions = _Functions()..code = 'unavailable';
    await expectLater(
      AuthenticatedCallable(
        auth: auth,
        functions: functions,
      ).call<void>('completeOnboardingProfile'),
      throwsA(isA<FirebaseFunctionsException>()),
    );
    expect(functions.calls, 1);
    expect(auth.user.refreshes, 0);
  });
  test(
    'account switch while refreshing prevents submitting as another user',
    () async {
      final auth = _Auth();
      final functions = _Functions();
      auth.user.onRefresh = () => auth.signedOut = true;
      await expectLater(
        AuthenticatedCallable(
          auth: auth,
          functions: functions,
        ).call<void>('completeOnboardingProfile'),
        throwsA(isA<AuthServiceException>()),
      );
      expect(functions.calls, 1);
    },
  );
  test(
    'a second authentication rejection is returned without a retry loop',
    () async {
      final auth = _Auth();
      final functions = _Functions()..failures = 5;
      await expectLater(
        AuthenticatedCallable(
          auth: auth,
          functions: functions,
        ).call<void>('completeOnboardingProfile'),
        throwsA(isA<FirebaseFunctionsException>()),
      );
      expect(functions.calls, 2);
    },
  );
}

class _Auth extends Fake implements FirebaseAuth {
  final user = _User();
  var signedOut = false;
  @override
  User? get currentUser => signedOut ? null : user;
}

class _User extends Fake implements User {
  int refreshes = 0;
  void Function()? onRefresh;
  @override
  String get uid => 'one';
  @override
  Future<String?> getIdToken([bool forceRefresh = false]) async {
    expect(forceRefresh, isTrue);
    refreshes++;
    onRefresh?.call();
    return 'token';
  }
}

class _Functions extends Fake implements FirebaseFunctions {
  int calls = 0;
  int failures = 1;
  String code = 'unauthenticated';
  final payloads = <dynamic>[];
  @override
  HttpsCallable httpsCallable(String name, {HttpsCallableOptions? options}) =>
      _Callable(this);
}

class _Callable extends Fake implements HttpsCallable {
  _Callable(this.owner);
  final _Functions owner;
  @override
  Future<HttpsCallableResult<T>> call<T>([dynamic parameters]) async {
    owner.calls++;
    owner.payloads.add(parameters);
    if (owner.failures-- > 0) {
      throw FirebaseFunctionsException(code: owner.code, message: 'test');
    }
    return _Result<T>();
  }
}

class _Result<T> extends Fake implements HttpsCallableResult<T> {}
