import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/mosi_ui/mosi_focusable.dart';
import 'package:game_kit/tutorial/game_tutorial.dart';

void main() {
  testWidgets('튜토리얼 끝의 다시 보기는 보이는 동안만 리모컨으로 누른다', (tester) async {
    var replays = 0;
    await tester.pumpWidget(
      MaterialApp(
        builder: (_, child) => MosiRemoteControl(child: child!),
        home: TutorialAutoEnd(
          slogan: const SizedBox(),
          countdown: const Duration(seconds: 2),
          onReplay: () => replays++,
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    await tester.sendKeyEvent(LogicalKeyboardKey.select);
    await tester.pump();
    expect(replays, 0, reason: '첫 키는 고르기만 합니다');
    await tester.sendKeyEvent(LogicalKeyboardKey.select);
    expect(replays, 1);

    await tester.pump(const Duration(seconds: 3));
    await tester.pump(const Duration(seconds: 1));
    for (var i = 0; i < 2; i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.select);
      await tester.pump();
    }
    expect(replays, 1, reason: '사라진 버튼은 눌리지 않습니다');
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
