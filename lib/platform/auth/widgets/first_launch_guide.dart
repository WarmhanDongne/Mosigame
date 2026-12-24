import 'package:project00/platform/theme/platform_ui_effects.dart';
import 'package:project00/platform/theme/platform_ui_dimensions.dart';
import 'package:project00/platform/theme/platform_paints.dart';
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:game_kit/localization/game_locale.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:game_kit/mosi_ui/mosi_pressable.dart';
import 'package:project00/platform/update/app_update_gate.dart'
    show appUpdateAndroidStoreUrl, appUpdateIosStoreUrl;
import 'package:qr_flutter/qr_flutter.dart';
import 'package:project00/platform/theme/special_day_theme_widgets.dart';

//=======================첫 실행 안내==============================
// 시안(모시겜 태블릿 첫 실행 안내, 2026-11): 로그인 전에 한 번만 보여 주는
// 단계 안내입니다. 넘기기는 버튼(또는 옆으로 밀기)으로만 하고, 마지막 단계의
// '시작하기'를 누르면 화면이 위로 살짝 떠오르며 사라집니다.
//
// - 태블릿: 방 만들기 → 휴대폰에 설치 → 휴대폰으로 참가 → 둘러앉아 시작(4단계),
//   끝나면 로그인 없이 로비로 들어갑니다.
// - 휴대폰: 태블릿에서 방 열기 → QR 비춰 참가 → 둘러앉아 시작(3단계),
//   끝나면 게스트 자동 로그인으로 이어집니다.
//
// 그림은 실제 화면의 색·배치(보라 바탕, 방 코드 카드, 스캐너 네모)를 줄여
// 그린 것입니다. 시안 좌표를 그대로 쓰고 [FittedBox]로 화면에 맞춥니다.

/// 안내 그림에 쓰는 예시 방 코드입니다.
const _sampleRoomCode = 'QRTEQ';

/// 첫 실행 안내 그림의 태블릿 화면입니다. 휴대폰 화면의 키 컬러와
/// 분리해 특별일 테마에서도 태블릿은 검정으로 보이게 합니다.
const _roomScreen = PlatformPaints.guideTabletScreen;

/// 휴대폰 스캐너 네모 안쪽 색입니다.
const _finderInside = PlatformPaints.scannerInside;

/// 앱 설치·QR 참여 가이드의 휴대폰 화면은 앱 primary와 분리합니다.
///
/// 특별일 primary가 크리스마스 빨강으로 바뀌어도 휴대폰 목업 전체가
/// 빨갛게 칠해지지 않도록, 성공·어두운 표면·주의 색 역할만 사용합니다.
Color _guidePhoneColor(BuildContext context, Color role) =>
    PlatformPaints.resolve(MosiColorTheme.of(context), role);

Color _guidePhoneTextColor(BuildContext context, Color background) {
  final theme = MosiColorTheme.of(context);
  final preferred = PlatformPaints.resolve(theme, MosiColors.navy);
  if (theme.enabled) return theme.readableOn(background, preferred);
  return background.computeLuminance() > .45
      ? MosiColors.navy
      : MosiColors.white;
}

/// 첫 실행 안내 화면입니다. [onFinished]는 '시작하기'의 퇴장 연출이 끝난 뒤
/// 한 번 불립니다.
class FirstLaunchGuide extends StatefulWidget {
  const FirstLaunchGuide({
    super.key,
    required this.forTablet,
    required this.onFinished,
  });

  /// 태블릿 4단계 안내인지(아니면 휴대폰 3단계 안내)입니다.
  final bool forTablet;

  final VoidCallback onFinished;

  @override
  State<FirstLaunchGuide> createState() => _FirstLaunchGuideState();
}

