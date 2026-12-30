import 'package:project00/platform/theme/platform_input_style.dart';
import 'package:project00/platform/theme/platform_ui_effects.dart';
import 'package:project00/platform/theme/platform_ui_dimensions.dart';
import 'package:project00/platform/theme/platform_paints.dart';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:game_kit/localization/game_locale.dart';
import 'package:project00/platform/theme/special_day_theme_widgets.dart';

//=======================로그인·회원가입 시안 부품==============================
// 시안(로그인 · 회원가입): 태블릿은 왼쪽 보라 그림 + 오른쪽 흰 카드, 휴대폰은
// 보라 머리 + 아래 흰 시트입니다.

/// 화면 짧은 변이 600 이상이면 태블릿 배치를 씁니다.
bool isTabletLayout(BuildContext context) =>
    MediaQuery.sizeOf(context).shortestSide >= 600;

/// 인증 화면 바탕입니다. [child]는 흰 카드(태블릿)·흰 시트(휴대폰) 안에 들어갑니다.
class MosiAuthScaffold extends StatelessWidget {
  const MosiAuthScaffold({
    super.key,
    required this.child,
    this.showTagline = true,
    this.entrance = false,
  });

  final Widget child;

  /// '모이면 시작하는 게임' 문구를 보일지 정합니다(로그인·가입 완료에서만).
  final bool showTagline;

  /// 첫 실행 안내에서 넘어올 때 한 번 재생하는 등장 연출입니다.
  ///
  /// 태블릿은 왼쪽 그림이 왼쪽에서, 흰 카드가 오른쪽에서 들어옵니다. 휴대폰은
  /// 보라 머리가 위에서, 흰 시트가 아래에서 올라옵니다. 같은 화면 안에서는
  /// 다시 재생되지 않습니다.
  final bool entrance;

  @override
  Widget build(BuildContext context) {
    // AuthGate 아래에서는 같은 배경·로고·카드를 재사용합니다. 독립 진입점도
    // 동일한 화면을 그릴 수 있도록 바깥 shell이 없을 때만 생성합니다.
    if (context.dependOnInheritedWidgetOfExactType<_AuthShellScope>() != null) {
      return child;
    }
    final textColor = MosiColors.resolve(context, MosiColors.navy);
    final card = DefaultTextStyle(
      style: MosiFonts.sans(color: textColor),
      child: _AuthShellScope(child: child),
    );
    return AnnotatedRegion<SystemUiOverlayStyle>(
      // 보라 바탕 위라 상태바 글자를 흰색으로 둡니다.
      value: SystemUiOverlayStyle.light,
      child: _buildBody(context, card),
    );
  }

