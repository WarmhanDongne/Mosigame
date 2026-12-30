import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_eleven/tablet/providers/game_stage.dart';
import 'package:game_eleven/tablet/widgets/noir_board.dart';
import 'screen_fixtures.dart';

/// 실기기 '텍스트 크기'를 키워도 1194×834 고정 시안 글자는 배율을 받지 않아야 한다.
/// 배율을 받으면 글자 높이에 맞춘 칸(예: 150px '선공')에서 아래가 잘린다.
void main() {
  for (final screen in ElevenTabletScreen.values) {
    testWidgets('글자 크기를 키워도 ${screen.name} 글자는 기기 배율을 받지 않는다', (tester) async {
      tester.view.physicalSize = const Size(1194, 834);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(
              size: Size(1194, 834),
              textScaler: TextScaler.linear(1.35),
            ),
            child: Scaffold(
              body: ElevenTabletBoardView(
                game: tabletFixture(screen),
                screen: screen,
                drawRevealed: true,
                animate: false,
                drawFirstScale: 1,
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
      await tester.pump();
      final scaled = <String>[];
      for (final element in find.byType(RichText).evaluate()) {
        final paragraph = element.renderObject! as RenderParagraph;
        if (paragraph.textScaler != TextScaler.noScaling) {
          scaled.add(paragraph.text.toPlainText());
        }
      }
      if (screen == ElevenTabletScreen.t03DrawFirst) {
        expect(find.text('선공'), findsWidgets);
      }
      expect(scaled, isEmpty);
      expect(tester.takeException(), isNull);
    });
  }
}
