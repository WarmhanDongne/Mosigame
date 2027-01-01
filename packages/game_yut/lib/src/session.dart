import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:game_kit/session/game_play_session.dart';
import 'package:game_yut/src/service.dart';

/// 공용 세션([GamePlayController])에 윷놀이의 함수 이름만 더한 열쇠입니다.
class YutSessionArgs extends GamePlayArgs {
  const YutSessionArgs({
    required super.roomCode,
    required super.uid,
    required super.watchPrivate,
  }) : super(commands: _commands);

  static const _commands = GamePlayCommands(
    gameId: 'yut',
    start: 'game_yut_start_game',
    end: 'game_yut_end_game',
    timeout: 'game_yut_timeout_turn',
  );
}

typedef YutSessionState = GamePlayState;

/// 지금 로그인한 사용자 UID입니다. 로컬·서버 백엔드를 고른 Firebase 앱을 따릅니다.
final yutUidProvider = gamePlayUidProvider;

/// 윷놀이 서버 명령입니다. 미리보기와 테스트는 가짜 서버로 바꿔 씁니다.
final yutServiceProvider = Provider<YutService>((ref) => YutService());

final yutSessionProvider = NotifierProvider.autoDispose
    .family<YutSessionController, YutSessionState, YutSessionArgs>(
      YutSessionController.new,
    );

class YutSessionController extends GamePlayController {
  YutSessionController(YutSessionArgs super.args);

  @override
  String get commandCrashReason => '윷놀이 서버 명령';

  /// 게임별 서비스가 만든 명령을 공용 오류·진행 처리로 보냅니다.
  Future<bool> execute(Future<Object?> Function() command) => run(command);
}
