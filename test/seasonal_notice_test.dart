import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/mosi_ui/mosi_balanced_text.dart';
import 'package:project00/preview/seasonal_notice_preview.dart';

void main() {
  testWidgets('시즌 공지는 운영 본문과 상점 버튼 설정을 유지한다', (tester) async {
    tester.view.physicalSize = const Size(1024, 768);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const SeasonalNoticePreview());
    await tester.tap(find.text('공지 모달 열기'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('CHRISTMAS'), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is MosiBalancedText && widget.data == '모시겜에 새로운 소식이 있어요',
      ),
      findsOneWidget,
    );
    expect(find.text('상점으로'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('닫기'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.byType(SwitchListTile));
    await tester.pump();
    await tester.tap(find.text('공지 모달 열기'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('상점으로'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('휴대폰 시즌 공지는 운영 설정이 켜져도 상점 버튼을 숨긴다', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const SeasonalNoticePreview());
    await tester.tap(find.text('공지 모달 열기'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('CHRISTMAS'), findsOneWidget);
    expect(find.text('상점으로'), findsNothing);
    expect(find.text('닫기'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
