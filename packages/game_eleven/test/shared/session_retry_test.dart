// 다시하기 뒤 남은 오류와 '재시도'가 진행 중인 새 판을 다시 시작시키지 않는지 확인합니다.
import 'dart:async';

import 'package:firebase_database/firebase_database.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_eleven/shared/providers/game_controller.dart';
import 'package:game_eleven/shared/providers/session_provider.dart';
import 'package:game_eleven/shared/services/command_service.dart';
import 'package:game_eleven/shared/services/game_service.dart';
import 'package:game_eleven/shared/services/query_service.dart';
import 'package:game_kit/recovery/services/game_interruption_command_service.dart';

void main() {
  late _Command command;
  late _Query query;
  late ProviderContainer container;
  late ElevenSessionArgs args;

  ElevenController controller() =>
      container.read(elevenSessionProvider(args).notifier);
  String? error() => container.read(elevenSessionProvider(args)).errorMessage;
  Map<String, Object> snapshot(int startedAt, {String status = 'playing'}) => {
    'startedAt': startedAt,
    'revision': 1,
    'round': 1,
    'status': status,
    'phase': status == 'finished' ? 'finished' : 'drawPick',
  };

  void start(String room) {
    command = _Command();
    query = _Query();
    args = ElevenSessionArgs(
      roomCode: room,
      uid: 'tablet',
      service: ElevenService(
        command: command,
        query: query,
        interruption: _Interruption(),
      ),
      isController: true,
    );
    container = ProviderContainer();
    container.listen(elevenSessionProvider(args), (_, _) {});
  }

  Future<void> close(WidgetTester tester) async {
    container.dispose();
    await tester.pump(const Duration(minutes: 1));
  }

  testWidgets('새 판이 오면 지난 판의 오류가 사라진다', (tester) async {
    start('RETRA');
    controller().applyPublicValue(snapshot(100, status: 'finished'));
    controller().reportPreparationFailure();
    expect(error(), isNotNull);
    controller().applyPublicValue(snapshot(100, status: 'finished'));
    expect(error(), isNotNull);
    controller().applyPublicValue(snapshot(200));
    expect(error(), isNull);
    await close(tester);
  });

  testWidgets('성공한 다시하기는 재시도로 되풀이되지 않는다', (tester) async {
    start('RETRB');
    controller().applyPublicValue(snapshot(100, status: 'finished'));
    expect(await controller().restartGame(), isTrue);
    controller().applyPublicValue(snapshot(200));
    controller().reportPreparationFailure();
    await controller().retryLastCommand();
    expect(command.starts, 1);
    expect(error(), isNull);
    await close(tester);
  });

  testWidgets('실패한 다시하기는 재시도로 다시 보낸다', (tester) async {
    start('RETRC');
    controller().applyPublicValue(snapshot(100, status: 'finished'));
    command.succeeds = false;
    expect(await controller().restartGame(), isFalse);
    command.succeeds = true;
    expect(await controller().retryLastCommand(), isTrue);
    expect(command.starts, 2);
    await close(tester);
  });
}

class _Command extends Fake implements ElevenCommandService {
  bool succeeds = true;
  int starts = 0;

  @override
  Future<void> warmUpControllerCommands() async {}

  @override
  Future<Map<String, dynamic>> startGame({
    required String roomCode,
    bool restart = false,
  }) async {
    starts++;
    return {'success': succeeds};
  }
}

/// 끝나지 않는 구독입니다(끝나면 준비 실패로 처리됩니다).
class _Query extends Fake implements ElevenQueryService {
  @override
  Stream<DatabaseEvent> watchPublicGame(String roomCode) =>
      StreamController<DatabaseEvent>().stream;

  @override
  Stream<DatabaseEvent> watchControllerHistory(String roomCode) =>
      StreamController<DatabaseEvent>().stream;
}

class _Interruption extends Fake implements GameInterruptionCommandService {}
