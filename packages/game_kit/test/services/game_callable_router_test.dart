import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/services/game_callable_router.dart';

void main() {
  late _Server server;
  late GameCallableRouter router;

  setUp(() {
    GameCallableRouter.resetForTest();
    server = _Server();
    router = GameCallableRouter(
      functions: _Functions(server, 'seoul'),
      gameFunctions: _Functions(server, 'singapore'),
    );
  });

  test('게임 명령은 싱가포르 묶음 함수로 가고 원래 이름을 함께 보낸다', () async {
    await router.call('game_eleven_submit_tile', {
      'roomCode': 'ABCDE',
      'commandId': 'c1',
    });
    await router.call('game_common_operation_status', {'roomCode': 'ABCDE'});
    expect(server.calls, [
      (
        'singapore/game_eleven_command',
        'roomCode=ABCDE commandId=c1 command=game_eleven_submit_tile',
      ),
      (
        'singapore/game_common_command',
        'roomCode=ABCDE command=game_common_operation_status',
      ),
    ]);
  });

  test('묶음이 없는 게임은 예전처럼 부른다', () async {
    await router.call('game_template_play', {'roomCode': 'ABCDE'});
    expect(server.calls.single.$1, 'seoul/game_template_play');
  });

  test('묶음 함수가 없는 서버에서는 예전 함수로 보내고 다음부터 바로 간다', () async {
    server.errors['singapore/game_yut_command'] = 'not-found';
    final result = await router.call('game_yut_roll', {'commandId': 'c1'});
    expect(result.data, 'seoul/game_yut_roll');
    await router.call('game_yut_roll', {'commandId': 'c2'});
    expect(server.calls.map((call) => call.$1), [
      'singapore/game_yut_command',
      'seoul/game_yut_roll',
      'seoul/game_yut_roll',
    ]);
    // 다른 게임의 묶음 함수는 그대로 씁니다.
    expect(router.targetOf('game_eleven_submit_tile'), 'game_eleven_command');
  });

  test('방이 없다는 답이면 묶음 함수를 계속 쓴다', () async {
    server.errors['singapore/game_yut_command'] = 'not-found';
    server.errors['seoul/game_yut_roll'] = 'not-found';
    await expectLater(
      router.call('game_yut_roll', {'commandId': 'c1'}),
      throwsA(
        isA<FirebaseFunctionsException>().having(
          (error) => error.code,
          'code',
          'not-found',
        ),
      ),
    );
    expect(router.targetOf('game_yut_roll'), 'game_yut_command');
  });

  test('묶음 함수가 아직 모르는 새 명령만 예전 함수로 보낸다', () async {
    server.errors['singapore/game_yut_command'] = 'unimplemented';
    await router.call('game_yut_roll', {'commandId': 'c1'});
    expect(server.calls.last.$1, 'seoul/game_yut_roll');
    expect(router.targetOf('game_yut_roll'), 'game_yut_command');
  });

  test('다른 오류는 예전 함수로 다시 보내지 않는다', () async {
    for (final code in ['failed-precondition', 'unavailable', 'internal']) {
      server.calls.clear();
      server.errors['singapore/game_yut_command'] = code;
      await expectLater(
        router.call('game_yut_roll', {'commandId': 'c1'}),
        throwsA(isA<FirebaseFunctionsException>()),
      );
      expect(server.calls, hasLength(1), reason: code);
    }
  });

  test('묶음 함수를 넣지 않으면 예전 함수만 부른다', () async {
    router = GameCallableRouter(functions: _Functions(server, 'seoul'));
    await router.call('game_yut_roll', const {});
    expect(server.calls.single, ('seoul/game_yut_roll', ''));
  });
}

class _Server {
  final calls = <(String, String)>[];
  final errors = <String, String>{};
}

class _Functions extends Fake implements FirebaseFunctions {
  _Functions(this.server, this.region);
  final _Server server;
  final String region;

  @override
  HttpsCallable httpsCallable(String name, {HttpsCallableOptions? options}) =>
      _Callable(server, '$region/$name');
}

class _Callable extends Fake implements HttpsCallable {
  _Callable(this.server, this.target);
  final _Server server;
  final String target;

  @override
  Future<HttpsCallableResult<T>> call<T>([dynamic parameters]) async {
    server.calls.add((
      target,
      (parameters as Map).entries
          .map((entry) => '${entry.key}=${entry.value}')
          .join(' '),
    ));
    final code = server.errors[target];
    if (code != null) {
      throw FirebaseFunctionsException(code: code, message: code);
    }
    return _Result<T>(target as T);
  }
}

class _Result<T> extends Fake implements HttpsCallableResult<T> {
  _Result(this.data);
  @override
  final T data;
}
