import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// 로그인·가입 화면은 휴대폰에만 있습니다. 시험의 기본 화면(800×600)은 태블릿
/// 배치라, 이 화면들을 볼 때는 휴대폰 크기로 바꿉니다.
void usePhoneView(WidgetTester tester) {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}
