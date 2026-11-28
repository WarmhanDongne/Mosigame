// [ui_snapshots_test.dart] 는 로비 연출 시안을 실제 화면과 똑같이 맞추기 위해
// 게임 위젯을 PNG로 떠 주는 보조 도구이다.
//
// 실행:  flutter test test/ui_snapshots_test.dart
// 결과:  build/ui_snapshots/*.png
//
// 검사는 하지 않습니다(단언 없음).

import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:game_liars_poker/shared/widgets/card_face_view.dart';
import 'package:game_liars_poker/shared/widgets/pressable_button.dart';
import 'package:game_liars_poker/shared/widgets/wood_table_background.dart';
import 'package:game_liars_poker/phone/widgets/my_profile_plate.dart';
import 'package:game_liars_poker/gen/assets.gen.dart' as liars_assets;
import 'package:game_liars_poker/game_assets.dart';

import 'package:game_final_call/shared/widgets/card_view.dart';
import 'package:game_final_call/shared/widgets/party_pop.dart';
import 'package:game_final_call/shared/models/game_models.dart';
import 'package:game_final_call/phone/widgets/game_actions.dart';
import 'package:game_final_call/game_theme.dart';

import 'package:game_russian_roulette/ui.dart';

const _outDir = 'build/ui_snapshots';

