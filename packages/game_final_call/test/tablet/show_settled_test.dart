import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_final_call/shared/models/game_models.dart';
import 'package:game_final_call/tablet/screens/seat_geometry.dart';
import 'package:game_final_call/tablet/show/show_stage.dart';
import 'package:game_kit/characters/character_top_art.dart';
import 'package:game_kit/core/constants/room_character.dart';

const _cast = ['cat', 'elephant', 'kindbear', 'hedgehog'];

final _players = [
  for (var i = 0; i < _cast.length; i++)
    FinalCallPlayer(
      uid: 'u$i',
      nickname: '참가자 $i',
      characterId: _cast[i],
      seatIndex: i,
      team: FinalCallTeam.values[i % 2],
      status: 'alive',
      lives: 3,
    ),
];

const _cards = [
  FinalCallCard(id: 'y6', color: 'yellow', value: 6),
  FinalCallCard(id: 'b10', color: 'blue', value: 10),
  FinalCallCard(id: 'r1', color: 'red', value: 1),
  FinalCallCard(id: 'y7', color: 'yellow', value: 7),
];

FinalCallShowModel _model({
  String? callerUid,
  double open = 0,
  double flip = 0,
  int? score,
}) => FinalCallShowModel(
  seats: [
    for (final player in _players)
      FinalCallShowSeat(
        player: player,
        cards: open > 0 ? _cards : const [],
        flips: [for (final _ in _cards) flip],
        open: open,
        score: score,
      ),
  ],
  round: 1,
  deckCount: 24,
  callerUid: callerUid,
);

/// 눈에 띄게 다른 화소 수입니다. 가장자리의 반올림 차이(4 이하)는 세지 않습니다.
int _differences(Uint8List a, Uint8List b) {
  expect(a.length, b.length);
  var count = 0;
  for (var i = 0; i < a.length; i++) {
    if ((a[i] - b[i]).abs() > 4) count += 1;
  }
  return count;
}

/// 바닥과 손패를 그림으로 남겨도 매번 그린 것과 똑같이 보이는지 확인합니다.
void main() {
  Future<void> show(
    WidgetTester tester,
    Key key,
    FinalCallShowModel model,
  ) async {
    // 움직임을 끄면 숨쉬기와 전구가 멈춰 앞뒤 그림을 그대로 견줄 수 있습니다.
    await tester.pumpWidget(
      MediaQuery(
        data: MediaQueryData.fromView(
          tester.view,
        ).copyWith(disableAnimations: true),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: RepaintBoundary(
            key: const ValueKey('shot'),
            child: FinalCallShowStage(
              key: key,
              model: model,
              seatCenters: finalCallNormalizedSeatCenters(_players.length),
            ),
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

  testWidgets('한 번 그려 둔 바닥·손패는 매번 그린 것과 같고, 바뀐 값도 바로 보인다', (tester) async {
    tester.view.physicalSize = const Size(1194, 834);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.runAsync(() async {
      final art = CharacterTopArt.instance;
      final assets = [
        for (final id in _cast)
          roomCharacterById(id).topAssetPath ?? roomCharacterById(id).assetPath,
      ];
      for (var i = 0; i < 100; i++) {
        if ([for (final asset in assets) art.image(asset)].every((image) {
          return image != null;
        })) {
          break;
        }
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
      expect(assets.map(art.image), everyElement(isNotNull));
    });

    const reused = ValueKey('reused');
    for (final size in const [Size(1280, 800), Size(1194, 834)]) {
      tester.view.physicalSize = size;
      await show(tester, ValueKey('$size'), _model());
      final direct = await shot(tester);

      // 게임 중에 화면 크기가 바뀌어도 앞 크기의 그림을 쓰지 않습니다.
      tester.view.physicalSize = const Size(1024, 768);
      await show(tester, reused, _model());
      await settle(tester);
      tester.view.physicalSize = size;
      await show(tester, reused, _model());
      expect(_differences(await shot(tester), direct), 0, reason: '$size');
      await settle(tester);
      expect(_differences(await shot(tester), direct), 0, reason: '$size');

      // 남긴 바닥 위에서도 전구는 바로 빨갛게 바뀝니다.
      await show(tester, reused, _model(callerUid: 'u2'));
      expect(_differences(await shot(tester), direct), greaterThan(0));
    }

    // 놓고, 펼치고, 뒤집고, 점수가 나오면 바로 바뀌어야 합니다.
    final hands = <String, FinalCallShowModel>{
      '바닥에 놓음': _model(),
      '펼치는 중': _model(open: .5),
      '펼친 뒷면': _model(open: 1),
      '뒤집는 중': _model(open: 1, flip: .7),
      '앞면': _model(open: 1, flip: 1),
      '점수': _model(open: 1, flip: 1, score: 13),
    };
    Uint8List? last;
    for (final MapEntry(key: name, value: model) in hands.entries) {
      // 새로 연 무대의 첫 장은 언제나 직접 그린 것입니다.
      await show(tester, ValueKey(name), model);
      final expected = await shot(tester);
      if (last != null) {
        expect(_differences(expected, last), greaterThan(0), reason: name);
      }
      last = expected;
      await show(tester, reused, model);
      expect(_differences(await shot(tester), expected), 0, reason: name);
      // 점수판이 튀어나오는 움직임이 끝난 뒤에 견줍니다.
      await tester.pump(const Duration(seconds: 1));
      await settle(tester);
      final kept = await shot(tester);
      // 앱을 나갔다 오면 남긴 그림을 버리므로 다음 한 장은 직접 그린 것입니다.
      tester.binding
        ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
        ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump(const Duration(milliseconds: 16));
      expect(
        _differences(await shot(tester), kept),
        0,
        reason: '$name: 그림으로 남긴 뒤',
      );
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('결과 버튼은 리모컨의 확인으로도 눌린다', (tester) async {
    final log = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Row(
          children: [
            for (final name in ['home', 'restart'])
              FinalCallShowButton(
                text: name,
                width: 240,
                back: Colors.white,
                fore: Colors.black,
                onTap: () => log.add(name),
              ),
          ],
        ),
      ),
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.select);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.select);
    expect(log, ['home', 'restart']);
  });
}