class _FirstLaunchGuideState extends State<FirstLaunchGuide>
    with SingleTickerProviderStateMixin {
  int _index = 0;

  /// 앞으로 넘겼는지(그림이 오른쪽에서 들어올지)입니다.
  bool _forward = true;

  late final AnimationController _leave = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 460),
  );

  List<_GuideStep> get _steps =>
      widget.forTablet ? _tabletSteps() : _phoneSteps();

  bool get _leaving => _leave.isAnimating || _leave.isCompleted;

  @override
  void dispose() {
    _leave.dispose();
    super.dispose();
  }

  void _go(int delta) {
    if (_leaving) return;
    final next = _index + delta;
    if (next < 0) return;
    if (next >= _steps.length) {
      unawaited(_finish());
      return;
    }
    unawaited(HapticFeedback.selectionClick());
    setState(() {
      _forward = delta > 0;
      _index = next;
    });
  }

  Future<void> _finish() async {
    if (_leaving) return;
    unawaited(HapticFeedback.lightImpact());
    if (MediaQuery.disableAnimationsOf(context)) {
      _leave.value = 1;
    } else {
      await _leave.forward();
    }
    if (mounted) widget.onFinished();
  }

  @override
  Widget build(BuildContext context) {
    final steps = _steps;
    final step = steps[_index];
    final size = MediaQuery.sizeOf(context);
    final wide = size.width >= size.height && size.shortestSide >= 600;
    final page = wide
        ? _WideLayout(
            step: step,
            index: _index,
            count: steps.length,
            forward: _forward,
            onPrev: _index == 0 ? null : () => _go(-1),
            onNext: () => _go(1),
          )
        : _TallLayout(
            step: step,
            index: _index,
            count: steps.length,
            forward: _forward,
            textScale: size.shortestSide >= 600 ? 1.3 : 1.0,
            onPrev: _index == 0 ? null : () => _go(-1),
            onNext: () => _go(1),
          );
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: PopScope(
        canPop: _index == 0,
        onPopInvokedWithResult: (didPop, result) {
          if (!didPop) _go(-1);
        },
        child: Material(
          color: SpecialDayThemeScope.of(context).enabled
              ? Colors.transparent
              : PlatformPaints.resolve(
                  MosiColorTheme.of(context),
                  MosiColors.violet,
                ),
          child: SeasonalScene(
            scene: 'generic',
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onHorizontalDragEnd: (details) {
                final velocity = details.primaryVelocity ?? 0;
                if (velocity < -300 && _index < steps.length - 1) _go(1);
                if (velocity > 300) _go(-1);
              },
              child: AnimatedBuilder(
                animation: _leave,
                child: DefaultTextStyle(
                  style: MosiFonts.sans(
                    color: PlatformPaints.resolve(
                      MosiColorTheme.of(context),
                      MosiColors.white,
                    ),
                  ),
                  child: page,
                ),
                builder: (context, child) {
                  final t = Curves.easeInCubic.transform(_leave.value);
                  return IgnorePointer(
                    ignoring: _leaving,
                    child: Opacity(
                      opacity: 1 - t,
                      child: Transform.translate(
                        offset: Offset(0, -24 * t),
                        child: Transform.scale(
                          scale: 1 - 0.03 * t,
                          child: child,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

//=======================단계 내용==============================
class _GuideStep {
  const _GuideStep({
    required this.title,
    required this.body,
    required this.artSize,
    required this.art,
  });

  final String title;
  final String body;

  /// [art]를 그린 시안 크기입니다. 화면에 맞춰 줄이거나 늘립니다.
  final Size artSize;
  final Widget art;
}

String _t(String ko, String en, String zhHans, String zhHant) =>
    GameLocale.select(ko: ko, en: en, zhHans: zhHans, zhHant: zhHant);

const _wideArt = Size(620, 560);
const _phoneArt = Size(342, 372);

List<_GuideStep> _tabletSteps() => [
  _GuideStep(
    title: _t(
      '태블릿으로\n방 만들기',
      'Create a room\non the tablet',
      '用平板\n创建房间',
      '用平板\n建立房間',
    ),
    body: _t(
      '로그인 없이 태블릿에 바로 방이 생겨요.\n화면에 뜬 QR과 방 코드로 친구들이 들어옵니다.',
      'A room opens on the tablet, no sign-in needed.\nFriends join with the QR and room code on screen.',
      '无需登录，平板上会立刻创建房间。\n朋友们用屏幕上的二维码和房间码加入。',
      '無需登入，平板上會立刻建立房間。\n朋友們用畫面上的 QR 碼和房間碼加入。',
    ),
    artSize: _wideArt,
    art: const _TabletRoomArt(),
  ),
  _GuideStep(
    title: _t(
      '휴대폰에\n모시겜 설치',
      'Install Mosigame\non phones',
      '在手机上\n安装 Mosigame',
      '在手機上\n安裝 Mosigame',
    ),
    body: _t(
      '함께할 사람은 각자 휴대폰에\n모시겜 앱을 받아요.',
      'Everyone playing gets the\nMosigame app on their own phone.',
      '一起玩的人各自在手机上\n下载 Mosigame。',
      '一起玩的人各自在手機上\n下載 Mosigame。',
    ),
    artSize: _wideArt,
    art: const _InstallArt(),
  ),
  _GuideStep(
    title: _t(
      '휴대폰으로\n방 참가',
      'Join the room\nwith a phone',
      '用手机\n加入房间',
      '用手機\n加入房間',
    ),
    body: _t(
      "앱에서 '그룹 참여'를 누르고\n태블릿의 QR을 비추거나 방 코드 5자리를\n입력하면 같은 방에 들어와요.",
      "Tap 'Join group' in the app, then scan\nthe tablet's QR or enter the 5-letter\nroom code to join the same room.",
      '在应用中点「加入群组」，\n扫描平板上的二维码或输入 5 位房间码，\n就能进入同一个房间。',
      '在應用程式中點「加入群組」，\n掃描平板上的 QR 碼或輸入 5 位房間碼，\n就能進入同一個房間。',
    ),
    artSize: _wideArt,
    art: const _JoinArt(),
  ),
  _GuideStep(
    title: _t(
      '둘러앉아\n게임 시작!',
      'Gather around\nand play!',
      '围坐一起\n开始游戏！',
      '圍坐一起\n開始遊戲！',
    ),
    body: _t(
      '태블릿은 모두가 함께 보는 게임판,\n휴대폰은 나만 보는 카드예요.\n게임을 고르고 함께 즐겨요.',
      'The tablet is the board everyone shares,\nyour phone is the hand only you see.\nPick a game and play together.',
      '平板是大家一起看的游戏桌，\n手机是只有自己能看的手牌。\n选个游戏一起玩吧。',
      '平板是大家一起看的遊戲桌，\n手機是只有自己能看的手牌。\n選個遊戲一起玩吧。',
    ),
    artSize: _wideArt,
    art: const _TableArt(),
  ),
];

List<_GuideStep> _phoneSteps() => [
  _GuideStep(
    title: _t(
      '태블릿에서\n방을 열어요',
      'Open a room\non the tablet',
      '在平板上\n打开房间',
      '在平板上\n打開房間',
    ),
    body: _t(
      '태블릿에 모시겜을 켜면 방이 생기고\nQR과 방 코드가 떠요.',
      'Start Mosigame on the tablet and a room\nopens with a QR and room code.',
      '在平板上打开 Mosigame 就会创建房间，\n并显示二维码和房间码。',
      '在平板上打開 Mosigame 就會建立房間，\n並顯示 QR 碼和房間碼。',
    ),
    artSize: _phoneArt,
    art: const _PhoneRoomArt(),
  ),
  _GuideStep(
    title: _t(
      'QR을 비춰\n방에 참가',
      'Scan the QR\nto join',
      '扫描二维码\n加入房间',
      '掃描 QR 碼\n加入房間',
    ),
    body: _t(
      '휴대폰으로 태블릿의 QR을 비추면\n바로 같은 방에 들어가요.',
      "Point your phone at the tablet's QR\nand you're in the same room.",
      '用手机对准平板上的二维码，\n马上进入同一个房间。',
      '用手機對準平板上的 QR 碼，\n馬上進入同一個房間。',
    ),
    artSize: _phoneArt,
    art: const _PhoneScanArt(),
  ),
  _GuideStep(
    title: _t(
      '둘러앉아\n게임 시작!',
      'Gather around\nand play!',
      '围坐一起\n开始游戏！',
      '圍坐一起\n開始遊戲！',
    ),
    body: _t(
      '태블릿은 모두가 함께 보는 게임판,\n휴대폰은 나만 보는 카드예요.',
      'The tablet is the board everyone shares,\nyour phone is the hand only you see.',
      '平板是大家一起看的游戏桌，\n手机是只有自己能看的手牌。',
      '平板是大家一起看的遊戲桌，\n手機是只有自己能看的手牌。',
    ),
    artSize: _phoneArt,
    art: const _PhoneTableArt(),
  ),
];

//=======================배치==============================
/// 가로 태블릿: 왼쪽 그림 + 오른쪽 글, 아래 진행 막대와 버튼입니다.
class _WideLayout extends StatelessWidget {
  const _WideLayout({
    required this.step,
    required this.index,
    required this.count,
    required this.forward,
    required this.onPrev,
    required this.onNext,
  });

  final _GuideStep step;
  final int index;
  final int count;
  final bool forward;
  final VoidCallback? onPrev;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final last = index == count - 1;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(64, 36, 64, 44),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(
              height: 44,
              child: Align(
                alignment: Alignment.centerLeft,
                child: MosiLogo(markSize: 34),
              ),
            ),
            Expanded(
              child: Row(
                children: [
                  Expanded(
                    flex: 620,
                    child: _StepSwitcher(
                      index: index,
                      forward: forward,
                      child: _ArtBox(step: step),
                    ),
                  ),
                  const SizedBox(width: 56),
                  Expanded(
                    flex: 410,
                    child: _StepSwitcher(
                      index: index,
                      forward: forward,
                      delayed: true,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: _StepText(
                          step: step,
                          index: index,
                          badgeSize: 14,
                          titleSize: 46,
                          bodySize: 19,
                          gap: 18,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Row(
              children: [
                _ProgressBars(index: index, count: count, activeWidth: 40),
                const SizedBox(width: 24),
                Text(
                  '${index + 1} / $count',
                  style: MosiFonts.grotesk(
                    size: PlatformUiDimensions.text15,
                    color: PlatformPaints.resolve(
                      MosiColorTheme.of(context),
                      MosiColors.white,
                    ).withValues(alpha: 0.7),
                  ),
                ),
                const Spacer(),
                if (index == 0)
                  const SizedBox(width: 128)
                else
                  _GuideButton(
                    key: const ValueKey('first-launch-guide-prev'),
                    label: _prevLabel(),
                    onPressed: onPrev,
                    minWidth: 128,
                    height: 60,
                    radius: 12,
                    fontSize: PlatformUiDimensions.text18,
                  ),
                const SizedBox(width: 14),
                _GuideButton(
                  key: const ValueKey('first-launch-guide-next'),
                  label: last ? _startLabel() : _nextLabel(),
                  onPressed: onNext,
                  primary: true,
                  minWidth: 200,
                  height: 60,
                  radius: 12,
                  fontSize: PlatformUiDimensions.text18,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// 휴대폰(그리고 세로 태블릿): 위 그림, 아래 글, 맨 아래 버튼입니다.
class _TallLayout extends StatelessWidget {
  const _TallLayout({
    required this.step,
    required this.index,
    required this.count,
    required this.forward,
    required this.textScale,
    required this.onPrev,
    required this.onNext,
  });

  final _GuideStep step;
  final int index;
  final int count;
  final bool forward;
  final double textScale;
  final VoidCallback? onPrev;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final last = index == count - 1;
    final k = textScale;
    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: 520 * k),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 10, 24, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: 32 * k,
                  child: Row(
                    children: [
                      MosiLogo(markSize: 26 * k),
                      const Spacer(),
                      Text(
                        '${index + 1} / $count',
                        style: MosiFonts.grotesk(
                          size: 14 * k,
                          color: PlatformPaints.resolve(
                            MosiColorTheme.of(context),
                            MosiColors.white,
                          ).withValues(alpha: 0.7),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Expanded(
                  child: _StepSwitcher(
                    index: index,
                    forward: forward,
                    child: _ArtBox(step: step),
                  ),
                ),
                const SizedBox(height: 18),
                _StepSwitcher(
                  index: index,
                  forward: forward,
                  delayed: true,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: _StepText(
                      step: step,
                      index: index,
                      badgeSize: 13 * k,
                      titleSize: 32 * k,
                      bodySize: 16 * k,
                      gap: 12,
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Center(
                  child: _ProgressBars(
                    index: index,
                    count: count,
                    activeWidth: 32,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    if (index == 0)
                      SizedBox(width: 96 * k)
                    else
                      _GuideButton(
                        key: const ValueKey('first-launch-guide-prev'),
                        label: _prevLabel(),
                        onPressed: onPrev,
                        minWidth: 96 * k,
                        height: 56,
                        radius: 16,
                        fontSize: PlatformUiDimensions.text17,
                      ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _GuideButton(
                        key: const ValueKey('first-launch-guide-next'),
                        label: last ? _startLabel() : _nextLabel(),
                        onPressed: onNext,
                        primary: true,
                        minWidth: 0,
                        height: 56,
                        radius: 16,
                        fontSize: PlatformUiDimensions.text17,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

String _prevLabel() => _t('‹ 이전', '‹ Back', '‹ 上一步', '‹ 上一步');
String _nextLabel() => _t('다음 ›', 'Next ›', '下一步 ›', '下一步 ›');
String _startLabel() => _t('시작하기', 'Get started', '开始', '開始');

/// 단계가 바뀔 때 내용을 옆으로 밀며 바꿉니다. [delayed]면 조금 늦게 들어옵니다.
class _StepSwitcher extends StatelessWidget {
  const _StepSwitcher({
    required this.index,
    required this.forward,
    required this.child,
    this.delayed = false,
  });

  final int index;
  final bool forward;
  final bool delayed;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.disableAnimationsOf(context);
    final dx = forward ? 32.0 : -32.0;
    return AnimatedSwitcher(
      duration: reduced ? Duration.zero : MosiMotion.fade,
      reverseDuration: reduced
          ? Duration.zero
          : const Duration(milliseconds: 160),
      layoutBuilder: (current, previous) => Stack(
        alignment: Alignment.centerLeft,
        children: [...previous, ?current],
      ),
      transitionBuilder: (child, animation) => AnimatedBuilder(
        animation: animation,
        child: child,
        builder: (context, child) {
          final exiting = animation.status == AnimationStatus.reverse;
          final p = exiting
              ? animation.value
              : Interval(
                  delayed ? 0.18 : 0,
                  1,
                  curve: const Cubic(0.2, 0.8, 0.2, 1),
                ).transform(animation.value);
          return Opacity(
            opacity: p,
            child: Transform.translate(
              offset: Offset((exiting ? -dx : dx) * (1 - p), 0),
              child: child,
            ),
          );
        },
      ),
      child: KeyedSubtree(key: ValueKey(index), child: child),
    );
  }
}

class _ArtBox extends StatelessWidget {
  const _ArtBox({required this.step});

  final _GuideStep step;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Center(
      child: FittedBox(
        child: SizedBox.fromSize(size: step.artSize, child: step.art),
      ),
    ),
  );
}

class _StepText extends StatelessWidget {
  const _StepText({
    required this.step,
    required this.index,
    required this.badgeSize,
    required this.titleSize,
    required this.bodySize,
    required this.gap,
  });

  final _GuideStep step;
  final int index;
  final double badgeSize;
  final double titleSize;
  final double bodySize;
  final double gap;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.maybeLocaleOf(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: EdgeInsets.symmetric(
            horizontal: badgeSize,
            vertical: badgeSize * 0.32,
          ),
          decoration: BoxDecoration(
            color: PlatformPaints.resolve(
              MosiColorTheme.of(context),
              MosiColors.lime,
            ),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: PlatformPaints.resolve(
                MosiColorTheme.of(context),
                MosiColors.ink,
              ),
              width: 2,
            ),
          ),
          child: Text(
            'STEP ${index + 1}',
            style: MosiFonts.grotesk(
              size: badgeSize,
              color: PlatformPaints.resolve(
                MosiColorTheme.of(context),
                MosiColors.navy,
              ),
              letterSpacing: 2,
            ),
          ),
        ),
        SizedBox(height: gap),
        Semantics(
          header: true,
          child: Text(
            step.title,
            style: MosiFonts.sans(
              locale: locale,
              size: titleSize,
              weight: FontWeight.w700,
              color: PlatformPaints.resolve(
                MosiColorTheme.of(context),
                MosiColors.white,
              ),
              height: 1.18,
              letterSpacing: -titleSize * 0.03,
            ),
          ),
        ),
        SizedBox(height: gap * 0.85),
        Text(
          step.body,
          style: MosiFonts.sans(
            locale: locale,
            size: bodySize,
            color: PlatformPaints.resolve(
              MosiColorTheme.of(context),
              MosiColors.white,
            ).withValues(alpha: 0.88),
            height: 1.6,
          ),
        ),
      ],
    );
  }
}

class _ProgressBars extends StatelessWidget {
  const _ProgressBars({
    required this.index,
    required this.count,
    required this.activeWidth,
  });

  final int index;
  final int count;
  final double activeWidth;

  @override
  Widget build(BuildContext context) => Semantics(
    label: '${index + 1} / $count',
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var k = 0; k < count; k++) ...[
          if (k > 0) const SizedBox(width: 6),
          AnimatedContainer(
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : MosiMotion.state,
            curve: MosiMotion.curve,
            width: k == index ? activeWidth : 8,
            height: 8,
            decoration: BoxDecoration(
              color: k == index
                  ? PlatformPaints.resolve(
                      MosiColorTheme.of(context),
                      MosiColors.lime,
                    )
                  : PlatformPaints.resolve(
                      MosiColorTheme.of(context),
                      MosiColors.white,
                    ).withValues(alpha: 0.35),
              borderRadius: BorderRadius.circular(4),
            ),
          ),
        ],
      ],
    ),
  );
}

/// 이전(흰색)·다음(라임) 버튼입니다. 누르면 그림자만큼 내려앉습니다.
class _GuideButton extends StatefulWidget {
  const _GuideButton({
    super.key,
    required this.label,
    required this.onPressed,
    required this.minWidth,
    required this.height,
    required this.radius,
    required this.fontSize,
    this.primary = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final double minWidth;
  final double height;
  final double radius;
  final double fontSize;
  final bool primary;

  @override
  State<_GuideButton> createState() => _GuideButtonState();
}

class _GuideButtonState extends State<_GuideButton> {
  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    final theme = MosiColorTheme.of(context);
    // 누르는 버튼 규칙: 앞·뒤 버튼 모두 오른쪽 아래 먹색 그림자 5.
    final shadow = enabled ? 5.0 : 0.0;
    return MosiPressable(
      onPressed: widget.onPressed,
      semanticLabel: widget.label,
      builder: (context, pressedState) {
        final pressed = pressedState ? shadow : 0.0;
        return Opacity(
          opacity: enabled ? 1 : 0.35,
          child: Padding(
            padding: const EdgeInsets.only(right: 5, bottom: 5),
            child: AnimatedContainer(
              duration: MosiMotion.press,
              transform: Matrix4.translationValues(pressed, pressed, 0),
              constraints: BoxConstraints(
                minWidth: widget.minWidth,
                minHeight: widget.height,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 26),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: widget.primary
                    ? PlatformPaints.role(
                        theme,
                        PlatformPaintRole.primary,
                        fallback: MosiColors.lime,
                      )
                    : PlatformPaints.role(
                        theme,
                        PlatformPaintRole.surface,
                        fallback: MosiColors.white,
                      ),
                borderRadius: BorderRadius.circular(widget.radius),
                border: Border.all(
                  color: PlatformPaints.role(
                    theme,
                    PlatformPaintRole.border,
                    fallback: MosiColors.ink,
                  ),
                  width: 3,
                ),
                boxShadow: shadow == 0
                    ? null
                    : [
                        BoxShadow(
                          color: PlatformPaints.role(
                            theme,
                            PlatformPaintRole.border,
                            fallback: MosiColors.ink,
                          ),
                          offset: Offset(shadow - pressed, shadow - pressed),
                        ),
                      ],
              ),
              child: Text(
                widget.label,
                maxLines: 1,
                style: MosiFonts.sans(
                  locale: Localizations.maybeLocaleOf(context),
                  size: widget.fontSize,
                  weight: FontWeight.w700,
                  color: widget.primary
                      ? PlatformPaints.role(
                          theme,
                          PlatformPaintRole.border,
                          fallback: MosiColors.ink,
                        )
                      : PlatformPaints.role(
                          theme,
                          PlatformPaintRole.text,
                          fallback: MosiColors.navy,
                        ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

//=======================그림 조각==============================
/// 시안 좌표([left], [top])에 놓습니다.
Widget _at(double left, double top, Widget child) =>
    Positioned(left: left, top: top, child: child);

/// 검은 테두리의 태블릿입니다.
class _Tablet extends StatelessWidget {
  const _Tablet({
    required this.width,
    required this.height,
    required this.screen,
  });

  final double width;
  final double height;
  final Widget screen;

  @override
  Widget build(BuildContext context) => Container(
    width: width,
    height: height,
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: PlatformPaints.resolve(MosiColorTheme.of(context), MosiColors.ink),
      borderRadius: BorderRadius.circular(28),
      boxShadow: [
        BoxShadow(
          color: PlatformPaints.resolve(
            MosiColorTheme.of(context),
            MosiColors.navy,
          ),
          offset: PlatformUiEffects.shadow12x12,
        ),
      ],
    ),
    child: ClipRRect(borderRadius: BorderRadius.circular(16), child: screen),
  );
}

/// 검은 테두리의 휴대폰입니다. [degrees]는 도 단위 기울기입니다.
class _Phone extends StatelessWidget {
  const _Phone({
    required this.width,
    required this.height,
    required this.screen,
    this.degrees = 0,
  });

  final double width;
  final double height;
  final Widget screen;
  final double degrees;

  @override
  Widget build(BuildContext context) => Transform.rotate(
    angle: degrees * math.pi / 180,
    child: Container(
      width: width,
      height: height,
      padding: const EdgeInsets.all(8),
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
            offset: PlatformUiEffects.shadow6x6,
          ),
        ],
      ),
      child: ClipRRect(borderRadius: BorderRadius.circular(15), child: screen),
    ),
  );
}

/// 흰 테두리 상자(카드·스티커)의 공통 모양입니다.
BoxDecoration _whiteCard(
  double radius,
  double shadow, {
  MosiColorTheme mosiTheme = MosiColorTheme.base,
}) => BoxDecoration(
  color: PlatformPaints.resolve(mosiTheme, MosiColors.white),
  borderRadius: BorderRadius.circular(radius),
  border: Border.all(
    color: PlatformPaints.resolve(mosiTheme, MosiColors.ink),
    width: 3,
  ),
  boxShadow: [
    BoxShadow(
      color: PlatformPaints.resolve(mosiTheme, MosiColors.navy),
      offset: Offset(shadow, shadow),
    ),
  ],
);

/// 방 코드 QR입니다(실제 방 패널과 같이 가운데 모시겜 표시).
class _RoomQr extends StatelessWidget {
  const _RoomQr({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    padding: EdgeInsets.all(size * 0.07),
    decoration: BoxDecoration(
      color: PlatformPaints.resolve(
        MosiColorTheme.of(context),
        MosiColors.white,
      ),
      borderRadius: BorderRadius.circular(8),
      border: Border.all(
        color: PlatformPaints.resolve(
          MosiColorTheme.of(context),
          MosiColors.ink,
        ),
        width: 3,
      ),
    ),
    child: Stack(
      alignment: Alignment.center,
      children: [
        QrImageView(
          data: _sampleRoomCode,
          padding: EdgeInsets.zero,
          errorCorrectionLevel: QrErrorCorrectLevel.H,
          eyeStyle: QrEyeStyle(
            eyeShape: QrEyeShape.square,
            color: PlatformPaints.resolve(
              MosiColorTheme.of(context),
              MosiColors.navy,
            ),
          ),
          dataModuleStyle: QrDataModuleStyle(
            dataModuleShape: QrDataModuleShape.square,
            color: PlatformPaints.resolve(
              MosiColorTheme.of(context),
              MosiColors.navy,
            ),
          ),
        ),
        Container(
          width: size * 0.26,
          height: size * 0.26,
          color: PlatformPaints.resolve(
            MosiColorTheme.of(context),
            MosiColors.white,
          ),
          alignment: Alignment.center,
          child: SvgPicture.asset(
            'assets/images/logo/mosigame_symbol.svg',
            width: size * 0.16,
            height: size * 0.16,
          ),
        ),
      ],
    ),
  );
}

/// 스토어 주소 QR입니다. 실제로 찍으면 스토어가 열립니다.
class _StoreQr extends StatelessWidget {
  const _StoreQr({required this.url, required this.size});

  final String url;
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: QrImageView(
      data: url,
      padding: EdgeInsets.zero,
      eyeStyle: QrEyeStyle(
        eyeShape: QrEyeShape.square,
        color: PlatformPaints.resolve(
          MosiColorTheme.of(context),
          MosiColors.navy,
        ),
      ),
      dataModuleStyle: QrDataModuleStyle(
        dataModuleShape: QrDataModuleShape.square,
        color: PlatformPaints.resolve(
          MosiColorTheme.of(context),
          MosiColors.navy,
        ),
      ),
    ),
  );
}

/// 둥근 스티커 문구입니다.
class _Chip extends StatelessWidget {
  const _Chip({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(999),
      border: Border.all(
        color: PlatformPaints.resolve(
          MosiColorTheme.of(context),
          MosiColors.ink,
        ),
        width: 2.5,
      ),
      boxShadow: [
        BoxShadow(
          color: PlatformPaints.resolve(
            MosiColorTheme.of(context),
            MosiColors.ink,
          ),
          offset: PlatformUiEffects.shadow3x3,
        ),
      ],
    ),
    child: Text(
      label,
      maxLines: 1,
      style: MosiFonts.sans(
        locale: Localizations.maybeLocaleOf(context),
        size: PlatformUiDimensions.text15,
        weight: FontWeight.w700,
        color: PlatformPaints.resolve(
          MosiColorTheme.of(context),
          MosiColors.navy,
        ),
      ),
    ),
  );
}

/// 방 코드 카드(QR + 큰 코드)입니다. [compact]는 작은 태블릿 그림용입니다.
class _RoomCodeCard extends StatelessWidget {
  const _RoomCodeCard({required this.compact});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.maybeLocaleOf(context);
    return Container(
      padding: compact
          ? const EdgeInsets.symmetric(horizontal: 14, vertical: 12)
          : const EdgeInsets.symmetric(horizontal: 26, vertical: 22),
      decoration: _whiteCard(
        compact ? 10 : 12,
        compact ? 4 : 6,
        mosiTheme: MosiColorTheme.of(context),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _RoomQr(size: compact ? 90 : 150),
          SizedBox(width: compact ? 14 : 26),
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _t('방 코드', 'Room code', '房间码', '房間碼'),
                style: MosiFonts.sans(
                  locale: locale,
                  size: compact ? 11 : 14,
                  weight: FontWeight.w600,
                  color: PlatformPaints.resolve(
                    MosiColorTheme.of(context),
                    MosiColors.navy,
                  ),
                ),
              ),
              Text(
                _sampleRoomCode,
                style: MosiFonts.grotesk(
                  size: compact ? 28 : 52,
                  color: PlatformPaints.resolve(
                    MosiColorTheme.of(context),
                    MosiColors.navy,
                  ),
                  letterSpacing: compact ? 3 : 5,
                  height: 1.1,
                ),
              ),
              if (!compact) ...[
                const SizedBox(height: 6),
                Text(
                  _t(
                    'QR을 스캔하거나\n방 코드를 눌러 복사하세요.',
                    'Scan the QR or\ntap the code to copy it.',
                    '扫描二维码，\n或点房间码复制。',
                    '掃描 QR 碼，\n或點房間碼複製。',
                  ),
                  style: MosiFonts.sans(
                    locale: locale,
                    size: PlatformUiDimensions.text12,
                    color: PlatformPaints.resolve(
                      MosiColorTheme.of(context),
                      MosiColors.muted,
                    ),
                    height: 1.45,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

/// 작은 태블릿 화면: 방 바탕 + 방 코드 카드입니다.
class _MiniRoomScreen extends StatelessWidget {
  const _MiniRoomScreen();

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: _roomScreen,
    child: Center(child: _RoomCodeCard(compact: true)),
  );
}

/// 스캐너 네모의 라임색 모서리입니다.
class _FinderCorners extends StatelessWidget {
  const _FinderCorners({
    required this.inset,
    required this.length,
    required this.stroke,
    this.color = MosiColors.lime,
  });

  final double inset;
  final double length;
  final double stroke;
  final Color color;

  @override
  Widget build(BuildContext context) => Positioned.fill(
    child: Padding(
      padding: EdgeInsets.all(inset),
      child: CustomPaint(
        painter: _CornerPainter(
          length: length,
          stroke: stroke,
          color: color,
          mosiTheme: MosiColorTheme.of(context),
        ),
      ),
    ),
  );
}

class _CornerPainter extends CustomPainter {
  final MosiColorTheme mosiTheme;

  const _CornerPainter({
    required this.length,
    required this.stroke,
    required this.color,
    this.mosiTheme = MosiColorTheme.base,
  });

  final double length;
  final double stroke;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = PlatformPaints.resolve(mosiTheme, color)
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final h = stroke / 2;
    final l = length - h;
    final w = size.width - h;
    final b = size.height - h;
    final r = stroke;
    void corner(Offset a, Offset c, Offset z) {
      // a → (모서리 c를 둥글게) → z
      final toC = c - a;
      final fromC = z - c;
      final p1 = c - toC / toC.distance * r;
      final p2 = c + fromC / fromC.distance * r;
      canvas.drawPath(
        Path()
          ..moveTo(a.dx, a.dy)
          ..lineTo(p1.dx, p1.dy)
          ..quadraticBezierTo(c.dx, c.dy, p2.dx, p2.dy)
          ..lineTo(z.dx, z.dy),
        paint,
      );
    }

    corner(Offset(h, l), Offset(h, h), Offset(l, h));
    corner(Offset(w - l + h, h), Offset(w, h), Offset(w, l));
    corner(Offset(h, b - l + h), Offset(h, b), Offset(l, b));
    corner(Offset(w - l + h, b), Offset(w, b), Offset(w, b - l + h));
  }

  @override
  bool shouldRepaint(covariant _CornerPainter oldDelegate) =>
      oldDelegate.mosiTheme != mosiTheme ||
      (oldDelegate.length != length ||
          oldDelegate.stroke != stroke ||
          oldDelegate.color != color);
}

/// 태블릿에서 휴대폰으로 가는 라임색 점선 화살표입니다.
///
/// [curve]는 시안의 3차 곡선(시작·조절점 둘·끝), [head]는 화살촉 세 점입니다.
class _ArrowPainter extends CustomPainter {
  final MosiColorTheme mosiTheme;

  const _ArrowPainter({
    required this.curve,
    required this.head,
    required this.dash,
    required this.gap,
    this.mosiTheme = MosiColorTheme.base,
  });

  final List<Offset> curve;
  final List<Offset> head;
  final double dash;
  final double gap;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = PlatformPaints.resolve(mosiTheme, MosiColors.lime)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final path = Path()
      ..moveTo(curve[0].dx, curve[0].dy)
      ..cubicTo(
        curve[1].dx,
        curve[1].dy,
        curve[2].dx,
        curve[2].dy,
        curve[3].dx,
        curve[3].dy,
      );
    for (final metric in path.computeMetrics()) {
      var d = 0.0;
      while (d < metric.length) {
        canvas.drawPath(
          metric.extractPath(d, math.min(d + dash, metric.length)),
          paint,
        );
        d += dash + gap;
      }
    }
    canvas.drawPath(
      Path()
        ..moveTo(head[0].dx, head[0].dy)
        ..lineTo(head[1].dx, head[1].dy)
        ..lineTo(head[2].dx, head[2].dy),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _ArrowPainter oldDelegate) =>
      oldDelegate.mosiTheme != mosiTheme || (false);
}

/// 흰 카드 위의 글자(트럼프 카드 모양)입니다.
class _Card extends StatelessWidget {
  const _Card({
    required this.label,
    required this.color,
    this.small = false,
    this.degrees = 0,
  });

  final String label;
  final Color color;
  final bool small;
  final double degrees;

  @override
  Widget build(BuildContext context) => Transform.rotate(
    angle: degrees * math.pi / 180,
    child: Container(
      width: small ? 22 : 44,
      height: small ? 31 : 62,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: PlatformPaints.resolve(
          MosiColorTheme.of(context),
          MosiColors.white,
        ),
        borderRadius: BorderRadius.circular(small ? 4 : 7),
        border: Border.all(
          color: PlatformPaints.resolve(
            MosiColorTheme.of(context),
            MosiColors.ink,
          ),
          width: small ? 2 : 3,
        ),
      ),
      child: Text(
        label,
        style: MosiFonts.grotesk(
          size: small ? 12 : 22,
          color: color,
          height: 1,
        ),
      ),
    ),
  );
}

//=======================태블릿 1: 방 만들기==============================
class _TabletRoomArt extends StatelessWidget {
  const _TabletRoomArt();

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      _at(
        10,
        70,
        _Tablet(
          width: 590,
          height: 410,
          screen: ColoredBox(
            color: _roomScreen,
            child: Stack(
              children: [
                Positioned(
                  left: 22,
                  top: 18,
                  child: _bar(120, mosiTheme: MosiColorTheme.of(context)),
                ),
                Positioned(
                  right: 22,
                  top: 18,
                  child: _bar(60, mosiTheme: MosiColorTheme.of(context)),
                ),
                const Center(child: _RoomCodeCard(compact: false)),
              ],
            ),
          ),
        ),
      ),
    ],
  );

  static Widget _bar(
    double width, {
    MosiColorTheme mosiTheme = MosiColorTheme.base,
  }) => Container(
    width: width,
    height: 10,
    decoration: BoxDecoration(
      color: PlatformPaints.resolve(
        mosiTheme,
        MosiColors.white,
      ).withValues(alpha: 0.35),
      borderRadius: BorderRadius.circular(5),
    ),
  );
}

//=======================태블릿 2: 휴대폰에 설치==============================
enum _StoreState { get, loading, open }

class _StoreScreen extends StatelessWidget {
  const _StoreScreen({required this.color, required this.state});

  final Color color;
  final _StoreState state;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.maybeLocaleOf(context);
    final foreground = _guidePhoneTextColor(context, color);
    return ColoredBox(
      color: color,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(15),
                border: Border.all(
                  color: PlatformPaints.resolve(
                    MosiColorTheme.of(context),
                    MosiColors.ink,
                  ),
                  width: 2.5,
                ),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12.5),
                child: SvgPicture.asset(
                  'assets/images/logo/mosigame_app_icon.svg',
                  fit: BoxFit.cover,
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              _t('모시겜', 'Mosigame', 'Mosigame', 'Mosigame'),
              style: MosiFonts.sans(
                locale: locale,
                size: PlatformUiDimensions.text15,
                weight: FontWeight.w700,
                color: foreground,
              ),
            ),
            const SizedBox(height: 10),
            if (state == _StoreState.loading)
              Container(
                width: 94,
                height: 8,
                alignment: Alignment.centerLeft,
                decoration: BoxDecoration(
                  color: foreground.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: FractionallySizedBox(
                  widthFactor: 0.62,
                  child: Container(
                    height: 8,
                    decoration: BoxDecoration(
                      color: foreground,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
              )
            else
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: foreground,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  state == _StoreState.get
                      ? _t('받기', 'Get', '获取', '取得')
                      : _t('열기', 'Open', '打开', '打開'),
                  style: MosiFonts.sans(
                    locale: locale,
                    size: PlatformUiDimensions.text12,
                    weight: FontWeight.w700,
                    color: _guidePhoneTextColor(context, foreground),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _StoreCard extends StatelessWidget {
  const _StoreCard({required this.url, required this.name});

  final String url;
  final String name;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: _whiteCard(12, 6, mosiTheme: MosiColorTheme.of(context)),
    child: Row(
      children: [
        _StoreQr(url: url, size: 104),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name,
                style: MosiFonts.grotesk(
                  size: PlatformUiDimensions.text18,
                  color: PlatformPaints.resolve(
                    MosiColorTheme.of(context),
                    MosiColors.navy,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                _t(
                  '휴대폰 카메라로\n찍으면 바로 받아요',
                  'Scan with your\nphone camera',
                  '用手机相机\n扫码即可下载',
                  '用手機相機\n掃碼即可下載',
                ),
                style: MosiFonts.sans(
                  locale: Localizations.maybeLocaleOf(context),
                  size: PlatformUiDimensions.text13,
                  color: PlatformPaints.resolve(
                    MosiColorTheme.of(context),
                    MosiColors.muted,
                  ),
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _InstallArt extends StatelessWidget {
  const _InstallArt();

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      Positioned(
        left: 0,
        right: 0,
        top: 6,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Padding(
              padding: EdgeInsets.only(bottom: 10),
              child: _Phone(
                width: 150,
                height: 270,
                degrees: -7,
                screen: _StoreScreen(
                  color: _guidePhoneColor(context, MosiColors.green),
                  state: _StoreState.get,
                ),
              ),
            ),
            SizedBox(width: 26),
            _Phone(
              width: 160,
              height: 290,
              screen: _StoreScreen(
                color: _guidePhoneColor(context, MosiColors.navy),
                state: _StoreState.loading,
              ),
            ),
            SizedBox(width: 26),
            Padding(
              padding: EdgeInsets.only(bottom: 10),
              child: _Phone(
                width: 150,
                height: 270,
                degrees: 7,
                screen: _StoreScreen(
                  color: _guidePhoneColor(context, MosiColors.sun),
                  state: _StoreState.open,
                ),
              ),
            ),
          ],
        ),
      ),
      const Positioned(
        left: 0,
        right: 6,
        bottom: 14,
        child: Row(
          children: [
            Expanded(
              child: _StoreCard(url: appUpdateIosStoreUrl, name: 'App Store'),
            ),
            SizedBox(width: 22),
            Expanded(
              child: _StoreCard(
                url: appUpdateAndroidStoreUrl,
                name: 'Google Play',
              ),
            ),
          ],
        ),
      ),
    ],
  );
}

//=======================태블릿 3: 휴대폰으로 참가==============================
class _JoinScreen extends StatelessWidget {
  const _JoinScreen();

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.maybeLocaleOf(context);
    final background = _guidePhoneColor(context, MosiColors.navy);
    final foreground = _guidePhoneTextColor(context, background);
    return ColoredBox(
      color: background,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 30, 16, 0),
        child: Column(
          children: [
            Text(
              _t(
                '어느 방에 들어갈까요?',
                'Which room are you joining?',
                '要加入哪个房间？',
                '要加入哪個房間？',
              ),
              maxLines: 1,
              style: MosiFonts.sans(
                locale: locale,
                size: PlatformUiDimensions.text17,
                weight: FontWeight.w700,
                color: foreground,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              _t(
                '태블릿에 뜬 QR을 네모 안에 비춰 주세요',
                "Fit the tablet's QR inside the square",
                '请把平板上的二维码对准方框',
                '請把平板上的 QR 碼對準方框',
              ),
              maxLines: 1,
              style: MosiFonts.sans(
                locale: locale,
                size: PlatformUiDimensions.text10,
                color: foreground.withValues(alpha: 0.73),
              ),
            ),
            const SizedBox(height: 16),
            Container(
              width: 186,
              height: 186,
              decoration: BoxDecoration(
                color: PlatformPaints.resolve(
                  MosiColorTheme.of(context),
                  MosiColors.navy,
                ),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: PlatformPaints.resolve(
                    MosiColorTheme.of(context),
                    MosiColors.ink,
                  ),
                  width: 3,
                ),
                boxShadow: [
                  BoxShadow(
                    color: PlatformPaints.resolve(
                      MosiColorTheme.of(context),
                      MosiColors.ink,
                    ),
                    offset: PlatformUiEffects.shadow4x4,
                  ),
                ],
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  const _FinderCorners(
                    inset: 11,
                    length: 26,
                    stroke: 4,
                    color: MosiColors.sun,
                  ),
                  Transform.rotate(
                    angle: -6 * math.pi / 180,
                    child: const _RoomQr(size: 96),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < _sampleRoomCode.length; i++) ...[
                  if (i > 0) const SizedBox(width: 6),
                  Container(
                    width: 30,
                    height: 38,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: PlatformPaints.resolve(
                        MosiColorTheme.of(context),
                        MosiColors.white,
                      ),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: PlatformPaints.resolve(
                          MosiColorTheme.of(context),
                          MosiColors.ink,
                        ),
                        width: 2,
                      ),
                    ),
                    child: Text(
                      _sampleRoomCode[i],
                      style: MosiFonts.grotesk(
                        size: PlatformUiDimensions.text18,
                        color: PlatformPaints.resolve(
                          MosiColorTheme.of(context),
                          MosiColors.navy,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _JoinArt extends StatelessWidget {
  const _JoinArt();

  @override
  Widget build(BuildContext context) => Stack(
    clipBehavior: Clip.none,
    children: [
      _at(
        0,
        150,
        const _Tablet(width: 330, height: 240, screen: _MiniRoomScreen()),
      ),
      _at(
        236,
        86,
        CustomPaint(
          size: Size(160, 90),
          painter: _ArrowPainter(
            curve: [
              Offset(6, 70),
              Offset(50, 4),
              Offset(110, 4),
              Offset(146, 44),
            ],
            head: [Offset(134, 46), Offset(148, 46), Offset(146, 31)],
            dash: 9,
            gap: 8,
            mosiTheme: MosiColorTheme.of(context),
          ),
        ),
      ),
      _at(
        364,
        8,
        const _Phone(
          width: 250,
          height: 520,
          degrees: 3,
          screen: _JoinScreen(),
        ),
      ),
      _at(
        18,
        496,
        _Chip(
          label: _t(
            '그룹 참여 → QR 찍기',
            'Join group → scan QR',
            '加入群组 → 扫码',
            '加入群組 → 掃碼',
          ),
          color: PlatformPaints.resolve(
            MosiColorTheme.of(context),
            MosiColors.white,
          ),
        ),
      ),
    ],
  );
}

//=======================태블릿 4: 둘러앉아 시작==============================
class _GameScreen extends StatelessWidget {
  const _GameScreen();

  @override
  Widget build(BuildContext context) => ColoredBox(
    key: const ValueKey('guide-shared-game-board'),
    color: PlatformPaints.resolve(MosiColorTheme.of(context), MosiColors.navy),
    child: Stack(
      alignment: Alignment.center,
      children: [
        Positioned.fill(
          left: 40,
          right: 40,
          top: 18,
          bottom: 18,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: PlatformPaints.resolve(
                MosiColorTheme.of(context),
                MosiColors.white,
              ).withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(999),
            ),
          ),
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _Card(
              label: 'A',
              color: PlatformPaints.resolve(
                MosiColorTheme.of(context),
                MosiColors.red,
              ),
              degrees: -6,
            ),
            SizedBox(width: 10),
            _Card(
              label: 'K',
              color: PlatformPaints.resolve(
                MosiColorTheme.of(context),
                MosiColors.ink,
              ),
              degrees: 3,
            ),
            SizedBox(width: 10),
            _Card(
              label: '7',
              color: PlatformPaints.resolve(
                MosiColorTheme.of(context),
                MosiColors.sky,
              ),
              degrees: 8,
            ),
          ],
        ),
      ],
    ),
  );
}

class _SeatPhone extends StatelessWidget {
  const _SeatPhone({
    super.key,
    required this.characterId,
    required this.color,
    required this.degrees,
    required this.cards,
  });

  final String characterId;
  final Color color;
  final double degrees;
  final List<_Card> cards;

  @override
  Widget build(BuildContext context) => _Phone(
    width: 96,
    height: 168,
    degrees: degrees,
    screen: ColoredBox(
      color: color,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            MosiFace(characterId: characterId, size: 40, ring: true),
            const SizedBox(height: 8),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < cards.length; i++) ...[
                  if (i > 0) const SizedBox(width: 3),
                  cards[i],
                ],
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

class _TableArt extends StatelessWidget {
  const _TableArt();

  @override
  Widget build(BuildContext context) => Stack(
    clipBehavior: Clip.none,
    children: [
      _at(
        30,
        70,
        Container(
          width: 560,
          height: 420,
          decoration: BoxDecoration(
            color: PlatformPaints.resolve(
              MosiColorTheme.of(context),
              MosiColors.white,
            ).withValues(alpha: 0.12),
            borderRadius: const BorderRadius.all(Radius.elliptical(280, 210)),
            border: Border.all(
              color: PlatformPaints.resolve(
                MosiColorTheme.of(context),
                MosiColors.white,
              ).withValues(alpha: 0.25),
              width: 2,
            ),
          ),
        ),
      ),
      _at(
        160,
        190,
        const _Tablet(width: 300, height: 196, screen: _GameScreen()),
      ),
      _at(
        262,
        4,
        _SeatPhone(
          key: const ValueKey('guide-phone-top'),
          characterId: 'popcorn',
          color: PlatformPaints.resolve(
            MosiColorTheme.of(context),
            MosiColors.navy,
          ),
          degrees: 180,
          cards: [
            _Card(
              label: 'Q',
              color: PlatformPaints.resolve(
                MosiColorTheme.of(context),
                MosiColors.ink,
              ),
              small: true,
            ),
            _Card(
              label: '2',
              color: PlatformPaints.resolve(
                MosiColorTheme.of(context),
                MosiColors.red,
              ),
              small: true,
            ),
          ],
        ),
      ),
      _at(
        262,
        388,
        _SeatPhone(
          key: const ValueKey('guide-private-card'),
          characterId: 'burger',
          color: PlatformPaints.resolve(
            MosiColorTheme.of(context),
            MosiColors.navy,
          ),
          degrees: 0,
          cards: [
            _Card(
              label: 'A',
              color: PlatformPaints.resolve(
                MosiColorTheme.of(context),
                MosiColors.red,
              ),
              small: true,
            ),
            _Card(
              label: '9',
              color: PlatformPaints.resolve(
                MosiColorTheme.of(context),
                MosiColors.sky,
              ),
              small: true,
            ),
          ],
        ),
      ),
      _at(
        4,
        190,
        _SeatPhone(
          key: const ValueKey('guide-phone-left'),
          characterId: 'bucket',
          color: PlatformPaints.resolve(
            MosiColorTheme.of(context),
            MosiColors.navy,
          ),
          degrees: 90,
          cards: [
            _Card(
              label: '5',
              color: PlatformPaints.resolve(
                MosiColorTheme.of(context),
                MosiColors.ink,
              ),
              small: true,
            ),
            _Card(
              label: 'J',
              color: PlatformPaints.resolve(
                MosiColorTheme.of(context),
                MosiColors.red,
              ),
              small: true,
            ),
          ],
        ),
      ),
      _at(
        520,
        190,
        _SeatPhone(
          key: const ValueKey('guide-phone-right'),
          characterId: 'milk',
          color: PlatformPaints.resolve(
            MosiColorTheme.of(context),
            MosiColors.navy,
          ),
          degrees: -90,
          cards: [
            _Card(
              label: '8',
              color: PlatformPaints.resolve(
                MosiColorTheme.of(context),
                MosiColors.sky,
              ),
              small: true,
            ),
            _Card(
              label: '3',
              color: PlatformPaints.resolve(
                MosiColorTheme.of(context),
                MosiColors.ink,
              ),
              small: true,
            ),
          ],
        ),
      ),
      _at(
        120,
        176,
        _Chip(
          label: _t(
            '모두 함께 보는 게임판',
            'The board everyone sees',
            '大家一起看的游戏桌',
            '大家一起看的遊戲桌',
          ),
          color: PlatformPaints.resolve(
            MosiColorTheme.of(context),
            MosiColors.white,
          ),
        ),
      ),
      _at(
        380,
        484,
        _Chip(
          label: _t('나만 보는 내 카드', 'Cards only you see', '只有我能看的手牌', '只有我能看的手牌'),
          color: PlatformPaints.resolve(
            MosiColorTheme.of(context),
            MosiColors.white,
          ),
        ),
      ),
    ],
  );
}

//=======================휴대폰 1~3==============================
class _PhoneRoomArt extends StatelessWidget {
  const _PhoneRoomArt();

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      _at(
        4,
        68,
        const _Tablet(width: 334, height: 236, screen: _MiniRoomScreen()),
      ),
    ],
  );
}

/// 휴대폰 로비(스캐너)를 줄인 화면입니다.
class _LobbyMiniScreen extends StatelessWidget {
  const _LobbyMiniScreen();

  @override
  Widget build(BuildContext context) {
    const logoFont = 'packages/${MosiFonts.package}/${MosiFonts.logo}';
    final words = _lobbyTitleParts();
    final background = _guidePhoneColor(context, MosiColors.navy);
    final foreground = _guidePhoneTextColor(context, background);
    return ColoredBox(
      color: background,
      child: Padding(
        padding: const EdgeInsets.only(top: 24),
        child: Column(
          children: [
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(text: words.$1),
                  TextSpan(
                    text: 'QR',
                    style: TextStyle(
                      color: _guidePhoneColor(context, MosiColors.sun),
                    ),
                  ),
                  TextSpan(text: words.$2),
                ],
              ),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: logoFont,
                fontSize: PlatformUiDimensions.text16,
                height: 1.25,
                color: foreground,
              ),
            ),
            const SizedBox(height: 12),
            Container(
              width: 124,
              height: 124,
              decoration: BoxDecoration(
                color: PlatformPaints.resolve(
                  MosiColorTheme.of(context),
                  _finderInside,
                ),
                borderRadius: BorderRadius.circular(15),
                border: Border.all(
                  color: PlatformPaints.resolve(
                    MosiColorTheme.of(context),
                    MosiColors.ink,
                  ),
                  width: 3,
                ),
                boxShadow: [
                  BoxShadow(
                    color: PlatformPaints.resolve(
                      MosiColorTheme.of(context),
                      MosiColors.ink,
                    ),
                    offset: PlatformUiEffects.shadow0x5,
                  ),
                ],
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  const _FinderCorners(
                    inset: 9,
                    length: 24,
                    stroke: 4,
                    color: MosiColors.sun,
                  ),
                  Transform.rotate(
                    angle: -6 * math.pi / 180,
                    child: const _RoomQr(size: 64),
                  ),
                  Positioned(
                    left: 14,
                    right: 14,
                    top: 68,
                    child: Container(
                      height: 3,
                      decoration: BoxDecoration(
                        color: _guidePhoneColor(context, MosiColors.sun),
                        borderRadius: BorderRadius.circular(2),
                        boxShadow: [
                          BoxShadow(
                            color: _guidePhoneColor(context, MosiColors.sun),
                            blurRadius: PlatformUiDimensions.shadowBlurRadius10,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 로비 제목 '태블릿의 QR을 / 비추면 바로 입장'의 QR 앞뒤 글입니다.
(String, String) _lobbyTitleParts() => (
  _t('태블릿의 ', "Scan the tablet's ", '扫描平板的', '掃描平板的'),
  _t('을\n비추면 바로 입장', '\nto join right away', '\n立即进入', '\n立即進入'),
);

class _PhoneScanArt extends StatelessWidget {
  const _PhoneScanArt();

  @override
  Widget build(BuildContext context) => Stack(
    clipBehavior: Clip.none,
    children: [
      _at(
        0,
        60,
        _Tablet(
          width: 170,
          height: 122,
          screen: ColoredBox(
            color: _roomScreen,
            child: Center(child: _RoomQr(size: 74)),
          ),
        ),
      ),
      _at(
        80,
        16,
        CustomPaint(
          size: Size(120, 80),
          painter: _ArrowPainter(
            curve: [
              Offset(8, 60),
              Offset(40, 4),
              Offset(86, 4),
              Offset(112, 34),
            ],
            head: [Offset(100, 36), Offset(113, 36), Offset(112, 22)],
            dash: 8,
            gap: 7,
            mosiTheme: MosiColorTheme.of(context),
          ),
        ),
      ),
      _at(
        182,
        30,
        const _Phone(
          width: 160,
          height: 310,
          degrees: 3,
          screen: _LobbyMiniScreen(),
        ),
      ),
    ],
  );
}

class _PhoneTableArt extends StatelessWidget {
  const _PhoneTableArt();

  @override
  Widget build(BuildContext context) => Stack(
    clipBehavior: Clip.none,
    children: [
      _at(
        0,
        30,
        SizedBox(
          width: _wideArt.width * 0.55,
          height: _wideArt.height * 0.55,
          child: FittedBox(
            child: SizedBox.fromSize(size: _wideArt, child: const _TableArt()),
          ),
        ),
      ),
    ],
  );
}
