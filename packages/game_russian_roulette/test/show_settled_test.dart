import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/characters/character_top_art.dart';
import 'package:game_kit/core/constants/room_character.dart';
import 'package:game_russian_roulette/src/show_stage.dart';
import 'package:game_russian_roulette/src/stage.dart';
import 'package:game_russian_roulette/src/view.dart';

const _cast = ['cat', 'elephant', 'kindbear', 'hedgehog'];

RouletteStageModel _model({
  double aim = 0,
  double wedge = 1,
  double bump = 1,
  bool cylinder = true,
  RouletteSeatState second = RouletteSeatState.waiting,
  int? hitMs,
  String character = 'elephant',
  bool chosen = false,
  RouletteAction? pick,
}) => RouletteStageModel(
  gunAim: aim,
  wedgeOpacity: wedge,
  discBump: bump,
  showCylinder: cylinder,
  seats: [
    for (var i = 0; i < 4; i++)
      RouletteSeatModel(
        key: 'u$i',
        characterId: i == 1 ? character : _cast[i],
        theta: math.pi / 2 * i,
        state: i == 1 ? second : RouletteSeatState.waiting,
        hitMs: i == 1 ? hitMs : null,
        chosen: i == 1 && chosen,
        pick: i == 1 ? pick : null,
        pickOn: i == 1 && pick != null ? 1 : 0,
      ),
  ],
);

const _screen = Size(1194, 834);

/// 눈에 띄게 다른 화소 수입니다. 가장자리의 반올림 차이(4 이하)는 세지 않습니다.
/// [except] 안쪽은 견주지 않습니다.
int _differences(Uint8List a, Uint8List b, {List<Rect> except = const []}) {
  expect(a.length, b.length);
  final width = _screen.width.toInt();
  var count = 0;
  for (var i = 0; i < a.length; i++) {
    if ((a[i] - b[i]).abs() <= 4) continue;
    final pixel = i ~/ 4;
    final at = Offset((pixel % width) + .5, (pixel ~/ width) + .5);
    if (!except.any((rect) => rect.contains(at))) count += 1;
  }
  return count;
}

/// 바탕을 그림으로 남겨도 매번 그린 것과 똑같이 보이는지 확인합니다.
void main() {
  Future<void> show(
    WidgetTester tester,
    Key key,
    RouletteStageModel model,
  ) async {
    // 움직임을 끄면 숨쉬기가 멈춰 앞뒤 그림을 그대로 견줄 수 있습니다.
    await tester.pumpWidget(
      MediaQuery(
        data: MediaQueryData.fromView(
          tester.view,
        ).copyWith(disableAnimations: true),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: RepaintBoundary(
            key: const ValueKey('shot'),
            child: RouletteShowStage(key: key, model: model, names: const {}),
          ),
        ),
      ),
    );
  }

  Future<Uint8List> shot(WidgetTester tester) async {
    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(const ValueKey('shot')),
    );
    return (await tester.runAsync(() async {
      final image = await boundary.toImage(
        pixelRatio: tester.view.devicePixelRatio,
      );
      final data = await image.toByteData();
      image.dispose();
      return data!.buffer.asUint8List();
    }))!;
  }

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
  }

  testWidgets('한 번 그려 둔 판은 매번 그린 판과 같고, 바뀐 값도 바로 보인다', (tester) async {
    tester.view.physicalSize = _screen;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.runAsync(() async {
      final art = CharacterTopArt.instance..preload([..._cast, 'moai']);
      final assets = [
        for (final id in [..._cast, 'moai'])
          roomCharacterById(id).topAssetPath ?? roomCharacterById(id).assetPath,
        for (final name in const ['gun_top', 'gun_base'])
          'packages/game_russian_roulette/assets/games/russian_roulette/images/$name.webp',
      ];
      for (var i = 0; i < 100; i++) {
        if (assets.every((asset) => art.image(asset) != null)) break;
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
      expect(assets.map(art.image), everyElement(isNotNull));
    });

    final changes = <String, RouletteStageModel>{
      '총구 방향': _model(aim: math.pi / 2),
      '조준 빛': _model(wedge: .2),
      '원판이 튐': _model(bump: 1.06),
      '원판 숨김': _model(cylinder: false),
      '쓰러지는 중': _model(second: RouletteSeatState.dead, hitMs: 200),
      '쓰러짐': _model(second: RouletteSeatState.dead, hitMs: 1200),
      '탈락': _model(second: RouletteSeatState.out),
      '다른 캐릭터': _model(character: 'moai'),
      '고르기를 마침': _model(chosen: true),
      for (final action in RouletteAction.values)
        '공개 ${action.name}': _model(pick: action),
    };
    await show(tester, const ValueKey('reused'), _model());
    final direct = await shot(tester);
    await settle(tester);
    expect(_differences(await shot(tester), direct), 0, reason: '남긴 그림');

    for (final MapEntry(key: name, value: model) in changes.entries) {
      // 새로 연 무대의 첫 장은 언제나 직접 그린 것입니다.
      await show(tester, ValueKey(name), model);
      final expected = await shot(tester);
      expect(
        _differences(expected, direct),
        greaterThan(0),
        reason: '$name: 달라져야 하는 장면',
      );

      await show(tester, const ValueKey('reused'), _model());
      await settle(tester);
      await show(tester, const ValueKey('reused'), model);
      // 이름표는 총이 겨누면 서서히 금색이 되므로, 바뀐 직후에는 판만 견줍니다.
      final tags = find.byType(AnimatedContainer);
      expect(tags, findsNWidgets(model.seats.length));
      expect(
        _differences(
          await shot(tester),
          expected,
          except: [
            for (var i = 0; i < model.seats.length; i++)
              tester.getRect(tags.at(i)).inflate(1),
          ],
        ),
        0,
        reason: '$name: 바뀐 직후',
      );
      await tester.pump(const Duration(milliseconds: 250));
      await settle(tester);
      expect(
        _differences(await shot(tester), expected),
        0,
        reason: '$name: 그림으로 남긴 뒤',
      );
    }
    expect(tester.takeException(), isNull);
  });
}