Future<void> _shoot(
  WidgetTester tester,
  String name,
  Widget child, {
  required Size logical,
  Color background = const Color(0xFF1A0906),
}) async {
  tester.view.devicePixelRatio = 2;
  tester.view.physicalSize = logical * 2;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final key = GlobalKey();
  await tester.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Directionality(
        textDirection: TextDirection.ltr,
        child: RepaintBoundary(
          key: key,
          child: SizedBox(
            width: logical.width,
            height: logical.height,
            // Material이 없으면 글자 밑에 디버그용 노란 밑줄이 생깁니다.
            child: Material(
              type: MaterialType.transparency,
              child: ColoredBox(color: background, child: child),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pump(const Duration(milliseconds: 700));

  final boundary =
      key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final bytes = await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 2);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    return data;
  });
  final dir = Directory(_outDir)..createSync(recursive: true);
  File('${dir.path}/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());
  // ignore: avoid_print
  print('saved $_outDir/$name.png');
}

/// 테스트 환경에는 글꼴이 없어 글자가 네모로 나옵니다. 실제 글꼴을 직접 올립니다.
Future<void> _loadFonts() async {
  const files = <String, List<String>>{
    'IBMPlexSansKR': [
      'packages/game_kit/assets/fonts/IBMPlexSansKR-Regular.ttf',
      'packages/game_kit/assets/fonts/IBMPlexSansKR-Bold.ttf',
    ],
    'SpaceGrotesk': ['packages/game_kit/assets/fonts/SpaceGrotesk-Bold.ttf'],
    'DoHyeon': ['packages/game_kit/assets/fonts/DoHyeon-Regular.ttf'],
  };
  for (final entry in files.entries) {
    for (final family in [entry.key, 'packages/game_kit/${entry.key}']) {
      final loader = FontLoader(family);
      for (final path in entry.value) {
        final file = File(path);
        if (!file.existsSync()) continue;
        loader.addFont(
          Future<ByteData>.value(ByteData.view(file.readAsBytesSync().buffer)),
        );
      }
      await loader.load();
    }
  }
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await _loadFonts();
  });

  //=================== 라이어스 ===================
  testWidgets('라이어스 · 카드 낱장', (tester) async {
    const faces = <String, LiarsCardFace>{
      'liars_card_truth': LiarsCardFace.truth,
      'liars_card_lie': LiarsCardFace.lie,
      'liars_card_back': LiarsCardFace.back,
    };
    for (final entry in faces.entries) {
      await _shoot(
        tester,
        entry.key,
        Center(
          child: LiarsPokerCardView(
            face: entry.value,
            width: 200,
            rounded: true,
          ),
        ),
        logical: const Size(230, 350),
        background: const Color(0xFF1A0906),
      );
    }
  });

  testWidgets('라이어스 · 휴대폰 화면', (tester) async {
    const w = 390.0, h = 844.0, pad = 20.0;
    await _shoot(
      tester,
      'liars_phone',
      Stack(
        children: [
          const Positioned.fill(child: LiarsPokerWoodTableBackground()),
          const Positioned(
            top: 50,
            left: pad,
            right: pad,
            child: LiarsPokerMyProfilePlate(
              nickname: '양동이',
              characterId: 'bucket',
            ),
          ),
          for (var i = 0; i < 5; i++)
            Positioned(
              top: 250 + (i - 2) * 35,
              left: w / 2 - 169 / 2 + (i - 2) * 35,
              child: LiarsPokerCardView(
                face: i.isEven ? LiarsCardFace.truth : LiarsCardFace.lie,
                width: 169,
                rounded: true,
              ),
            ),
          const Positioned(
            bottom: 38,
            left: 0,
            right: 0,
            child: Center(
              child: LiarsPokerArcadeButtonSurface(
                label: 'Liar',
                width: 289.5,
                height: 193,
                pressed: false,
                enabled: true,
              ),
            ),
          ),
        ],
      ),
      logical: const Size(w, h),
      background: const Color(0xFF160C1F),
    );
  });

  testWidgets('라이어스 · 태블릿 화면', (tester) async {
    const w = 1194.0, h = 834.0;
    const seats = [
      Offset(.22, .22),
      Offset(.78, .22),
      Offset(.78, .78),
      Offset(.22, .78),
    ];
    const counts = [3, 4, 2, 5];
    await _shoot(
      tester,
      'liars_tablet',
      Stack(
        children: [
          const Positioned.fill(child: LiarsPokerWoodTableBackground()),
          for (var i = 0; i < seats.length; i++)
            Positioned(
              left: seats[i].dx * w - 41,
              top: seats[i].dy * h - 52,
              width: 82,
              height: 104,
              child: Transform.rotate(
                // 실제 코드와 같은 각도: 자리 → 중앙 방향 + 90° + 180°
                angle:
                    math.atan2(
                      h / 2 - seats[i].dy * h,
                      w / 2 - seats[i].dx * w,
                    ) +
                    math.pi / 2,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    liars_assets
                        .Assets
                        .games
                        .liarsPoker
                        .images
                        .cards
                        .cardCount
                        .game
                        .image(fit: BoxFit.contain),
                    // 숫자는 표시물 가운데(검은 칸)에서 x로 5만큼 민 자리입니다.
                    Transform.translate(
                      offset: const Offset(5, 0),
                      child: Text(
                        '${counts[i]}',
                        style: const TextStyle(
                          // 기본 글꼴이 없는 테스트 환경에서 숫자가 네모로
                          // 나오지 않도록 실제 본문 글꼴을 지정합니다.
                          fontFamily: 'packages/game_kit/IBMPlexSansKR',
                          color: Colors.black,
                          fontSize: 36,
                          height: 1,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          Positioned(
            left: w / 2 - 70,
            top: h / 2 - 112,
            child: Transform.rotate(
              angle: 135 * math.pi / 180,
              child: const LiarsPokerCardView(
                face: LiarsCardFace.back,
                width: 140,
                rounded: true,
              ),
            ),
          ),
        ],
      ),
      logical: const Size(w, h),
      background: const Color(0xFF1A0906),
    );
  });

  testWidgets('라이어스 · 태블릿 화면(가운데 비움)', (tester) async {
    const w = 1194.0, h = 834.0;
    const seats = [
      Offset(.22, .22),
      Offset(.78, .22),
      Offset(.78, .78),
      Offset(.22, .78),
    ];
    const counts = [3, 4, 2, 5];
    await _shoot(
      tester,
      'liars_tablet_empty',
      Stack(
        children: [
          const Positioned.fill(child: LiarsPokerWoodTableBackground()),
          for (var i = 0; i < seats.length; i++)
            Positioned(
              left: seats[i].dx * w - 41,
              top: seats[i].dy * h - 52,
              width: 82,
              height: 104,
              child: Transform.rotate(
                // 실제 코드와 같은 각도: 자리 → 중앙 방향 + 90° + 180°
                angle:
                    math.atan2(
                      h / 2 - seats[i].dy * h,
                      w / 2 - seats[i].dx * w,
                    ) +
                    math.pi / 2,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    liars_assets
                        .Assets
                        .games
                        .liarsPoker
                        .images
                        .cards
                        .cardCount
                        .game
                        .image(fit: BoxFit.contain),
                    // 숫자는 표시물 가운데(검은 칸)에서 x로 5만큼 민 자리입니다.
                    Transform.translate(
                      offset: const Offset(5, 0),
                      child: Text(
                        '${counts[i]}',
                        style: const TextStyle(
                          // 기본 글꼴이 없는 테스트 환경에서 숫자가 네모로
                          // 나오지 않도록 실제 본문 글꼴을 지정합니다.
                          fontFamily: 'packages/game_kit/IBMPlexSansKR',
                          color: Colors.black,
                          fontSize: 36,
                          height: 1,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
      logical: const Size(w, h),
      background: const Color(0xFF1A0906),
    );
  });

  //=================== 파이널콜 ===================
  testWidgets('파이널콜 · 카드 낱장', (tester) async {
    const cards = <String, FinalCallCard?>{
      'fc_card_red': FinalCallCard(id: 'r9', color: 'red', value: 9),
      'fc_card_blue': FinalCallCard(id: 'b7', color: 'blue', value: 7),
      'fc_card_green': FinalCallCard(id: 'g10', color: 'green', value: 10),
      'fc_card_yellow': FinalCallCard(id: 'y4', color: 'yellow', value: 4),
      'fc_card_back': null,
    };
    for (final entry in cards.entries) {
      await _shoot(
        tester,
        entry.key,
        Center(
          child: FinalCallCardView(
            card: entry.value,
            faceDown: entry.value == null,
            width: 160,
          ),
        ),
        logical: const Size(190, 270),
        background: FinalCallColors.night,
      );
    }
  });

  testWidgets('파이널콜 · CALL 버튼', (tester) async {
    await _shoot(
      tester,
      'fc_call_button',
      Center(
        child: SizedBox(
          width: 300,
          child: FinalCallHoldToCallButton(enabled: true, onCall: () {}),
        ),
      ),
      logical: const Size(340, 150),
      background: FinalCallColors.night,
    );
  });

  testWidgets('파이널콜 · 배경', (tester) async {
    await _shoot(
      tester,
      'fc_background',
      const FinalCallPopBackground(),
      logical: const Size(390, 320),
      background: FinalCallColors.night,
    );
  });

  //=================== 러시안 룰렛 ===================
  testWidgets('러시안룰렛 · 총', (tester) async {
    await _shoot(
      tester,
      'rr_gun',
      const Center(child: RouletteRevolver(size: 320)),
      logical: const Size(360, 360),
      background: RouletteColors.ink,
    );
  });

  testWidgets('러시안룰렛 · 방패', (tester) async {
    await _shoot(
      tester,
      'rr_shield',
      const Center(child: RouletteShieldTop(width: 200)),
      logical: const Size(240, 150),
      background: RouletteColors.ink,
    );
  });

  testWidgets('러시안룰렛 · 프로필', (tester) async {
    await _shoot(
      tester,
      'rr_profile',
      const Center(child: RouletteProfile(characterId: 'bucket', size: 120)),
      logical: const Size(170, 170),
      background: RouletteColors.ink,
    );
  });

  testWidgets('파이널콜 · 휴대폰 화면', (tester) async {
    const w = 390.0, h = 844.0;
    await _shoot(
      tester,
      'fc_phone',
      Stack(
        children: [
          const Positioned.fill(child: FinalCallPopBackground()),
          // 내 차례 안내
          Positioned(
            top: 54,
            left: 0,
            right: 0,
            child: Center(
              child: Text(
                '내 차례!',
                style: finalCallPopText(
                  26,
                  color: FinalCallColors.lilac,
                  shadows: finalCallPopOutline(3),
                ),
              ),
            ),
          ),
          // 손패 4장 (규칙: 손패는 4장)
          Positioned(
            top: 150,
            left: 0,
            right: 0,
            child: Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: const [
                  FinalCallCardView(
                    card: FinalCallCard(id: 'r7', color: 'red', value: 7),
                    width: 84,
                  ),
                  SizedBox(width: 6),
                  FinalCallCardView(
                    card: FinalCallCard(id: 'r3', color: 'red', value: 3),
                    width: 84,
                  ),
                  SizedBox(width: 6),
                  FinalCallCardView(
                    card: FinalCallCard(id: 'b7', color: 'blue', value: 7),
                    width: 84,
                    selected: true,
                  ),
                  SizedBox(width: 6),
                  FinalCallCardView(
                    card: FinalCallCard(id: 'y2', color: 'yellow', value: 2),
                    width: 84,
                  ),
                ],
              ),
            ),
          ),
          // 내 점수 (같은 숫자 7+7 = 14)
          Positioned(
            top: 300,
            left: 0,
            right: 0,
            child: Center(
              child: FinalCallPopBox(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 8,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '내 점수',
                      style: finalCallPopText(15, color: FinalCallColors.muted),
                    ),
                    const SizedBox(width: 10),
                    Text('14', style: finalCallPopText(26)),
                  ],
                ),
              ),
            ),
          ),
          // 조작 패널: 어디서 가져올까요? + 덱/공개 카드 + 꾹 눌러서 선언
          Positioned(
            left: 16,
            right: 16,
            bottom: 24,
            child: FinalCallPopBox(
              padding: const EdgeInsets.all(14),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '어디서 가져올까요?',
                    style: finalCallPopText(15, color: FinalCallColors.muted),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          children: [
                            const FinalCallCardView(faceDown: true, width: 44),
                            const SizedBox(height: 6),
                            Text('덱', style: finalCallPopText(16)),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          children: [
                            const FinalCallCardView(
                              card: FinalCallCard(
                                id: 'g9',
                                color: 'green',
                                value: 9,
                              ),
                              width: 44,
                            ),
                            const SizedBox(height: 6),
                            Text('공개 카드', style: finalCallPopText(16)),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  FinalCallHoldToCallButton(enabled: true, onCall: () {}),
                ],
              ),
            ),
          ),
        ],
      ),
      logical: const Size(w, h),
      background: FinalCallColors.night,
    );
  });

  testWidgets('파이널콜 · 태블릿 화면', (tester) async {
    const w = 1194.0, h = 834.0;
    await _shoot(
      tester,
      'fc_tablet',
      Stack(
        children: [
          const Positioned.fill(child: FinalCallPopBackground(spacing: 34)),
          Positioned(
            left: 0,
            right: 0,
            top: h / 2 - 110,
            child: Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: const [
                  FinalCallCardView(faceDown: true, width: 130),
                  SizedBox(width: 40),
                  FinalCallCardView(
                    card: FinalCallCard(id: 'r9', color: 'red', value: 9),
                    width: 130,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      logical: const Size(w, h),
      background: FinalCallColors.night,
    );
  });

  testWidgets('러시안룰렛 · 태블릿 화면', (tester) async {
    const w = 1194.0, h = 834.0;
    const seats = [
      Offset(.22, .22),
      Offset(.78, .22),
      Offset(.78, .78),
      Offset(.22, .78),
    ];
    await _shoot(
      tester,
      'rr_tablet',
      Stack(
        children: [
          for (var i = 0; i < seats.length; i++)
            Positioned(
              left: seats[i].dx * w - 55,
              top: seats[i].dy * h - 55,
              child: const RouletteProfile(characterId: 'bucket', size: 110),
            ),
          Positioned(
            left: w / 2 - 190,
            top: h / 2 - 190,
            child: const RouletteRevolver(size: 380),
          ),
          Positioned(
            left: .78 * w - 100,
            top: .78 * h - 130,
            child: const RouletteShieldTop(width: 200),
          ),
        ],
      ),
      logical: const Size(w, h),
      background: RouletteColors.ink,
    );
  });

  testWidgets('러시안룰렛 · 휴대폰 화면', (tester) async {
    const w = 390.0, h = 844.0;
    await _shoot(
      tester,
      'rr_phone',
      Stack(
        children: [
          Positioned(
            left: 16,
            top: 50,
            child: Row(
              children: const [
                RouletteProfile(characterId: 'bucket', size: 46),
                SizedBox(width: 10),
                RouletteActionChip(action: RouletteAction.spin),
              ],
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            top: 150,
            child: Center(
              child: Text(
                '행동을 선택하세요',
                style: RouletteType.body(15, RouletteColors.sub),
              ),
            ),
          ),
          // 좌우 반반 큰 버튼 자리(실제 _HalfButton 구성과 같은 색·크기)
          Positioned(
            left: 0,
            right: 0,
            bottom: 60,
            height: 190,
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    color: RouletteColors.red,
                    padding: const EdgeInsets.fromLTRB(16, 20, 16, 20),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.rotate_right,
                          color: RouletteColors.cream,
                          size: 40,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '돌리기',
                          style: RouletteType.display(30, RouletteColors.cream),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '총구 +1칸',
                          style: RouletteType.body(
                            13,
                            RouletteColors.cream,
                            height: 1.45,
                          ),
                        ),
                        Text(
                          '이번 턴 방어 불가',
                          style: RouletteType.body(
                            13,
                            RouletteColors.cream,
                            height: 1.45,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  child: Container(
                    color: RouletteColors.cream,
                    padding: const EdgeInsets.fromLTRB(16, 20, 16, 20),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.shield,
                          color: RouletteColors.ink,
                          size: 40,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '방패',
                          style: RouletteType.display(30, RouletteColors.ink),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '총구 그대로',
                          style: RouletteType.body(
                            13,
                            RouletteColors.line,
                            height: 1.45,
                          ),
                        ),
                        Text(
                          '맞아도 생존',
                          style: RouletteType.body(
                            13,
                            RouletteColors.line,
                            height: 1.45,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 20,
            child: Center(
              child: Text(
                '아무것도 안 하기',
                style: RouletteType.body(13, RouletteColors.dim),
              ),
            ),
          ),
        ],
      ),
      logical: const Size(w, h),
      background: RouletteColors.ink,
    );
  });
}
