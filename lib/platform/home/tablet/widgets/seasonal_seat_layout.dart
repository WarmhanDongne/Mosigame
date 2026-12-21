import 'package:flutter/material.dart';
import 'package:game_kit/mosi_ui/mosi_game_art.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:project00/platform/theme/seasonal_theme_art.dart';
import 'package:project00/platform/theme/special_day_theme_widgets.dart';

/// 게임 시작 전 자리 배치만 시즌 배경과 공통 강조색으로 감쌉니다.
/// Editor의 좌석·테이블·완료 연출과 게임 화면은 그대로 유지합니다.
class SeasonalSeatLayout extends StatelessWidget {
  const SeasonalSeatLayout({
    super.key,
    required this.seatTheme,
    required this.builder,
  });

  final MosiSeatTheme seatTheme;
  final Widget Function(MosiSeatTheme seatTheme) builder;

  @override
  Widget build(BuildContext context) {
    if (!SpecialDayThemeScope.of(context).enabled) {
      return builder(seatTheme);
    }
    final accent = MosiColors.resolve(context, MosiColors.violet);
    final foreground = accent.computeLuminance() > .48
        ? MosiColors.ink
        : MosiColors.white;
    final seasonalSeatTheme = MosiSeatTheme(
      ground: Colors.transparent,
      deep: seatTheme.deep,
      table: seatTheme.table,
      dots: seatTheme.dots,
      pill: accent.withValues(alpha: SeasonalThemeArt.seatPillOpacity),
      pillLine: accent.withValues(alpha: SeasonalThemeArt.seatPillLineOpacity),
      button: accent,
      buttonFg: foreground,
      selected: seatTheme.selected,
      ring: seatTheme.ring,
      teams: seatTheme.teams,
      tableFit: seatTheme.tableFit,
      tableDy: seatTheme.tableDy,
    );
    return SeasonalScene(scene: 'seat', child: builder(seasonalSeatTheme));
  }
}
