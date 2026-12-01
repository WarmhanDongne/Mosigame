// 로비 1인칭 규칙 연출(lobby cinematic)에 쓸 ELEVEN 휴대폰 실제 화면 PNG를 뜹니다.
// 단언 없음. 실행: flutter test test/lobby_shots_test.dart
// 결과: build/lobby_shots/*.png
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_eleven/phone/noir_view.dart';
import 'package:game_eleven/shared/noir/noir_tokens.dart';

import 'phone/screen_fixtures.dart';
import 'support/eleven_test_support.dart';

const _out = 'build/lobby_shots';
const _size = Size(844, 390);

PhoneCase _case(String id) => phoneCases.firstWhere((item) => item.id == id);

/// 연출 순서대로 휴대폰(가로, 나는 A) 장면을 고릅니다.
final _shots = <String, PhoneCase>{
  // 선공 뽑기: 내 차례 안내
  'eleven_phone_1_g1': _case('G1'),
  // 선공 뽑기 결과: 7 vs 3, 내가 선공
  'eleven_phone_2_g4': _case('G4'),
  // 선공 타일 선택 중: 흑 6 선택
  'eleven_phone_3_p02': _case('P02'),
  // 선공 제출 완료: 상대 차례
  'eleven_phone_4_p04': _case('P04'),
  // 게임 종료: 최종 6:4로 이김
  'eleven_phone_5_p08': PhoneCase('P08', {
    ..._case('P08').public,
    'scores': {'a': 6, 'b': 4},
  }, text: 'WINNER'),
};

final _shotKey = GlobalKey();

Future<void> _shot(WidgetTester tester, String name, {double ratio = 2}) async {
  final boundary =
      _shotKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: ratio);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    final dir = Directory(_out)..createSync(recursive: true);
    File('${dir.path}/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());
  });
  // ignore: avoid_print
  print('saved $_out/$name.png');
}

/// 테스트 환경에는 머티리얼 아이콘 글꼴이 없어 네모로 그려지므로 SDK에서 직접 읽습니다.
Future<void> _loadIconFont(WidgetTester tester) => tester.runAsync(() async {
  final root = Platform.environment['FLUTTER_ROOT'];
  if (root == null) return;
  final file = File(
    '$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
  );
  if (!file.existsSync()) return;
  final loader = FontLoader('MaterialIcons')
    ..addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())));
  await loader.load();
});

void main() {
  testWidgets('ELEVEN 로비 연출 · 휴대폰(가로)', (tester) async {
    await tester.runAsync(loadElevenTestFonts);
    await _loadIconFont(tester);
    tester.view.physicalSize = _size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    // 첫 장면에서 그림이 아직 안 읽혀 비어 찍히지 않게 한 번 미리 그립니다.
    final warm = [_shots.entries.first, ..._shots.entries];
    for (final (index, MapEntry(key: name, value: fixture)) in warm.indexed) {
      await tester.pumpWidget(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          home: RepaintBoundary(
            key: _shotKey,
            child: Scaffold(
              backgroundColor: ElevenNoirColors.table,
              body: ElevenPhoneNoirView(
                game: fixture.game,
                uid: fixture.uid,
                screen: fixture.screen,
                stage: fixture.stage,
                selected: fixture.selected,
                submitting: false,
                onSelect: (_) {},
                onSubmit: () {},
                onExit: () {},
                onRules: () {},
                turnProgress: 1,
              ),
            ),
          ),
        ),
      );
      for (var i = 0; i < 12; i++) {
        await tester.pump(const Duration(milliseconds: 250));
      }
      if (index == 0) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 800)),
        );
        await tester.pump(const Duration(milliseconds: 100));
        continue;
      }
      await _shot(tester, name);
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });
}
