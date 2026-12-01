// ELEVEN 튜토리얼 두 개의 태블릿·휴대폰 장면을 PNG로 떠서 시안과 눈으로 비교합니다.
// 단언 없음. 실행: flutter test test/tutorial/tutorial_shots_test.dart
// 결과: build/tutorial_shots/*.png
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_eleven/tutorial/eleven_tutorial.dart';
import 'package:game_kit/tutorial/game_tutorial.dart';

import '../support/eleven_test_support.dart';

const _out = 'build/tutorial_shots';

const _players = [
  TutorialPlayer(uid: 'a', nickname: '양동이', characterId: 'bear', seatIndex: 0),
  TutorialPlayer(uid: 'b', nickname: '팝콘', characterId: 'cat', seatIndex: 1),
];

const _shots = [
  'p01', 'p02', 'p03', 'p04', 'p05', 'p06', 'p07', 'g1', 'g4', 'g6', //
];

final _key = GlobalKey();

Future<void> _capture(
  WidgetTester tester,
  String name,
  Size size,
  Widget Function(BuildContext context) builder, {
  Duration wait = const Duration(milliseconds: 600),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  await tester.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Material(
        child: RepaintBoundary(
          key: _key,
          child: SizedBox.fromSize(
            size: size,
            child: Builder(builder: builder),
          ),
        ),
      ),
    ),
  );
  // 그림을 풀고 장면 시계를 원하는 시각까지 보냅니다.
  await tester.runAsync(() async {
    for (final id in _shots) {
      await precacheImage(
        AssetImage('assets/tutorial/phone_$id.webp', package: 'game_eleven'),
        _key.currentContext!,
      );
    }
  });
  var left = wait;
  while (left > Duration.zero) {
    final step = left > const Duration(milliseconds: 100)
        ? const Duration(milliseconds: 100)
        : left;
    await tester.pump(step);
    left -= step;
  }
  final boundary =
      _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 1);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    final dir = Directory(_out)..createSync(recursive: true);
    File('${dir.path}/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

TutorialTabletView _tablet(
  GameTutorial t,
  int step,
  int phase, {
  Set<String> done = const {},
}) => TutorialTabletView(
  size: t.tabletDesignSize,
  players: _players,
  step: step,
  phase: phase,
  round: 0,
  entries: {
    for (final uid in done)
      uid: TutorialEntry(uid: uid, step: step, phase: phase, done: true),
  },
  ended: false,
);

TutorialPhoneView _phone(int step, int phase, int me) => TutorialPhoneView(
  me: _players[me],
  players: _players,
  step: step,
  phase: phase,
  round: 0,
  done: false,
  value: '',
  memo: '',
  doneCount: 0,
  ended: false,
  complete: (_, {memo}) {},
  skipOn: false,
  toggleSkip: () {},
);

Duration _s(double seconds) => Duration(milliseconds: (seconds * 1000).round());

void main() {
  setUpAll(loadElevenTestFonts);

  testWidgets('1분 요약 장면', (tester) async {
    addTearDown(tester.view.reset);
    const quick = ElevenQuickTutorial();
    for (var step = 0; step < quick.stepCount - 1; step++) {
      final total = quick.autoDuration(step).inMilliseconds / 1000;
      // 문구 장면과 보드 재생 중간 장면을 하나씩 찍습니다.
      for (final (label, at) in [('cap', .8), ('play', total * .8)]) {
        await _capture(
          tester,
          'quick_${step}_tablet_$label',
          quick.tabletDesignSize,
          (c) => quick.buildTablet(c, _tablet(quick, step, 0)),
          wait: _s(at),
        );
      }
      for (final (label, at) in [
        ('a', .3),
        ('b', total * .55),
        ('c', total * .9),
      ]) {
        await _capture(
          tester,
          'quick_${step}_phone_$label',
          quick.phoneDesignSize,
          (c) => quick.buildPhone(c, _phone(step, 0, 0)),
          wait: _s(at),
        );
      }
    }
  });

  testWidgets('첫 플레이 장면', (tester) async {
    addTearDown(tester.view.reset);
    const full = ElevenFirstPlayTutorial();
    for (var step = 0; step < full.stepCount; step++) {
      for (var phase = 0; phase < full.phaseCount(step); phase++) {
        await _capture(
          tester,
          'full_${step}_${phase}_tablet',
          full.tabletDesignSize,
          (c) => full.buildTablet(c, _tablet(full, step, phase)),
          wait: _s(9.5),
        );
        for (final me in [0, 1]) {
          await _capture(
            tester,
            'full_${step}_${phase}_phone_${me == 0 ? 'a' : 'b'}',
            full.phoneDesignSize,
            (c) => full.buildPhone(c, _phone(step, phase, me)),
          );
        }
      }
    }
  });

  // 공용 휴대폰 게이트처럼 실제 휴대폰(iPhone 17 가로 874×402, 좌우 안전 영역)에
  // 판을 맞춰 넣었을 때 여백이 그림 바탕과 이어지는지 봅니다.
  testWidgets('휴대폰 여백', (tester) async {
    addTearDown(tester.view.reset);
    const full = ElevenFirstPlayTutorial();
    const quick = ElevenQuickTutorial();
    for (final (name, tutorial, step, phase) in [
      ('edge_full_tiles_cream', full as GameTutorial, 1, 0),
      ('edge_full_start_table', full, 0, 0),
      ('edge_full_next_ink', full, 7, 0),
      ('edge_full_submit_dim', full, 4, 0),
      ('edge_quick_goal_dim', quick, 1, 0),
    ]) {
      await _capture(
        tester,
        name,
        const Size(874, 402),
        (c) => Stack(
          fit: StackFit.expand,
          children: [
            tutorial.buildPhoneBackground(c),
            Padding(
              padding: const EdgeInsets.fromLTRB(62, 0, 62, 21),
              child: Center(
                child: FittedBox(
                  child: SizedBox.fromSize(
                    size: tutorial.phoneDesignSize,
                    child: tutorial.buildPhone(c, _phone(step, phase, 0)),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }
  });
}
