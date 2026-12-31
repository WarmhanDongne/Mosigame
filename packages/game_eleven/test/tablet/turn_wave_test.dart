// 차례 물결: 두 사람의 절반이 동시에, 화면 왼쪽에서 오른쪽으로 바뀐다(시안 A4).
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_eleven/shared/noir/noir_motion.dart';
import 'package:game_eleven/shared/noir/noir_tokens.dart';
import 'package:game_eleven/tablet/animations/desk_painter.dart';
import 'package:game_eleven/tablet/animations/desk_show.dart';

import 'desk_script.dart';

void main() {
  // 카드·글자·거품이 없는 자리입니다: 각자 줄의 바깥쪽 왼쪽과 오른쪽.
  const topLeft = Offset(300, 60), topRight = Offset(900, 60);
  const bottomLeft = Offset(300, 774), bottomRight = Offset(900, 774);

  Future<Set<Offset>> creamAt(WidgetTester tester, ElevenDeskShow show) async {
    final wood = ElevenDeskWood();
    addTearDown(wood.dispose);
    final recorder = ui.PictureRecorder();
    ElevenDeskBoardPainter(
      show: show,
      wood: wood,
      bleed: EdgeInsets.zero,
    ).paint(Canvas(recorder), ElevenDeskLayout.size);
    final width = ElevenDeskLayout.size.width.toInt();
    final data = (await tester.runAsync(() async {
      final image = await recorder.endRecording().toImage(
        width,
        ElevenDeskLayout.size.height.toInt(),
      );
      final bytes = await image.toByteData();
      image.dispose();
      return bytes;
    }))!;
    double light(Offset at) {
      final i = (at.dy.toInt() * width + at.dx.toInt()) * 4;
      return Color.fromARGB(
        255,
        data.getUint8(i),
        data.getUint8(i + 1),
        data.getUint8(i + 2),
      ).computeLuminance();
    }

    final middle =
        (ElevenDeskColors.cream.computeLuminance() +
            ElevenDeskColors.brown.computeLuminance()) /
        2;
    return {
      for (final at in [topLeft, topRight, bottomLeft, bottomRight])
        if (light(at) > middle) at,
    };
  }

  final open = deskGame(phase: 'firstSubmit', round: 5, history: 4);
  final pushed = deskGame(
    phase: 'secondSubmit',
    round: 5,
    history: 4,
    colorA: 'black',
  );

  testWidgets('차례가 넘어갈 때 왼쪽부터 색이 바뀐다', (tester) async {
    final show = ElevenDeskShow()
      ..sync(open, animate: false)
      ..sync(pushed, animate: true);
    addTearDown(show.dispose);
    final length = show.beat!.length;
    show.advance(length - ElevenDeskMotion.turnWave - .01);
    expect(await creamAt(tester, show), {bottomLeft, bottomRight});
    show.advance(ElevenDeskMotion.turnWave / 2 + .01);
    expect(await creamAt(tester, show), {topLeft, bottomRight});
    show.advance(length);
    expect(show.playing, isFalse);
    expect(await creamAt(tester, show), {topLeft, topRight});
  });

  testWidgets('결과와 다음 라운드에서는 바뀌는 쪽만 지나간다', (tester) async {
    final show = ElevenDeskShow()
      ..sync(pushed, animate: false)
      ..sync(
        deskGame(
          phase: 'roundResult',
          round: 5,
          history: 5,
          colorA: 'black',
          colorB: 'white',
          resultWinner: 'a',
        ),
        animate: true,
      );
    addTearDown(show.dispose);
    show.advance(show.beat!.length);
    expect(show.beat!.kind, ElevenDeskBeatKind.bump);
    show.advance((.05 + ElevenDeskMotion.bumpWaveEnd) / 2);
    expect(await creamAt(tester, show), {topRight});
    show
      ..advance(ElevenDeskMotion.bump)
      ..sync(
        deskGame(phase: 'firstSubmit', round: 6, history: 5),
        animate: true,
      )
      ..advance(.35 + ElevenDeskMotion.turnWave / 2);
    expect(show.beat!.kind, ElevenDeskBeatKind.nextRound);
    expect(await creamAt(tester, show), {bottomLeft});
  });
}
