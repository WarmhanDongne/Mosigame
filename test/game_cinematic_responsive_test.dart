import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project00/platform/home/tablet/widgets/detail/game_cinematic.dart';

const _viewportSizes = [
  Size(600, 440),
  Size(900, 440),
  Size(1024, 560),
  Size(1280, 560),
  Size(440, 600),
];

void main() {
  for (final gameId in const [
    'liars_poker',
    'final_call',
    'russian_roulette',
    'eleven',
  ]) {
    testWidgets('$gameId 연출 비네트가 모든 화면 비율에서 프레임 전체를 덮는다', (tester) async {
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      for (final size in _viewportSizes) {
        tester.view.physicalSize = size;
        await tester.pumpWidget(
          MaterialApp(home: Scaffold(body: buildGameCinematic(gameId)!)),
        );
        await tester.pump(const Duration(milliseconds: 800));

        final frame = tester.getRect(find.byKey(gameCinematicFrameKey));
        final vignette = tester.getRect(find.byKey(gameCinematicVignetteKey));
        final floor = tester.getRect(find.byKey(gameCinematicFloorKey));
        expect(vignette, frame, reason: '$gameId $size');
        expect(floor, frame, reason: '$gameId $size');
        expect(frame, Offset.zero & size, reason: '$gameId $size');
        expect(
          find.descendant(
            of: find.byKey(gameCinematicSubtitlesKey),
            matching: find.byType(DecoratedBox),
          ),
          findsNothing,
          reason: '$gameId $size 자막 뒤에 별도 검은 띠가 없어야 합니다.',
        );
        final subtitle = tester.widget<Text>(
          find.descendant(
            of: find.byKey(gameCinematicSubtitlesKey),
            matching: find.byType(Text),
          ),
        );
        final shadows = subtitle.style?.shadows ?? const <Shadow>[];
        expect(shadows, hasLength(3), reason: '$gameId $size');
        expect(
          shadows.map((shadow) => shadow.blurRadius),
          containsAll(<double>[4, 13, 26]),
          reason: '$gameId $size 대사 주변에 단계별 흐린 음영이 필요합니다.',
        );
        expect(tester.takeException(), isNull, reason: '$gameId $size');

        await tester.pumpWidget(const SizedBox.shrink());
      }
    });
  }
}
