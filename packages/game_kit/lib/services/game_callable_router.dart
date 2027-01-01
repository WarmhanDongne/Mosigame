// [game_callable_router.dart] 는 게임 명령을 어느 서버 함수로 보낼지 정하는 파일이다.
//
// - [Package] : 게임 공통 기반
// - [Router] : 게임마다 하나인 묶음 함수와 예전 함수 중 하나를 고름
//
// 즉, 화면과 게임별 명령 서비스가 함수 이름·리전 변경을 모르게 하기 위해 필요한 파일이다.

// ========================[ import ]==========================
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/foundation.dart';

// ============================================================

/// 게임 명령을 `game_<게임 id>_command` 하나로 모아 보냅니다.
///
/// 묶음 함수는 Realtime Database 옆(싱가포르)에 있어 서울 함수보다 빠릅니다.
/// 요청에 `command`로 예전 함수 이름을 함께 보내면 서버가 같은 처리를 합니다.
///
/// 묶음 함수가 아직 배포되지 않은 서버에서는 예전 함수로 다시 보냅니다. 서버는
/// 같은 `commandId`를 한 번만 처리하므로 두 번 실행되지 않습니다.
class GameCallableRouter {
  GameCallableRouter({required this.functions, this.gameFunctions});

  /// 묶음 함수가 있는 게임입니다. 서버 `functions/src/game-commands.ts`와 같아야
  /// 하며 `functions/test/game-commands.test.mjs`가 비교합니다.
  static const groups = {
    'game_common',
    'game_eleven',
    'game_final_call',
    'game_heavy_thirteen',
    'game_liars_poker',
    'game_mafia',
    'game_russian_roulette',
    'game_yut',
  };

  final FirebaseFunctions functions;
  final FirebaseFunctions? gameFunctions;

  /// 이 서버에 없다고 확인한 묶음 함수입니다. 앱을 다시 켤 때까지 기억합니다.
  static final _missing = <String>{};

  @visibleForTesting
  static void resetForTest() => _missing.clear();

  /// [functionName]을 실제로 받을 함수 이름입니다.
  String targetOf(String functionName) {
    if (gameFunctions == null) return functionName;
    for (final group in groups) {
      if (!functionName.startsWith('${group}_')) continue;
      final target = '${group}_command';
      return _missing.contains(target) ? functionName : target;
    }
    return functionName;
  }

  Future<HttpsCallableResult<dynamic>> call(
    String functionName,
    Map<String, dynamic> payload,
  ) async {
    Future<HttpsCallableResult<dynamic>> direct() =>
        functions.httpsCallable(functionName).call(payload);
    final target = targetOf(functionName);
    if (target == functionName) return direct();
    try {
      return await gameFunctions!.httpsCallable(target).call({
        ...payload,
        'command': functionName,
      });
    } on FirebaseFunctionsException catch (error) {
      // `not-found`는 '함수 없음'과 '방 없음'이 같은 코드입니다. 예전 함수에 한 번
      // 더 물어, 거기서도 없다고 하면 방이 없는 것입니다.
      if (error.code != 'not-found' && error.code != 'unimplemented') rethrow;
      try {
        final result = await direct();
        if (error.code == 'not-found') _missing.add(target);
        return result;
      } on FirebaseFunctionsException catch (legacy) {
        if (error.code == 'not-found' && legacy.code != 'not-found') {
          _missing.add(target);
        }
        rethrow;
      }
    }
  }
}