  Widget _buildBody(BuildContext context, Widget card) {
    final brand = MosiColors.resolve(context, MosiColors.violet);
    final seasonal = SpecialDayThemeScope.of(context).enabled;
    final surface = MosiColors.resolve(context, MosiColors.white);
    final border = MosiColors.resolve(context, MosiColors.ink);
    final onBrand = MosiColors.resolve(context, MosiColors.white);
    if (isTabletLayout(context)) {
      final keyboardInset = MediaQuery.viewInsetsOf(context).bottom;
      final safeBottom = MediaQuery.viewPaddingOf(context).bottom;
      return Scaffold(
        backgroundColor: seasonal ? Colors.transparent : brand,
        // Keep the hero and card anchored when iPad's input accessory appears.
        // Only the form's scroll viewport yields to an overlapping keyboard.
        resizeToAvoidBottomInset: false,
        body: SeasonalScene(
          scene: 'auth',
          child: SafeArea(
            maintainBottomViewPadding: true,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final showHero = constraints.maxWidth >= 900;
                return Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 64,
                    vertical: 32,
                  ),
                  child: Row(
                    children: [
                      if (showHero) ...[
                        Expanded(
                          child: _AuthEntrancePiece(
                            enabled: entrance,
                            start: 0,
                            end: 0.7,
                            offset: const Offset(-28, 0),
                            scaleFrom: 0.96,
                            child: const _TabletHero(),
                          ),
                        ),
                        const SizedBox(width: 56),
                      ] else
                        const Spacer(),
                      SizedBox(
                        width: 440,
                        child: _AuthEntrancePiece(
                          enabled: entrance,
                          start: 0.15,
                          end: 0.75,
                          offset: const Offset(70, 0),
                          child: LayoutBuilder(
                            builder: (context, formConstraints) {
                              final overlap = (keyboardInset - safeBottom - 32)
                                  .clamp(0.0, formConstraints.maxHeight);
                              return Padding(
                                padding: EdgeInsets.only(bottom: overlap),
                                child: SingleChildScrollView(
                                  padding: const EdgeInsets.only(
                                    right: 12,
                                    bottom: 12,
                                  ),
                                  child: ConstrainedBox(
                                    constraints: BoxConstraints(
                                      minHeight: math.max(
                                        0,
                                        formConstraints.maxHeight - 12,
                                      ),
                                    ),
                                    child: Center(
                                      child: MosiBox(
                                        padding: const EdgeInsets.all(32),
                                        radius: 12,
                                        shadowOffset: 12,
                                        child: card,
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                      if (!showHero) const Spacer(),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      );
    }
    return Scaffold(
      backgroundColor: seasonal ? Colors.transparent : brand,
      body: SeasonalScene(
        scene: 'auth',
        phone: true,
        child: Column(
          children: [
            _AuthEntrancePiece(
              enabled: entrance,
              start: 0,
              end: 0.45,
              offset: const Offset(0, -16),
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    24,
                    showTagline ? 30 : 20,
                    24,
                    24,
                  ),
                  child: Column(
                    children: [
                      const MosiLogo(markSize: 40),
                      if (showTagline) ...[
                        const SizedBox(height: 8),
                        Text(
                          GameLocale.select(
                            ko: '모이면 시작하는 게임',
                            en: 'Games begin when everyone gathers',
                            zhHans: '人齐即开玩的游戏',
                            zhHant: '人齊即開玩的遊戲',
                          ),
                          style: MosiFonts.sans(
                            size: PlatformUiDimensions.text14,
                            weight: FontWeight.w600,
                            color: onBrand,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            Expanded(
              child: _AuthEntrancePiece(
                enabled: entrance,
                start: 0.1,
                end: 0.7,
                offset: const Offset(0, 40),
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: surface,
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(26),
                    ),
                    border: Border(top: BorderSide(color: border, width: 3)),
                  ),
                  child: SafeArea(
                    top: false,
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(22, 34, 22, 28),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 420),
                          child: card,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// [MosiAuthScaffold.entrance]의 한 조각입니다. 한 번만 재생합니다.
///
/// [start]~[end]는 전체 1초 중 이 조각이 움직이는 구간입니다.
class _AuthEntrancePiece extends StatelessWidget {
  const _AuthEntrancePiece({
    required this.enabled,
    required this.start,
    required this.end,
    required this.offset,
    required this.child,
    this.scaleFrom = 1,
  });

  final bool enabled;
  final double start;
  final double end;
  final Offset offset;
  final double scaleFrom;
  final Widget child;

  static const _duration = Duration(milliseconds: 1000);

  @override
  Widget build(BuildContext context) {
    if (!enabled || MediaQuery.disableAnimationsOf(context)) return child;
    final curve = Interval(start, end, curve: const Cubic(0.2, 0.8, 0.2, 1));
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: _duration,
      child: child,
      builder: (context, t, child) {
        final p = curve.transform(t);
        return IgnorePointer(
          ignoring: t < 1,
          child: Opacity(
            opacity: p,
            child: Transform.translate(
              offset: offset * (1 - p),
              child: Transform.scale(
                scale: scaleFrom + (1 - scaleFrom) * p,
                child: child,
              ),
            ),
          ),
        );
      },
    );
  }
}

class _AuthShellScope extends InheritedWidget {
  const _AuthShellScope({required super.child});

  @override
  bool updateShouldNotify(_AuthShellScope oldWidget) => false;
}

/// route를 추가하지 않고 인증 카드 안의 요소만 짧게 퇴장·등장시킵니다.
class MosiAuthTransition extends StatelessWidget {
  const MosiAuthTransition({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    const duration = MosiMotion.fade;
    return AnimatedSize(
      duration: duration,
      alignment: Alignment.topCenter,
      curve: Curves.easeInOut,
      child: AnimatedSwitcher(
        duration: duration,
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        transitionBuilder: (child, animation) => FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.04),
              end: Offset.zero,
            ).animate(animation),
            child: child,
          ),
        ),
        layoutBuilder: (current, previous) => Stack(
          alignment: Alignment.topCenter,
          children: [
            // 진입/퇴장 모두 같은 key와 위젯 구조를 유지합니다. 퇴장할 때만
            // wrapper를 추가하면 RegisterScreen이 재생성되어 링크를 재사용합니다.
            for (final child in [...previous, ?current])
              ExcludeFocus(
                key: child.key,
                excluding: child != current,
                child: ExcludeSemantics(
                  excluding: child != current,
                  child: IgnorePointer(
                    ignoring: child != current,
                    child: child,
                  ),
                ),
              ),
          ],
        ),
        child: child,
      ),
    );
  }
}

/// 태블릿 왼쪽: 큰 로고 + 문구 + 테이블 그림(태블릿 한 대를 휴대폰이 둘러쌈).
class _TabletHero extends StatefulWidget {
  const _TabletHero();

  @override
  State<_TabletHero> createState() => _TabletHeroState();
}

class _TabletHeroState extends State<_TabletHero>
    with SingleTickerProviderStateMixin {
  late final AnimationController _bob = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3200),
  )..repeat();

  @override
  void dispose() {
    _bob.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const MosiLogo(markSize: 64),
        const SizedBox(height: 16),
        Text(
          GameLocale.select(
            ko: '모이면 시작하는 게임',
            en: 'Games begin when everyone gathers',
            zhHans: '人齐即开玩的游戏',
            zhHant: '人齊即開玩的遊戲',
          ),
          style: MosiFonts.sans(
            size: PlatformUiDimensions.text20,
            weight: FontWeight.w600,
            color: PlatformPaints.resolve(
              MosiColorTheme.of(context),
              MosiColors.white,
            ),
          ),
        ),
        const SizedBox(height: 18),
        Flexible(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 580,
              height: 500,
              child: AnimatedBuilder(
                animation: _bob,
                builder: (context, _) {
                  double bob(double offset) =>
                      -6 * math.sin((_bob.value + offset) * 2 * math.pi);
                  return Stack(
                    clipBehavior: Clip.none,
                    children: [
                      const Positioned(
                        left: 85,
                        top: 120,
                        child: _HeroTablet(),
                      ),
                      Positioned(
                        left: 0,
                        top: 160 + bob(0),
                        child: _HeroPhone(
                          rotate: -12,
                          color: PlatformPaints.resolve(
                            MosiColorTheme.of(context),
                            MosiColors.lime,
                          ),
                          child: _HeroCard(
                            label: 'A',
                            color: PlatformPaints.resolve(
                              MosiColorTheme.of(context),
                              MosiColors.red,
                            ),
                            rotate: -6,
                          ),
                        ),
                      ),
                      Positioned(
                        left: 236,
                        top: 6 + bob(0.25),
                        child: _HeroPhone(
                          rotate: 6,
                          color: PlatformPaints.resolve(
                            MosiColorTheme.of(context),
                            MosiColors.sky,
                          ),
                          child: _heroChip(
                            'CALL',
                            PlatformPaints.resolve(
                              MosiColorTheme.of(context),
                              MosiColors.sun,
                            ),
                            6,
                            mosiTheme: MosiColorTheme.of(context),
                          ),
                        ),
                      ),
                      Positioned(
                        left: 492,
                        top: 176 + bob(0.5),
                        child: _HeroPhone(
                          rotate: 10,
                          color: PlatformPaints.resolve(
                            MosiColorTheme.of(context),
                            MosiColors.sun,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _HeroCard(
                                label: 'Q',
                                color: PlatformPaints.resolve(
                                  MosiColorTheme.of(context),
                                  MosiColors.ink,
                                ),
                                rotate: -10,
                              ),
                              _HeroCard(
                                label: 'K',
                                color: PlatformPaints.resolve(
                                  MosiColorTheme.of(context),
                                  MosiColors.red,
                                ),
                                rotate: 8,
                              ),
                            ],
                          ),
                        ),
                      ),
                      Positioned(
                        left: 250,
                        top: 356 + bob(0.75),
                        child: _HeroPhone(
                          rotate: -5,
                          color: PlatformPaints.resolve(
                            MosiColorTheme.of(context),
                            MosiColors.coral,
                          ),
                          child: _heroChip(
                            'LIAR!',
                            PlatformPaints.resolve(
                              MosiColorTheme.of(context),
                              MosiColors.white,
                            ),
                            999,
                            mosiTheme: MosiColorTheme.of(context),
                          ),
                        ),
                      ),
                      Positioned(
                        left: 120,
                        top: 404,
                        child: Transform.rotate(
                          angle: -12 * math.pi / 180,
                          child: const _HeroDie(),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ],
    );
  }
}

Widget _heroChip(
  String label,
  Color color,
  double radius, {
  MosiColorTheme mosiTheme = MosiColorTheme.base,
}) => Container(
  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
  decoration: BoxDecoration(
    color: color,
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(
      color: PlatformPaints.resolve(mosiTheme, MosiColors.ink),
      width: 2,
    ),
  ),
  child: Text(
    label,
    style: MosiFonts.grotesk(
      size: PlatformUiDimensions.text12,
      color: PlatformPaints.resolve(mosiTheme, MosiColors.ink),
    ),
  ),
);

class _HeroTablet extends StatelessWidget {
  const _HeroTablet();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 400,
      height: 270,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: PlatformPaints.resolve(
          MosiColorTheme.of(context),
          MosiColors.ink,
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: PlatformPaints.resolve(
              MosiColorTheme.of(context),
              MosiColors.navy,
            ),
            offset: PlatformUiEffects.shadow10x10,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: ColoredBox(
          color: PlatformPaints.resolve(
            MosiColorTheme.of(context),
            MosiColors.green,
          ),
          child: Stack(
            children: [
              Center(
                child: MosiDashedBorder(
                  color: PlatformPaints.resolve(
                    MosiColorTheme.of(context),
                    PlatformPaints.whiteAlpha59,
                  ),
                  radius: 70,
                  strokeWidth: 3,
                  child: const SizedBox(width: 240, height: 140),
                ),
              ),
              Positioned(
                left: 118,
                top: 56,
                child: Transform.rotate(
                  angle: -10 * math.pi / 180,
                  child: Container(
                    width: 52,
                    height: 74,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: PlatformPaints.resolve(
                        MosiColorTheme.of(context),
                        MosiColors.white,
                      ),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: PlatformPaints.resolve(
                          MosiColorTheme.of(context),
                          MosiColors.ink,
                        ),
                        width: 3,
                      ),
                    ),
                    child: Text(
                      '7',
                      style: MosiFonts.grotesk(
                        size: PlatformUiDimensions.text24,
                        color: PlatformPaints.resolve(
                          MosiColorTheme.of(context),
                          MosiColors.red,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 164,
                top: 50,
                child: Transform.rotate(
                  angle: 5 * math.pi / 180,
                  child: Container(
                    width: 52,
                    height: 74,
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      color: PlatformPaints.resolve(
                        MosiColorTheme.of(context),
                        MosiColors.white,
                      ),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: PlatformPaints.resolve(
                          MosiColorTheme.of(context),
                          MosiColors.ink,
                        ),
                        width: 3,
                      ),
                    ),
                    child: Container(
                      color: PlatformPaints.resolve(
                        MosiColorTheme.of(context),
                        MosiColors.sky,
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 234,
                top: 96,
                child: Transform.rotate(
                  angle: 14 * math.pi / 180,
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: PlatformPaints.resolve(
                        MosiColorTheme.of(context),
                        MosiColors.sun,
                      ),
                      borderRadius: BorderRadius.circular(7),
                      border: Border.all(
                        color: PlatformPaints.resolve(
                          MosiColorTheme.of(context),
                          MosiColors.ink,
                        ),
                        width: 2.5,
                      ),
                    ),
                    child: _Pips(
                      color: PlatformPaints.resolve(
                        MosiColorTheme.of(context),
                        MosiColors.ink,
                      ),
                      diagonal: true,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HeroPhone extends StatelessWidget {
  const _HeroPhone({
    required this.rotate,
    required this.color,
    required this.child,
  });

  final double rotate;
  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: rotate * math.pi / 180,
      child: Container(
        width: 76,
        height: 136,
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 7),
        decoration: BoxDecoration(
          color: PlatformPaints.resolve(
            MosiColorTheme.of(context),
            MosiColors.ink,
          ),
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: PlatformPaints.resolve(
                MosiColorTheme.of(context),
                MosiColors.navy,
              ),
              offset: PlatformUiEffects.shadow5x5,
            ),
          ],
        ),
        child: Container(
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(8),
          ),
          child: child,
        ),
      ),
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({
    required this.label,
    required this.color,
    required this.rotate,
  });

  final String label;
  final Color color;
  final double rotate;

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: rotate * math.pi / 180,
      child: Container(
        width: 26,
        height: 36,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: PlatformPaints.resolve(
            MosiColorTheme.of(context),
            MosiColors.white,
          ),
          borderRadius: BorderRadius.circular(4),
          border: Border.all(
            color: PlatformPaints.resolve(
              MosiColorTheme.of(context),
              MosiColors.ink,
            ),
            width: 2,
          ),
        ),
        child: Text(
          label,
          style: MosiFonts.grotesk(
            size: PlatformUiDimensions.text15,
            color: color,
          ),
        ),
      ),
    );
  }
}

class _HeroDie extends StatelessWidget {
  const _HeroDie();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 48,
      height: 48,
      child: Stack(
        children: [
          Positioned(
            left: 7,
            top: 7,
            child: Container(
              width: 37,
              height: 37,
              decoration: BoxDecoration(
                color: PlatformPaints.resolve(
                  MosiColorTheme.of(context),
                  MosiColors.navy,
                ),
                borderRadius: BorderRadius.circular(7),
              ),
            ),
          ),
          Positioned(
            left: 3,
            top: 3,
            child: Container(
              width: 37,
              height: 37,
              decoration: BoxDecoration(
                color: PlatformPaints.resolve(
                  MosiColorTheme.of(context),
                  MosiColors.white,
                ),
                borderRadius: BorderRadius.circular(7),
                border: Border.all(
                  color: PlatformPaints.resolve(
                    MosiColorTheme.of(context),
                    MosiColors.ink,
                  ),
                  width: 2,
                ),
              ),
              child: _Pips(
                color: PlatformPaints.resolve(
                  MosiColorTheme.of(context),
                  MosiColors.red,
                ),
                diagonal: false,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Pips extends StatelessWidget {
  const _Pips({required this.color, required this.diagonal});

  final Color color;
  final bool diagonal;

  @override
  Widget build(BuildContext context) {
    final dots = diagonal
        ? const [
            Alignment(-0.55, -0.55),
            Alignment.center,
            Alignment(0.55, 0.55),
          ]
        : const [
            Alignment(-0.5, -0.5),
            Alignment(0.5, -0.5),
            Alignment(-0.5, 0.5),
            Alignment(0.5, 0.5),
          ];
    return Stack(
      children: [
        for (final alignment in dots)
          Align(
            alignment: alignment,
            child: Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
          ),
      ],
    );
  }
}

//=======================제목 + 단계==============================
/// 회원가입 진행 단계 이름입니다(약관 동의 → 이메일 인증 → 비밀번호 → 프로필).
const signupSteps = ['약관 동의', '이메일 인증', '비밀번호', '프로필'];
const passwordSignupSteps = ['약관 동의', '계정 만들기', '이메일 인증', '프로필'];

/// 회원가입 머리: 뒤로 버튼 + 제목 + 단계 진행 막대.
class MosiAuthHeader extends StatelessWidget {
  const MosiAuthHeader({
    super.key,
    required this.title,
    this.onBack,
    this.stepIndex,
    this.steps = const ['이메일 인증', '비밀번호', '프로필'],
  });

  final String title;
  final VoidCallback? onBack;

  /// 지금 단계(0부터). null이면 진행 막대를 그리지 않습니다.
  final int? stepIndex;
  final List<String> steps;

  @override
  Widget build(BuildContext context) {
    final titleSize = isTabletLayout(context) ? 30.0 : 26.0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            if (onBack != null) ...[
              Tooltip(
                message: '뒤로'.localized,
                child: Semantics(
                  button: true,
                  label: '뒤로'.localized,
                  excludeSemantics: true,
                  child: GestureDetector(
                    onTap: onBack,
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: PlatformPaints.resolve(
                          MosiColorTheme.of(context),
                          MosiColors.white,
                        ),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: PlatformPaints.resolve(
                            MosiColorTheme.of(context),
                            MosiColors.navy,
                          ),
                          width: 2,
                        ),
                      ),
                      child: Icon(
                        Icons.chevron_left_rounded,
                        color: PlatformPaints.resolve(
                          MosiColorTheme.of(context),
                          MosiColors.navy,
                        ),
                        size: 26,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
            ],
            Expanded(
              child: MosiBalancedText(
                title,
                maxLines: 2,
                style: MosiFonts.sans(
                  size: titleSize,
                  weight: FontWeight.w700,
                  color: PlatformPaints.resolve(
                    MosiColorTheme.of(context),
                    MosiColors.navy,
                  ),
                  letterSpacing: -1,
                ),
              ),
            ),
          ],
        ),
        if (stepIndex != null) ...[
          const SizedBox(height: 16),
          Row(
            children: [
              for (final (i, label) in steps.indexed) ...[
                if (i > 0) const SizedBox(width: 6),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AnimatedContainer(
                        duration: MosiMotion.state,
                        height: 8,
                        decoration: BoxDecoration(
                          color: i < stepIndex!
                              ? PlatformPaints.resolve(
                                  MosiColorTheme.of(context),
                                  MosiColors.navy,
                                )
                              : i == stepIndex
                              ? PlatformPaints.resolve(
                                  MosiColorTheme.of(context),
                                  MosiColors.lime,
                                )
                              : PlatformPaints.resolve(
                                  MosiColorTheme.of(context),
                                  MosiColors.white,
                                ),
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(
                            color: PlatformPaints.resolve(
                              MosiColorTheme.of(context),
                              MosiColors.navy,
                            ),
                            width: 2,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        label.localized,
                        style: MosiFonts.sans(
                          size: PlatformUiDimensions.text12,
                          weight: i == stepIndex
                              ? FontWeight.w700
                              : FontWeight.w400,
                          color: i <= stepIndex!
                              ? PlatformPaints.resolve(
                                  MosiColorTheme.of(context),
                                  MosiColors.navy,
                                )
                              : PlatformPaints.resolve(
                                  MosiColorTheme.of(context),
                                  PlatformPaints.muted,
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ],
      ],
    );
  }
}

//=======================입력칸==============================
/// 굵은 라벨 + 시안 입력칸.
class MosiLabeledField extends StatelessWidget {
  const MosiLabeledField({
    super.key,
    required this.label,
    required this.child,
    this.hint,
  });

  final String label;
  final String? hint;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text.rich(
          TextSpan(
            children: [
              TextSpan(text: label),
              if (hint != null)
                TextSpan(
                  text: ' · $hint',
                  style: TextStyle(
                    fontWeight: FontWeight.w400,
                    color: PlatformPaints.resolve(
                      MosiColorTheme.of(context),
                      PlatformPaints.muted,
                    ),
                  ),
                ),
            ],
          ),
          style: MosiFonts.sans(
            size: PlatformUiDimensions.text13,
            weight: FontWeight.w700,
            color: PlatformPaints.resolve(
              MosiColorTheme.of(context),
              MosiColors.navy,
            ),
          ),
        ),
        const SizedBox(height: 6),
        child,
      ],
    );
  }
}

TextStyle mosiFieldTextStyle({
  MosiColorTheme mosiTheme = MosiColorTheme.base,
}) => MosiFonts.sans(
  size: PlatformUiDimensions.text16,
  color: PlatformPaints.resolve(mosiTheme, MosiColors.navy),
);

/// 이메일 아이디 + '@도메인' 단추. 단추를 누르면 도메인을 고르거나 직접 입력합니다.
class MosiEmailField extends StatelessWidget {
  const MosiEmailField({
    super.key,
    required this.emailController,
    required this.customDomainController,
    required this.customDomainFocusNode,
    required this.emailDomain,
    required this.isCustomDomain,
    required this.onDomainChanged,
    this.enabled = true,
    this.showDomain = true,
    this.trailing,
  });

  final TextEditingController emailController;
  final TextEditingController customDomainController;
  final FocusNode customDomainFocusNode;
  final String emailDomain;
  final bool isCustomDomain;
  final ValueChanged<String?> onDomainChanged;
  final bool enabled;
  final bool showDomain;
  final Widget? trailing;

  static const _domains = ['gmail.com', 'naver.com', 'daum.net'];

  @override
  Widget build(
    BuildContext context,
  ) => ValueListenableBuilder<TextEditingValue>(
    valueListenable: emailController,
    builder: (context, value, _) => LayoutBuilder(
      builder: (context, constraints) {
        // 전체 주소를 붙여 넣었다면 실제로 쓰이지 않는 도메인 선택은 숨깁니다.
        final hasDomain = showDomain && !value.text.contains('@');
        final domainWidth = (constraints.maxWidth * .48).clamp(120.0, 180.0);
        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: TextField(
                  key: const Key('email-local-field'),
                  controller: emailController,
                  enabled: enabled,
                  keyboardType: TextInputType.emailAddress,
                  autocorrect: false,
                  textAlignVertical: TextAlignVertical.center,
                  style: mosiFieldTextStyle(
                    mosiTheme: MosiColorTheme.of(context),
                  ),
                  decoration: platformInputDecoration(
                    context,
                    hintText: '이메일'.localized,
                  ),
                ),
              ),
              if (hasDomain) ...[
                const SizedBox(width: 8),
                SizedBox(
                  key: const Key('email-domain-block'),
                  width: domainWidth,
                  child: PopupMenuButton<String>(
                    key: const Key('email-domain-menu'),
                    tooltip: '도메인 목록'.localized,
                    enabled: enabled,
                    position: PopupMenuPosition.under,
                    offset: const Offset(0, 6),
                    constraints: BoxConstraints.tightFor(width: domainWidth),
                    onSelected: onDomainChanged,
                    color: PlatformPaints.resolve(
                      MosiColorTheme.of(context),
                      MosiColors.cream,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                      side: BorderSide(
                        color: PlatformPaints.resolve(
                          MosiColorTheme.of(context),
                          MosiColors.navy,
                        ),
                        width: 2,
                      ),
                    ),
                    itemBuilder: (context) => [
                      for (final domain in [..._domains, 'custom'])
                        PopupMenuItem(
                          value: domain,
                          child: Text(
                            domain == 'custom' ? '직접 입력'.localized : '@$domain',
                            style: MosiFonts.sans(
                              size: PlatformUiDimensions.text14,
                              weight:
                                  (isCustomDomain
                                      ? domain == 'custom'
                                      : domain == emailDomain)
                                  ? FontWeight.w700
                                  : FontWeight.w400,
                              color: PlatformPaints.resolve(
                                MosiColorTheme.of(context),
                                MosiColors.navy,
                              ),
                            ),
                          ),
                        ),
                    ],
                    child: isCustomDomain
                        ? Builder(
                            builder: (buttonContext) => TextField(
                              key: const Key('email-custom-domain-field'),
                              controller: customDomainController,
                              focusNode: customDomainFocusNode,
                              enabled: enabled,
                              keyboardType: TextInputType.emailAddress,
                              autocorrect: false,
                              textAlignVertical: TextAlignVertical.center,
                              style: mosiFieldTextStyle(
                                mosiTheme: MosiColorTheme.of(context),
                              ),
                              decoration:
                                  platformInputDecoration(
                                    context,
                                    hintText: '직접 입력'.localized,
                                    suffix: MosiPressSink(
                                      child: IconButton(
                                        tooltip: '도메인 목록'.localized,
                                        onPressed: enabled
                                            ? () => buttonContext
                                                  .findAncestorStateOfType<
                                                    PopupMenuButtonState<String>
                                                  >()!
                                                  .showButtonMenu()
                                            : null,
                                        icon: const Icon(
                                          Icons.expand_more_rounded,
                                          size: 20,
                                        ),
                                      ),
                                    ),
                                  ).copyWith(
                                    prefixText: '@',
                                    suffixIconConstraints: const BoxConstraints(
                                      minWidth: 36,
                                      minHeight: 48,
                                    ),
                                  ),
                            ),
                          )
                        : Container(
                            alignment: Alignment.center,
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            decoration: BoxDecoration(
                              color: PlatformPaints.resolve(
                                MosiColorTheme.of(context),
                                MosiColors.cream,
                              ),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: enabled
                                    ? PlatformPaints.resolve(
                                        MosiColorTheme.of(context),
                                        MosiColors.navy,
                                      )
                                    : PlatformPaints.resolve(
                                        MosiColorTheme.of(context),
                                        MosiColors.navyFaint,
                                      ),
                                width: 2,
                              ),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    '@$emailDomain',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: MosiFonts.sans(
                                      size: PlatformUiDimensions.text14,
                                      weight: FontWeight.w700,
                                      color: enabled
                                          ? PlatformPaints.resolve(
                                              MosiColorTheme.of(context),
                                              MosiColors.navy,
                                            )
                                          : PlatformPaints.resolve(
                                              MosiColorTheme.of(context),
                                              MosiColors.navyDim,
                                            ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Icon(
                                  Icons.expand_more_rounded,
                                  size: 16,
                                  color: PlatformPaints.resolve(
                                    MosiColorTheme.of(context),
                                    MosiColors.navy,
                                  ),
                                ),
                              ],
                            ),
                          ),
                  ),
                ),
              ],
              if (trailing != null) ...[
                const SizedBox(width: 8),
                Center(child: trailing!),
              ],
            ],
          ),
        );
      },
    ),
  );
}

//=======================알림 띠==============================
enum MosiNoticeTone { error, success, info }

class MosiNotice extends StatelessWidget {
  const MosiNotice({
    super.key,
    required this.message,
    this.tone = MosiNoticeTone.error,
    this.leading,
  });

  final String message;
  final MosiNoticeTone tone;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final (bg, border, fg, icon) = switch (tone) {
      MosiNoticeTone.error => (
        PlatformPaints.resolve(
          MosiColorTheme.of(context),
          PlatformPaints.authDangerSoft,
        ),
        PlatformPaints.resolve(MosiColorTheme.of(context), MosiColors.red),
        PlatformPaints.resolve(
          MosiColorTheme.of(context),
          PlatformPaints.authDanger,
        ),
        Icons.error_outline_rounded,
      ),
      MosiNoticeTone.success => (
        PlatformPaints.resolve(
          MosiColorTheme.of(context),
          PlatformPaints.authSuccessSoft,
        ),
        PlatformPaints.resolve(
          MosiColorTheme.of(context),
          PlatformPaints.authSuccess,
        ),
        PlatformPaints.resolve(
          MosiColorTheme.of(context),
          PlatformPaints.authSuccessText,
        ),
        Icons.check_rounded,
      ),
      MosiNoticeTone.info => (
        PlatformPaints.resolve(MosiColorTheme.of(context), MosiColors.cream),
        PlatformPaints.resolve(MosiColorTheme.of(context), MosiColors.navy),
        PlatformPaints.resolve(MosiColorTheme.of(context), MosiColors.navy),
        Icons.info_outline_rounded,
      ),
    };
    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: border, width: 2),
        ),
        child: Row(
          children: [
            leading ?? Icon(icon, size: 18, color: fg),
            const SizedBox(width: 8),
            Expanded(
              child: MosiBalancedText(
                message,
                maxLines: 5,
                style: MosiFonts.sans(
                  size: PlatformUiDimensions.text13,
                  weight: FontWeight.w600,
                  color: fg,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// '또는' 구분선.
class MosiOrDivider extends StatelessWidget {
  const MosiOrDivider({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Divider(
            color: PlatformPaints.resolve(
              MosiColorTheme.of(context),
              PlatformPaints.divider,
            ),
            thickness: 2,
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text(
            '또는'.localized,
            style: MosiFonts.sans(
              size: PlatformUiDimensions.text13,
              color: PlatformPaints.resolve(
                MosiColorTheme.of(context),
                PlatformPaints.muted,
              ),
            ),
          ),
        ),
        Expanded(
          child: Divider(
            color: PlatformPaints.resolve(
              MosiColorTheme.of(context),
              PlatformPaints.divider,
            ),
            thickness: 2,
          ),
        ),
      ],
    );
  }
}

/// 회원가입·프로필 설정을 멈출지 묻습니다. 멈추면 true.
Future<bool?> showMosiLeaveDialog(
  BuildContext context, {
  required String title,
  required String message,
}) {
  return showMosiDialog<bool>(
    context: context,
    builder: (dialogContext) => MosiDialogFrame(
      width: 320,
      padding: const EdgeInsets.all(20),
      radius: 10,
      shadowOffset: 6,
      semanticLabel: title,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          MosiBalancedText(
            title,
            maxLines: 2,
            style: MosiFonts.sans(
              size: PlatformUiDimensions.text18,
              weight: FontWeight.w700,
              color: PlatformPaints.resolve(
                MosiColorTheme.of(context),
                MosiColors.navy,
              ),
            ),
          ),
          const SizedBox(height: 10),
          MosiBalancedText(
            message,
            maxLines: 5,
            style: MosiFonts.sans(
              size: PlatformUiDimensions.text13,
              color: PlatformPaints.resolve(
                MosiColorTheme.of(context),
                MosiColors.muted,
              ),
              height: 1.5,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: MosiButton(
                  label: '계속하기'.localized,
                  height: PlatformUiDimensions.buttonHeight46,
                  fontSize: PlatformUiDimensions.buttonFontSize14,
                  borderWidth: PlatformUiDimensions.buttonBorderWidth2,
                  expand: true,
                  onPressed: () => Navigator.of(dialogContext).pop(false),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: MosiButton(
                  label: '중단하기'.localized,
                  background: PlatformPaints.resolve(
                    MosiColorTheme.of(context),
                    MosiColors.white,
                  ),
                  foreground: PlatformPaints.resolve(
                    MosiColorTheme.of(context),
                    PlatformPaints.authDanger,
                  ),
                  height: PlatformUiDimensions.buttonHeight46,
                  fontSize: PlatformUiDimensions.buttonFontSize14,
                  borderWidth: PlatformUiDimensions.buttonBorderWidth2,
                  expand: true,
                  onPressed: () => Navigator.of(dialogContext).pop(true),
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}
