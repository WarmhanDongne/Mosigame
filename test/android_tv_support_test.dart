import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Android TV에 설치되고 홈 화면에 보이기 위한 등록입니다.
void main() {
  final manifest = File(
    'android/app/src/main/AndroidManifest.xml',
  ).readAsStringSync();

  test('터치와 카메라가 없어도 설치된다', () {
    for (final feature in [
      'android.software.leanback',
      'android.hardware.touchscreen',
      'android.hardware.camera',
      'android.hardware.camera.autofocus',
    ]) {
      expect(
        manifest,
        contains('android:name="$feature" android:required="false"'),
      );
    }
  });

  test('행사 아이콘으로 바뀌어도 TV 홈에 남는다', () {
    int count(String text) => text.allMatches(manifest).length;
    expect(
      count('android.intent.category.LEANBACK_LAUNCHER'),
      count('android.intent.category.LAUNCHER'),
    );
    expect(manifest, contains('android:banner="@drawable/tv_banner"'));
    expect(
      File(
        'android/app/src/main/res/drawable-xhdpi/tv_banner.png',
      ).existsSync(),
      isTrue,
    );
  });
}
