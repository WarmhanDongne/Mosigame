import 'package:flutter/material.dart';
import 'package:project00/platform/theme/platform_theme.dart';
import 'package:project00/platform/theme/special_day_theme.dart';
import 'package:project00/platform/theme/special_day_theme_widgets.dart';

/// 게임 패키지 화면에는 로비의 행사 팔레트/크기 설정을 상속하지 않습니다.
/// 화면과 그 화면에서 여는 다이얼로그가 같은 기본 테마를 사용합니다.
class GameVisualScope extends StatelessWidget {
  const GameVisualScope({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => SpecialDayThemeScope(
    data: SpecialDayThemeData.none,
    child: Theme(
      data: PlatformTheme.light(
        locale: Localizations.maybeLocaleOf(context),
        uiStyle: null,
      ),
      child: child,
    ),
  );
}
