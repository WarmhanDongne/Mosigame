import 'package:flutter/material.dart';
import 'package:project00/platform/theme/platform_theme.dart';
import 'package:project00/platform/theme/seasonal_theme_art.dart';
import 'package:project00/platform/theme/seasonal_theme_schedule.dart';
import 'package:project00/platform/theme/special_day_theme.dart';
import 'package:project00/platform/theme/special_day_theme_widgets.dart';

void main() => runApp(const ChristmasLightsMotionPreview());

/// 운영 로비와 같은 전구 위젯으로 크리스마스 반짝임 세 안을 비교합니다.
class ChristmasLightsMotionPreview extends StatefulWidget {
  const ChristmasLightsMotionPreview({super.key});

  @override
  State<ChristmasLightsMotionPreview> createState() =>
      _ChristmasLightsMotionPreviewState();
}

class _ChristmasLightsMotionPreviewState
    extends State<ChristmasLightsMotionPreview> {
  bool _paused = false;

  @override
  Widget build(BuildContext context) {
    final season = SpecialDayThemeData.fromMap({
      'id': 'christmas',
      'enabled': true,
      'colors': SeasonalThemeSchedule.palette['christmas'],
    });
    return SpecialDayThemeScope(
      data: season,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: PlatformTheme.light(specialDayTheme: season),
        home: Builder(
          builder: (context) {
            final media = MediaQuery.of(context);
            return MediaQuery(
              data: media.copyWith(
                disableAnimations: media.disableAnimations || _paused,
              ),
              child: Scaffold(
                backgroundColor: SeasonalThemeArt.baseColors['christmas'],
                body: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _PreviewHeader(
                          paused: _paused,
                          onToggle: () => setState(() => _paused = !_paused),
                        ),
                        const SizedBox(height: 20),
                        const Expanded(
                          child: Column(
                            children: [
                              Expanded(
                                child: _MotionOption(
                                  option: '1안',
                                  title: '은은하게 숨쉬기',
                                  description: '전체 전구가 천천히 밝아졌다 어두워져요.',
                                  motion: SeasonalLightMotion.gentlePulse,
                                ),
                              ),
                              SizedBox(height: 14),
                              Expanded(
                                child: _MotionOption(
                                  option: '2안',
                                  title: '흐르는 웨이브',
                                  description: '밝은 빛이 왼쪽에서 오른쪽으로 흘러가요.',
                                  motion: SeasonalLightMotion.travelingWave,
                                ),
                              ),
                              SizedBox(height: 14),
                              Expanded(
                                child: _MotionOption(
                                  option: '3안',
                                  title: '축제 스파클',
                                  description: '전구마다 짧고 경쾌하게 반짝여요.',
                                  motion: SeasonalLightMotion.festiveSparkle,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _PreviewHeader extends StatelessWidget {
  const _PreviewHeader({required this.paused, required this.onToggle});

  final bool paused;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final typography = Theme.of(context).textTheme;
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '크리스마스 상단 전구 · 모션 3안',
                style: typography.headlineSmall?.copyWith(
                  color: SeasonalThemeArt.onDarkText,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '선택된 운영안은 3번 축제 스파클이며, 세 안을 계속 비교할 수 있어요.',
                style: typography.bodyMedium?.copyWith(
                  color: SeasonalThemeArt.onDarkMuted,
                ),
              ),
            ],
          ),
        ),
        IconButton.filledTonal(
          key: const ValueKey('lights-motion-toggle'),
          tooltip: paused ? '세 안 재생' : '세 안 일시 정지',
          onPressed: onToggle,
          icon: Icon(paused ? Icons.play_arrow_rounded : Icons.pause_rounded),
        ),
      ],
    );
  }
}

class _MotionOption extends StatelessWidget {
  const _MotionOption({
    required this.option,
    required this.title,
    required this.description,
    required this.motion,
  });

  final String option;
  final String title;
  final String description;
  final SeasonalLightMotion motion;

  @override
  Widget build(BuildContext context) {
    final typography = Theme.of(context).textTheme;
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            SeasonalThemeArt.asset('christmas', 'lobby')!,
            fit: BoxFit.cover,
            alignment: Alignment.topCenter,
          ),
          ColoredBox(
            color: SeasonalThemeArt.baseColors['christmas']!.withValues(
              alpha: .58,
            ),
          ),
          SeasonalStringLights(
            key: ValueKey('lights-motion-${motion.name}'),
            themeId: 'christmas',
            motion: motion,
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 42, 24, 18),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: context.platformColors.primary,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    option,
                    style: typography.labelLarge?.copyWith(
                      color: context.platformColors.onPrimary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: typography.titleLarge?.copyWith(
                          color: SeasonalThemeArt.onDarkText,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        description,
                        style: typography.bodyMedium?.copyWith(
                          color: SeasonalThemeArt.onDarkMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
