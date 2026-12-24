import 'package:flutter_test/flutter_test.dart';
import 'package:project00/platform/theme/seasonal_theme_art.dart';

void main() {
  test('산타 모자는 얼굴 오른쪽으로 20% 이동해 방울이 바깥으로 넘어간다', () {
    expect(SeasonalThemeArt.santaHatLeftFactor, .20);
    expect(
      SeasonalThemeArt.santaHatLeftFactor +
          SeasonalThemeArt.santaHatWidthFactor -
          1,
      closeTo(.25, .001),
    );
  });
}
