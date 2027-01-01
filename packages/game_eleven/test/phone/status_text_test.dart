// 휴대폰 상태 안내 글자: 획이 뭉치지 않도록 앱에 들어 있는 글꼴의 600으로 그린다.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_eleven/game_copy.dart';
import 'package:game_eleven/phone/noir_view.dart';
import 'package:game_eleven/phone/widgets/cork_note.dart';
import 'package:game_eleven/shared/noir/noir_text.dart';
import 'package:game_eleven/shared/noir/noir_tokens.dart';
import 'package:game_kit/localization/game_locale.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';

import '../support/eleven_test_support.dart';
import 'screen_fixtures.dart';

const _bundled = 'packages/${MosiFonts.package}/${MosiFonts.body}';

void main() {
  setUpAll(loadElevenTestFonts);
  tearDown(() => GameLocale.current = const Locale('ko'));

  Future<TextStyle> noteStyle(
    WidgetTester tester,
    String message, {
    int? tile,
  }) async {
    tester.view.physicalSize = ElevenRoomLayout.size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: ElevenCorkNote(message: message, tile: tile),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    return tester.widget<Text>(find.text(message)).style!;
  }

  testWidgets('코르크판 종이의 안내는 모두 앱에 들어 있는 글꼴 600이다', (tester) async {
    for (final message in [
      ElevenScreenCopy.drawOnTablet,
      ElevenScreenCopy.drawOtherFirst,
      ElevenScreenCopy.noteOtherDrawing,
      ElevenScreenCopy.noteRevealing,
      ElevenScreenCopy.drawIAmFirst,
      ElevenScreenCopy.drawOtherIsFirst,
      ElevenScreenCopy.noteOtherChoosing,
      ElevenScreenCopy.noteSubmitted,
      ElevenScreenCopy.checkResultOnTablet,
      ElevenScreenCopy.earlyEndTitle,
    ]) {
      final style = await noteStyle(tester, message);
      expect(style.fontFamily, _bundled, reason: message);
      expect(style.fontWeight, FontWeight.w600, reason: message);
    }
    final auto = await noteStyle(
      tester,
      ElevenScreenCopy.noteAutoSubmitted,
      tile: 6,
    );
    expect(auto.fontFamily, _bundled);
    expect(auto.fontWeight, FontWeight.w600);
  });

  testWidgets('상단 칸의 꼬리표와 문구도 같은 글꼴이고 시안 크기로 그린다', (tester) async {
    Future<void> chip(String message) => tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: SizedBox(
            width: 500,
            child: ElevenPhoneStatusChip(
              tag: ElevenScreenCopy.tagFirst(5),
              message: message,
            ),
          ),
        ),
      ),
    );
    TextStyle style(String text) => tester.widget<Text>(find.text(text)).style!;

    await chip(ElevenScreenCopy.firstChoose);
    for (final (text, size) in [
      (ElevenScreenCopy.tagFirst(5), 17.0),
      (ElevenScreenCopy.firstChoose, 22.0),
    ]) {
      expect(style(text).fontFamily, _bundled, reason: text);
      expect(style(text).fontWeight, FontWeight.w600, reason: text);
      expect(style(text).fontSize, size, reason: text);
    }

    // 문구가 없으면 꼬리표만 크게 쓴다.
    await chip('');
    expect(style(ElevenScreenCopy.tagFirst(5)).fontSize, 22);
  });

  testWidgets('종료 화면 아래 띠도 같은 글꼴을 쓴다', (tester) async {
    final fixture = phoneCases.firstWhere((c) => c.id == 'P08');
    tester.view.physicalSize = ElevenRoomLayout.size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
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
          ),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 8));
    final style = tester
        .widget<Text>(find.text(ElevenScreenCopy.waitingForTablet))
        .style!;
    expect(style.fontFamily, _bundled);
    expect(style.fontWeight, FontWeight.w600);
  });

  test('상단 안내 문구도 같은 글꼴과 굵기를 쓴다', () {
    final style = ElevenNoirText.topBar();
    expect(style.fontFamily, _bundled);
    expect(style.fontWeight, FontWeight.w600);
    expect(style.fontSize, 17);
  });

  test('중국어 안내는 한국어 글꼴 대신 기기의 중국어 글꼴을 쓴다', () {
    GameLocale.current = const Locale.fromSubtags(
      languageCode: 'zh',
      scriptCode: 'Hans',
    );
    expect(ElevenNoirText.status(17).fontFamily, 'PingFang SC');
    GameLocale.current = const Locale.fromSubtags(
      languageCode: 'zh',
      scriptCode: 'Hant',
    );
    expect(ElevenNoirText.status(17).fontFamily, 'PingFang TC');
  });
}
