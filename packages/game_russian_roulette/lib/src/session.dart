import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:game_kit/session/game_play_session.dart';

/// 공용 세션([GamePlayController])에 러시안 룰렛의 함수 이름만 더한 열쇠입니다.
class RussianRouletteSessionArgs extends GamePlayArgs {
  const RussianRouletteSessionArgs({
    required super.roomCode,
    required super.uid,
    required super.watchPrivate,
  }) : super(commands: _commands);

  static const _commands = GamePlayCommands(
    gameId: 'russian_roulette',
    start: 'game_russian_roulette_start_game',
    end: 'game_russian_roulette_end_game',
    timeout: 'game_russian_roulette_timeout_turn',
  );
}

typedef RussianRouletteSessionState = GamePlayState;

/// 지금 로그인한 사용자 UID입니다.
final russianRouletteUidProvider = gamePlayUidProvider;

final russianRouletteSessionProvider = NotifierProvider.autoDispose
    .family<
      RussianRouletteSessionController,
      RussianRouletteSessionState,
      RussianRouletteSessionArgs
    >(RussianRouletteSessionController.new);

class RussianRouletteSessionController extends GamePlayController {
  RussianRouletteSessionController(RussianRouletteSessionArgs super.args);

  @override
  String get commandCrashReason => '러시안 룰렛 서버 명령';

  /// 게임별 서비스가 만든 명령을 공용 오류·진행 처리로 보냅니다.
  Future<bool> execute(Future<Object?> Function() command) => run(command);
}
