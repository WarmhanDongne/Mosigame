// 로비 1인칭 규칙 연출(lobby cinematic)에 쓸 ELEVEN 휴대폰 실제 화면 PNG를 뜹니다.
// 튜토리얼(1분 요약·첫 플레이) 휴대폰 화면도 같이 뜹니다.
// 시스템 맵 단계별 휴대폰 캡처도 같이 뜹니다.
// 타일·휴대폰 화면 모양이 바뀌면 이 테스트로 정지 이미지를 다시 만들어 자산을 교체해야 합니다.
// 단언 없음. 실행: flutter test test/lobby_shots_test.dart
// 결과: build/lobby_shots/*.png, build/tutorial_shots/*.png, build/system_map_shots/*.png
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
const _tutorialOut = 'build/tutorial_shots';
const _systemMapOut = 'build/system_map_shots';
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

/// 튜토리얼 디자인 프로토타입(1분 요약·첫 플레이)에 쓰인 휴대폰 화면을 게임 흐름 순서로 고릅니다.
/// 선공 쪽은 나 A, 후공 쪽(P03·P05·P06)은 나 B 시점입니다.
final _tutorialShots = <String, PhoneCase>{
  // 선공 뽑기 안내(뽑기 데이터 전): 태블릿에서 카드를 뽑아요
  'phone_p01': _case('P01'),
  // 선공 뽑기: 태블릿에서 카드를 뽑아요
  'phone_g1': _case('G1'),
  // 선공 뽑기 결과: 7 vs 3, 내가 선공
  'phone_g4': _case('G4'),
  // 5R 선공: 흑 6 선택, 제출 가능(2:1)
  'phone_p02': _case('P02'),
  // 5R 선공 제출 완료: 상대가 고르는 중
  'phone_p04': _case('P04'),
  // 5R 후공(B): 백 7 미리 선택, 선공 제출 전이라 잠김
  'phone_p03': _case('P03'),
  // 5R 후공(B): 내 차례, 백 7 선택, 제출 가능
  'phone_p05': _case('P05'),
  // 5R 결과: 태블릿에서 결과를 확인해요(3:1)
  'phone_g6': _case('G6'),
  // 5R 후공(B): 시간 초과로 0 자동 제출
  'phone_p06': _case('P06'),
  // 11R 선공: 마지막 타일 흑 11(4:5)
  'phone_p07': _case('P07'),
};

/// 시스템 맵(docs/engineering/MOSIGAME_SYSTEM_MAP.html) 단계별 휴대폰 캡처입니다.
/// 844×390 그대로 찍어 docs/engineering/screenshots/system-map/eleven_phone_*.jpg 로 옮깁니다.
final _systemMapShots = <String, PhoneCase>{
  'eleven_phone_draw': _case('G1'),
  'eleven_phone_draw_reveal': _case('G4'),
  'eleven_phone_first': _case('P02'),
  'eleven_phone_second': _case('P05'),
  'eleven_phone_result': _case('G6'),
  'eleven_phone_early_end': _case('G7'),
  'eleven_phone_final': _case('P08'),
  'eleven_phone_game_draw': _case('P10'),
};

final _shotKey = GlobalKey();

Future<void> _shot(
  WidgetTester tester,
  String name, {
  String out = _out,
  double ratio = 2,
}) async {
  final boundary =
      _shotKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: ratio);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    final dir = Directory(out)..createSync(recursive: true);
    File('${dir.path}/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());
  });
  // ignore: avoid_print
  print('saved $out/$name.png');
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

/// 글꼴·화면 크기를 맞추고 [shots]를 순서대로 찍습니다.
Future<void> _shootAll(
  WidgetTester tester,
  Map<String, PhoneCase> shots,
  String out, {
  double ratio = 2,
}) async {
  await tester.runAsync(loadElevenTestFonts);
  await _loadIconFont(tester);
  tester.view.physicalSize = _size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  // 첫 장면에서 그림이 아직 안 읽혀 비어 찍히지 않게 시점(uid)마다 한 번 미리 그립니다.
  final warmUids = <String>{};
  final warm = [
    for (final entry in shots.entries)
      if (warmUids.add(entry.value.uid)) (true, entry),
    for (final entry in shots.entries) (false, entry),
  ];
  for (final (isWarm, MapEntry(key: name, value: fixture)) in warm) {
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
              rules: (_) => const SizedBox(),
              turnProgress: 1,
            ),
          ),
        ),
      ),
    );
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 250));
    }
    if (isWarm) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 800)),
      );
      await tester.pump(const Duration(milliseconds: 100));
      continue;
    }
    await _shot(tester, name, out: out, ratio: ratio);
    await tester.pumpWidget(const SizedBox.shrink());
  }
}

void main() {
  testWidgets('ELEVEN 로비 연출 · 휴대폰(가로)', (tester) async {
    await _shootAll(tester, _shots, _out);
  });

  testWidgets('ELEVEN 튜토리얼 · 휴대폰(가로)', (tester) async {
    await _shootAll(tester, _tutorialShots, _tutorialOut);
  });

  testWidgets('ELEVEN 시스템 맵 · 휴대폰(가로)', (tester) async {
    await _shootAll(tester, _systemMapShots, _systemMapOut, ratio: 1);
  });
}
