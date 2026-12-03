import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project00/preview/player_layout_editor_preview.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    timeDilation = 1;
  });

  tearDown(() => timeDilation = 1);

  testWidgets('자리 배치 Preview는 실제 앱보다 2배 빠르게 안내를 끝낸다', (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(buildPlayerLayoutEditorPreview());
    await tester.pump();
    expect(timeDilation, playerLayoutEditorPreviewTimeDilation);

    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 3300));
    await tester.pump();

    final prefs = await SharedPreferences.getInstance();
    expect(
      prefs.getBool('mosigame.actionTourSeen.preview-controller-0.seating'),
      isTrue,
    );

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    expect(timeDilation, 1);
  });
}
