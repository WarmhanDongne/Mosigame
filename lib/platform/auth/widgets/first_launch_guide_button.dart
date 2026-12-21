import 'package:flutter/material.dart';
import 'package:game_kit/localization/game_locale.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:project00/platform/auth/widgets/first_launch_guide.dart';
import 'package:project00/platform/sound/lobby_music.dart';
import 'package:project00/platform/theme/platform_ui_dimensions.dart';

/// 로비에서 첫 실행 안내(게임 방법)를 다시 엽니다. 로비 음악은 끊지 않습니다.
///
/// 도움말 버튼과 태블릿 로고 메뉴의 "게임 방법"이 함께 씁니다.
void openFirstLaunchGuide(BuildContext context, {required bool forTablet}) {
  LobbyMusic.keepPlayingDuringRoute(
    context,
    () => Navigator.of(context).push<void>(
      MosiPageRoute<void>(
        builder: (routeContext) => FirstLaunchGuide(
          key: const ValueKey('first-launch-guide'),
          forTablet: forTablet,
          onFinished: () {
            final route = ModalRoute.of(routeContext);
            if (route != null) Navigator.of(routeContext).removeRoute(route);
          },
        ),
      ),
    ),
  );
}

/// 로비에서 첫 실행 안내를 다시 여는 공통 도움말 버튼입니다.
class FirstLaunchGuideButton extends StatelessWidget {
  const FirstLaunchGuideButton({
    super.key,
    required this.forTablet,
    required this.foreground,
    this.diameter = PlatformUiDimensions.helpIconDiameter,
    this.borderWidth = PlatformUiDimensions.helpIconBorderWidth,
  });

  final bool forTablet;
  final Color foreground;

  /// 동그라미 지름과 테두리 두께입니다. 옆 버튼들과 크기를 맞출 때 바꿉니다.
  final double diameter;
  final double borderWidth;

  void _open(BuildContext context) =>
      openFirstLaunchGuide(context, forTablet: forTablet);

  @override
  Widget build(BuildContext context) {
    final color = context.mosiColor(foreground);
    return MosiPressSink(
      child: IconButton(
        key: ValueKey(
          forTablet
              ? 'tablet-first-launch-guide-button'
              : 'phone-first-launch-guide-button',
        ),
        tooltip: GameLocale.select(
          ko: '처음 사용 안내 다시 보기',
          en: 'Replay getting started guide',
          zhHans: '重新查看首次使用指南',
          zhHant: '重新查看首次使用指南',
        ),
        onPressed: () => _open(context),
        constraints: BoxConstraints.tightFor(width: diameter, height: diameter),
        style: IconButton.styleFrom(
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          minimumSize: Size.zero,
          fixedSize: Size.square(diameter),
        ),
        icon: Container(
          width: diameter,
          height: diameter,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: color, width: borderWidth),
          ),
          child: Text(
            '?',
            style: MosiFonts.grotesk(
              size: PlatformUiDimensions.text20,
              color: color,
            ),
          ),
        ),
        padding: EdgeInsets.zero,
      ),
    );
  }
}
