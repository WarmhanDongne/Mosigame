import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_eleven/tablet/widgets/noir_board.dart';

import 'screen_fixtures.dart';

/// 화면 비율이 1194:834와 달라도 상판이 화면 끝까지 칠해져 빈 띠가 없어야 한다.
void main() {
  const sizes = {
    'iPad Pro 11': Size(1194, 834),
    'iPad 9세대 (4:3)': Size(1080, 810),
    'Android 16:10': Size(1280, 800),
    'Android 7인치': Size(1024, 600),
  };
  final key = GlobalKey();
  for (final MapEntry(key: name, value: size) in sizes.entries) {
    testWidgets('$name: 위쪽 끝은 어두운 나무, 차례인 아래쪽 끝은 밝은 나무다', (tester) async {
      tester.view
        ..physicalSize = size
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: RepaintBoundary(
            key: key,
            child: Scaffold(
              body: ElevenTabletBoardView(
                game: tabletFixture(ElevenTabletScreen.t04FirstChoosing),
                onPick: (_) {},
                rules: (_) => const SizedBox(),
                settings: (_) => const SizedBox(),
                onRestart: () {},
                onHome: () {},
              ),
            ),
          ),
        ),
      );
      final data = (await tester.runAsync(() async {
        final boundary =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final image = await boundary.toImage();
        final bytes = await image.toByteData(
          format: ui.ImageByteFormat.rawStraightRgba,
        );
        image.dispose();
        return bytes;
      }))!;
      Color at(int x, int y) {
        final i = (y * size.width.toInt() + x) * 4;
        return Color.fromARGB(
          data.getUint8(i + 3),
          data.getUint8(i),
          data.getUint8(i + 1),
          data.getUint8(i + 2),
        );
      }

      final right = size.width.toInt() - 1;
      final bottom = size.height.toInt() - 12;
      // 나뭇결 그림이 읽혔는지와 상관없이 밝기로 구분한다. 빈 띠라면 Scaffold의 흰색이다.
      for (final x in [0, right]) {
        expect(at(x, 0).computeLuminance(), lessThan(.12));
        expect(at(x, bottom).computeLuminance(), inInclusiveRange(.18, .75));
      }
      expect(tester.takeException(), isNull);
    });
  }
}
