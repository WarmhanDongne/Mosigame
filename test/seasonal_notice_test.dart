import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/mosi_ui/mosi_balanced_text.dart';
import 'package:project00/platform/theme/seasonal_theme_art.dart';
import 'package:project00/preview/seasonal_notice_preview.dart';

void main() {
  /// 시즌 공지는 글자 대신 시즌 그림 배지로 알아봅니다.
  void expectChristmasBadge() {
    final icon = find.descendant(
      of: find.byKey(const Key('platform-announcement-badge-season')),
      matching: find.byType(SvgPicture),
    );
    expect(icon, findsOneWidget);
    final loader = (icon.evaluate().single.widget as SvgPicture).bytesLoader;
    expect(
      (loader as SvgAssetLoader).assetName,
      SeasonalThemeArt.noticeIconAssets['christmas'],
    );
  }

  testWidgets('시즌 공지는 운영 본문과 상점 버튼 설정을 유지한다', (tester) async {
    tester.view.physicalSize = const Size(1024, 768);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const SeasonalNoticePreview());
    await tester.tap(find.text('공지 모달 열기'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expectChristmasBadge();
    expect(find.text('모시겜에 새로운 소식이 있어요'), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is MosiBalancedText &&
            widget.data == '공지 본문은 운영 사이트에 저장된 내용을 그대로 보여 줍니다.',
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
    expectChristmasBadge();
    expect(find.text('상점으로'), findsNothing);
    expect(find.text('닫기'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
