import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/mosi_ui/mosi_motion.dart';
import 'package:game_kit/phone/widgets/screen_fit.dart';

void main() {
  /// [device] 크기의 기기에서 안쪽 화면이 받은 값입니다.
  Future<MediaQueryData> shown(WidgetTester tester, Size device) async {
    tester.view.devicePixelRatio = 2;
    tester.view.physicalSize = device * 2;
    tester.view.viewPadding = const FakeViewPadding(top: 80);
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    late MediaQueryData data;
    await tester.pumpWidget(
      PhoneScreenFit(
        child: Builder(
          builder: (context) {
            data = MediaQuery.of(context);
            return const SizedBox.expand();
          },
        ),
      ),
    );
    return data;
  }

  testWidgets('휴대폰은 짧은 쪽이 늘 390이고 글자 크기 설정을 따르지 않는다', (tester) async {
    for (final device in const [
      Size(320, 568),
      Size(360, 780),
      Size(430, 932),
      Size(932, 430),
    ]) {
      final data = await shown(tester, device);
      expect(data.size.shortestSide, moreOrLessEquals(390), reason: '$device');
      expect(
        data.size.aspectRatio,
        moreOrLessEquals(device.aspectRatio),
        reason: '$device',
      );
      expect(
        data.viewPadding.top * device.shortestSide / 390,
        moreOrLessEquals(40),
        reason: '$device',
      );
      expect(data.textScaler, TextScaler.noScaling);
    }
  });

  testWidgets('태블릿은 크기를 바꾸지 않는다', (tester) async {
    final data = await shown(tester, const Size(1194, 834));
    expect(data.size, const Size(1194, 834));
  });

  testWidgets('누른 자리는 맞춘 화면의 좌표로 잰다', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(780, 1688) / 1.5;
    addTearDown(tester.view.reset);
    final key = GlobalKey();
    await tester.pumpWidget(
      PhoneScreenFit(
        child: MaterialApp(
          home: Align(
            alignment: Alignment.bottomRight,
            child: SizedBox(key: key, width: 100, height: 50),
          ),
        ),
      ),
    );
    final origin = mosiOriginOf(key.currentContext!)!;
    expect(origin.width, moreOrLessEquals(100, epsilon: .01));
    expect(origin.right, moreOrLessEquals(390, epsilon: .01));
  });
}
