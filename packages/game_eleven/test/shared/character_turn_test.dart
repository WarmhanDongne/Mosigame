import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_eleven/shared/models/game_state.dart';
import 'package:game_eleven/shared/noir/noir_motion.dart';
import 'package:game_eleven/shared/noir/noir_tokens.dart';
import 'package:game_eleven/shared/widgets/character_act.dart';
import 'package:game_eleven/tablet/animations/desk_painter.dart';
import 'package:game_eleven/tablet/animations/desk_show.dart';
import 'package:game_kit/characters/character_top_art.dart';
import 'package:game_kit/core/constants/room_character.dart';

import '../tablet/desk_script.dart';

/// 카드를 내거나 승패를 확인할 때 캐릭터가 등을 보이는지 그림 단위로 확인합니다.
void main() {
  const ids = ['cat', 'kindbear'];
  // 뒤로 돌아서는 그림(2×2칸)의 마지막 칸이 뒷모습입니다.
  const backCell = Rect.fromLTWH(320, 320, 320, 320);

  Future<List<(ui.Image, ui.Image)>> load(WidgetTester tester) async {
    final art = CharacterTopArt.instance..preload(ids, turn: true);
    final assets = [
      for (final id in ids)
        for (final asset in [
          roomCharacterById(id).topAssetPath!,
          roomCharacterById(id).turnAssetPath!,
        ])
          asset,
    ];
    await tester.runAsync(() async {
      for (var i = 0; i < 100; i++) {
        if (assets.every((asset) => art.image(asset) != null)) return;
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
    });
    final images = [for (final asset in assets) art.image(asset)!];
    return [(images[0], images[1]), (images[2], images[3])];
  }

  void paintAt(Canvas canvas, ElevenDeskShow show) => ElevenDeskActorPainter(
    show: show,
    characters: ids,
    bleed: EdgeInsets.zero,
  ).paint(canvas, ElevenDeskLayout.size);

  testWidgets('등을 보이면 장갑이 몸에 가려지고, 앞을 보면 몸 위에 얹힌다', (tester) async {
    final (front, turned) = (await load(tester)).first;
    void draw(Canvas canvas, double turn) => ElevenCharacterArt.paint(
      canvas,
      ids.first,
      ElevenCharacterPose(
        foot: const Offset(100, 100),
        height: 80,
        act: ElevenCharacterAct.push,
        turn: turn,
        hands: const [Offset(80, 60), Offset(120, 60)],
      ),
    );
    expect(
      (Canvas canvas) => draw(canvas, 1),
      paints
        ..rrect()
        ..drawImageRect(image: turned, source: backCell),
    );
    expect(
      (Canvas canvas) => draw(canvas, 0),
      paints
        ..drawImageRect(image: front)
        ..rrect(),
    );
  });

  testWidgets('태블릿: 카드를 밀 때와 판정 때 등을 보이고, 자리에서는 앞을 본다', (tester) async {
    final [(_, backA), (frontB, backB)] = await load(tester);
    ElevenDeskShow play(ElevenGameState from, ElevenGameState to, double at) {
      final show = ElevenDeskShow()
        ..sync(from, animate: false)
        ..sync(to, animate: true)
        ..advance(at);
      addTearDown(show.dispose);
      return show;
    }

    final open = deskGame(phase: 'firstSubmit', round: 5, history: 4);
    final pushed = deskGame(
      phase: 'secondSubmit',
      round: 5,
      history: 4,
      colorA: 'black',
    );
    final push = play(open, pushed, 2.3);
    expect(push.beat!.kind, ElevenDeskBeatKind.push);
    expect(
      (Canvas canvas) => paintAt(canvas, push),
      paints
        ..drawImageRect(image: frontB)
        ..drawImageRect(image: backA, source: backCell),
    );

    // 시험용 기록에서 4라운드는 비긴 판입니다.
    for (final (winner, round) in [('a', 5), ('b', 5), (null, 4)]) {
      final show = ElevenDeskShow()
        ..sync(
          deskGame(
            phase: 'secondSubmit',
            round: round,
            history: round - 1,
            colorA: 'black',
          ),
          animate: false,
        )
        ..sync(
          deskGame(
            phase: 'roundResult',
            round: round,
            history: round,
            colorA: 'black',
            colorB: 'white',
            resultWinner: winner,
            tie: winner == null,
          ),
          animate: true,
        );
      addTearDown(show.dispose);
      while (show.beat!.kind != ElevenDeskBeatKind.bump) {
        show.advance(show.beat!.length - show.beatTime);
      }
      // 카드를 맞댄 순간부터 도장이 찍힌 뒤까지입니다.
      for (final at in [
        ElevenDeskMotion.bumpHit,
        elevenBumpStampAt(show.beat!.after) + .2,
      ]) {
        show.advance(at - show.beatTime);
        expect(
          show.beat!.after.resultSeat,
          winner == null ? null : (winner == 'a' ? 0 : 1),
        );
        final images = [backA, backB];
        final order = winner == 'a' ? images.reversed : images;
        final pattern = paints;
        for (final image in order) {
          pattern.drawImageRect(image: image, source: backCell);
        }
        expect((Canvas canvas) => paintAt(canvas, show), pattern);
      }
    }
  });
}
