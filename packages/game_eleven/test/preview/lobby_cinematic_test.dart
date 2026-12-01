// 로비 1인칭 연출의 ELEVEN 태블릿 보드가 32초 동안 시안 장면 순서대로 바뀌는지 확인합니다.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_eleven/game_copy.dart';
import 'package:game_eleven/preview/lobby_cinematic.dart';
import 'package:game_kit/localization/game_locale.dart';

import '../support/eleven_test_support.dart';

Future<void> _pumpAt(WidgetTester tester, double t) async {
  await tester.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Center(
        child: FittedBox(child: ElevenCinematicTablet(t: t)),
      ),
    ),
  );
}

/// [t]초에 보이는(투명도 > 0) 장면 번호들입니다.
Set<int> _visibleLayers(double t) => {
  for (var i = 0; i < elevenCinematicLayerKeys.length; i++)
    if (ElevenCinematicTablet.layerOpacity(i, t) > 0) i,
};

void main() {
  setUpAll(loadElevenTestFonts);

  setUp(() {
    final binding = TestWidgetsFlutterBinding.ensureInitialized();
    binding.platformDispatcher.views.first.physicalSize = const Size(1194, 834);
    binding.platformDispatcher.views.first.devicePixelRatio = 1;
  });

  tearDown(() {
    final view =
        TestWidgetsFlutterBinding.instance.platformDispatcher.views.first;
    view.resetPhysicalSize();
    view.resetDevicePixelRatio();
  });

  test('장면은 시안 시간표대로 이어지고 한 바퀴 뒤 처음으로 돌아온다', () {
    expect(_visibleLayers(1), {0});
    expect(_visibleLayers(10), {1});
    expect(_visibleLayers(15), {2});
    expect(_visibleLayers(21), {3});
    expect(_visibleLayers(26), {4});
    // 0.2초 교차 구간에서는 두 장면이 함께 보입니다.
    expect(_visibleLayers(7.7), {0, 1});
    expect(_visibleLayers(31.9), {0, 4});
  });

  testWidgets('0–32초 모든 시각에서 예외·넘침 없이 그린다', (tester) async {
    for (var t = 0.0; t <= elevenCinematicLoop; t += .5) {
      await _pumpAt(tester, t);
      expect(tester.takeException(), isNull, reason: '$t초');
    }
  });

  testWidgets('장면마다 핵심 문구가 보인다', (tester) async {
    GameLocale.current = const Locale('ko');

    // 선공 뽑기: 7 공개 뒤 '선공' 문구.
    await _pumpAt(tester, 6.6);
    expect(find.byKey(elevenCinematicLayerKeys[0]), findsOneWidget);
    expect(find.text('7'), findsOneWidget);
    expect(find.text(ElevenCopy.first), findsWidgets);

    // 제출 흐름: 남은 타일 줄.
    await _pumpAt(tester, 9);
    expect(find.byKey(elevenCinematicLayerKeys[1]), findsOneWidget);
    expect(find.text(ElevenScreenCopy.remainingTiles), findsNWidgets(2));

    // 결과: 승리·패배 큰 문구.
    await _pumpAt(tester, 14.2);
    expect(find.text(ElevenScreenCopy.resultBannerWin), findsWidgets);
    expect(find.text(ElevenScreenCopy.resultBannerLose), findsWidgets);

    // 동점.
    await _pumpAt(tester, 21);
    expect(find.byKey(elevenCinematicLayerKeys[3]), findsOneWidget);
    expect(find.text(ElevenScreenCopy.resultBannerDraw), findsWidgets);

    // 최종 결과 6 : 4.
    await _pumpAt(tester, 26);
    expect(find.byKey(elevenCinematicLayerKeys[4]), findsOneWidget);
    expect(find.text(ElevenScreenCopy.finalScoreLabel), findsNWidgets(2));
    expect(find.text(ElevenScreenCopy.pillWin), findsOneWidget);
  });

  testWidgets('네 언어 모두 넘침 없이 그린다', (tester) async {
    addTearDown(() => GameLocale.current = const Locale('ko'));
    for (final locale in const [
      Locale('ko'),
      Locale('en'),
      Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hans'),
      Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant'),
    ]) {
      GameLocale.current = locale;
      for (final t in const [1.0, 6.6, 9.0, 14.2, 21.0, 26.0]) {
        await _pumpAt(tester, t);
        expect(tester.takeException(), isNull, reason: '$locale $t초');
      }
    }
  });
}
