import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project00/preview/eleven_draw_to_game.dart';
import 'package:project00/preview/eleven_tablet_lobby.dart';
import 'package:project00/preview/final_call_tutorial_preview.dart';
import 'package:project00/preview/eleven_quick_tutorial_preview.dart';
import 'package:project00/preview/game_cinematic_preview.dart';
import 'package:project00/preview/game_settings_dialog_preview.dart';
import 'package:project00/preview/game_tutorial_preview.dart';
import 'package:project00/preview/game_rule_summary_preview.dart';
import 'package:project00/preview/liars_quick_tutorial_preview.dart';
import 'package:project00/preview/player_layout_editor_preview.dart';
import 'package:project00/preview/tablet_room_panel_preview.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  final previews = <String, Widget Function()>{
    '태블릿 방 패널': buildTabletRoomPanelPreview,
    'ELEVEN 태블릿 로비': buildElevenTabletLobbyPreview,
    'ELEVEN 선공 뽑기 → 본 게임 연결': buildElevenDrawToGamePreview,
    '자리 배치': buildPlayerLayoutEditorPreview,
    '게임 설정': buildGameSettingsDialogPreview,
    '게임 내부 룰북': buildGameRuleSummaryPreview,
    '공용 튜토리얼': buildGameTutorialPreview,
    '라이어스 튜토리얼': buildLiarsQuickTutorialPreview,
    '일레븐 게임 설명': buildElevenQuickTutorialPreview,
    '파이널콜 튜토리얼': buildFinalCallTutorialPreview,
    '게임 상세 연출': buildGameCinematicPreview,
  };

  for (final MapEntry(key: name, value: build) in previews.entries) {
    testWidgets('$name Preview가 독립 실행된다', (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(build());
      await tester.pump(const Duration(milliseconds: 100));

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });
  }

  testWidgets('공용 튜토리얼 Preview는 끝 화면 문구를 단어 단위로 줄바꿈한다', (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(buildGameTutorialPreview());
    await tester.pump();

    final titleFinder = find.byWidgetPredicate(
      (widget) => widget is Text && widget.semanticsLabel == '설명 보기가 끝났어요',
    );
    expect(titleFinder, findsOneWidget);
    expect(tester.widget<Text>(titleFinder).data, '설명 보기가\n끝났어요');
  });

  testWidgets('자리 배치 Preview는 첫 실행 안내 애니메이션을 재생한다', (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(buildPlayerLayoutEditorPreview());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 16));
    expect(find.byKey(const Key('seat-layout-tour-shade')), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 6500));
    await tester.pump();

    final prefs = await SharedPreferences.getInstance();
    expect(
      prefs.getBool('mosigame.actionTourSeen.preview-controller-0.seating'),
      isTrue,
    );
    final replay = find.byKey(const Key('preview-replay-seat-tour'));
    expect(replay, findsOneWidget);

    await tester.tap(replay);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 16));
    expect(find.byKey(const Key('seat-layout-tour-shade')), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 6500));
    await tester.pump();

    expect(
      prefs.getBool('mosigame.actionTourSeen.preview-controller-1.seating'),
      isTrue,
    );
  });

  testWidgets('자리 바꾸기 안내는 카드 색을 바꾸지 않고 위치만 이동한다', (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(buildPlayerLayoutEditorPreview());
    await tester.pump();

    final card = find.byKey(const ValueKey('seat-card-p1'));
    expect(card, findsOneWidget);
    final initialPosition = tester.getTopLeft(card);
    final initialDecoration =
        tester.widget<Container>(card).decoration! as BoxDecoration;

    // 안내는 2초 동안 갔다가 돌아오므로, 움직이는 순간을 찾아 확인합니다.
    var moved = false;
    for (var i = 0; i < 100 && !moved; i++) {
      await tester.pump(const Duration(milliseconds: 40));
      moved = tester.getTopLeft(card) != initialPosition;
    }

    final movingDecoration =
        tester.widget<Container>(card).decoration! as BoxDecoration;
    expect(moved, isTrue);
    expect(movingDecoration.color, initialDecoration.color);
    expect(movingDecoration.boxShadow, initialDecoration.boxShadow);
    expect(find.text('물안경'), findsOneWidget);
  });
}
