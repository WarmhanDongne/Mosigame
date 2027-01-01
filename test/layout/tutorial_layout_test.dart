import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_eleven/tutorial/tutorial.dart';
import 'package:game_final_call/tutorial/quick_tutorial.dart';
import 'package:game_kit/tutorial/game_tutorial.dart';
import 'package:game_liars_poker/tutorial/liars_tutorial.dart';
import 'package:game_russian_roulette/src/tutorial.dart'; // ignore: implementation_imports

import 'eleven_fonts.dart';
import 'layout_sweep.dart';

final _tutorials = <String, GameTutorial Function()>{
  '일레븐 첫 판': () => const ElevenFirstPlayTutorial(),
  '일레븐': () => const ElevenQuickTutorial(),
  '파이널콜': () => const FinalCallTutorial(),
  '라이어스': () => const LiarsPokerQuickTutorial(),
  '라이어스 긴 설명': () => const LiarsPokerTutorial(),
  '러시안룰렛': () => const RussianRouletteTutorial(),
};

final _players = [
  for (var i = 0; i < 4; i++)
    TutorialPlayer(
      uid: 'p$i',
      nickname: sweepNames[i],
      characterId: 'cat',
      seatIndex: i,
    ),
];

/// 튜토리얼은 어둡게 깐 게임 화면 위에 안내 글을 띄웁니다. 그래서 겹침은 눌러야
/// 하는 '건너뛰기'가 글을 가릴 때만 봅니다.
final _overlay = RegExp(r'(겹침|가림) \| "[^|]*" ← (?!"(건너뛰|Skip|跳))');

Widget _fit(Size size, List<Widget> children) => Center(
  child: FittedBox(
    child: SizedBox.fromSize(
      size: size,
      // 실제 튜토리얼 틀처럼 시안의 글자 크기를 지킵니다.
      child: MediaQuery.withNoTextScaling(
        child: Stack(fit: StackFit.expand, children: children),
      ),
    ),
  ),
);

Widget _tablet(GameTutorial tutorial, int step) => Builder(
  builder: (context) => _fit(tutorial.tabletDesignSize, [
    tutorial.buildTabletBackground(context),
    tutorial.buildTablet(
      context,
      TutorialTabletView(
        size: tutorial.tabletDesignSize,
        players: _players,
        step: step,
        phase: 0,
        round: 1,
        entries: const {},
        ended: false,
      ),
    ),
  ]),
);

Widget _phone(GameTutorial tutorial, int step) => Builder(
  builder: (context) => _fit(tutorial.phoneDesignSize, [
    tutorial.buildPhoneBackground(context),
    tutorial.buildPhone(
      context,
      TutorialPhoneView(
        me: _players.first,
        players: _players,
        step: step,
        phase: 0,
        round: 1,
        done: false,
        value: '',
        memo: '',
        doneCount: 0,
        ended: false,
        complete: (_, {memo}) {},
        toggleSkip: () {},
      ),
    ),
  ]),
);

void main() {
  setUpLayoutSweep();
  setUpAll(loadElevenFonts);
  // 고정 시안을 통째로 줄이고 늘리므로 모양이 다른 두 크기만 봅니다.
  for (final (label, devices, build) in [
    ('튜토리얼 휴대폰', [sweepPhones.first, sweepPhones.last], _phone),
    ('튜토리얼 태블릿', [sweepTablets.first, sweepTablets.last], _tablet),
  ]) {
    sweepLayouts(
      label,
      allow: build == _phone ? _overlay : RegExp('겹침|가림'),
      devices: devices,
      scenes: () => {
        for (final MapEntry(key: name, value: make) in _tutorials.entries)
          for (var step = 0; step < make().endStep; step++)
            '$name ${step + 1}': LayoutScene(
              () => build(make(), step),
              settle: const [100, 900, 1500, 1500],
            ),
      },
    );
  }
}
