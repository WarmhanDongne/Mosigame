import 'dart:math' as math;

import 'package:game_kit/sound/sound_effects.dart';
import 'package:game_kit/sound/app_sounds.dart';
import 'package:flutter/material.dart';
import 'package:game_kit/core/layout/device_layout.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:game_kit/mosi_ui/mosi_text.dart';
import 'package:project00/platform/home/newgui/common/lobby_canvas.dart';
import 'package:project00/platform/home/newgui/common/lobby_controls.dart';
import 'package:project00/platform/theme/lobby_modal_tokens.dart';
import 'package:project00/platform/theme/lobby_prototype_style.dart';

//=======================새 로비 팝업==============================
// 디자인 캔버스 '모달 새 디자인'의 공용 조각입니다. 흰 반투명 카드, 맨 위
// 동그란 표시, 제목·설명, 같은 폭의 두 버튼(또는 긴 버튼 하나)으로 짭니다.
// 나가기 확인·공지·점검·카메라 권한·통계 동의가 모두 이 조각을 씁니다.

/// 새 로비 팝업을 엽니다. 막이 흐려지는 동안 카드가 아래에서 살짝 떠오르며
/// 커지고, 닫을 때는 반대로 가라앉습니다([LobbyModalMotionSpec]).
Future<T?> showLobbyModal<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool barrierDismissible = true,
  String openSound = AppSounds.open,
}) {
  return Navigator.of(context, rootNavigator: true).push<T>(
    _LobbyModalRoute<T>(
      builder: builder,
      dismissible: barrierDismissible,
      label: MaterialLocalizations.of(context).modalBarrierDismissLabel,
      sheet: false,
      openSound: openSound,
    ),
  );
}

/// 아래에서 올라오는 새 로비 시트를 엽니다(내 정보처럼 내용이 긴 화면).
Future<T?> showLobbySheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
}) {
  return Navigator.of(context, rootNavigator: true).push<T>(
    _LobbyModalRoute<T>(
      builder: builder,
      dismissible: true,
      label: MaterialLocalizations.of(context).modalBarrierDismissLabel,
      sheet: true,
      openSound: AppSounds.open,
    ),
  );
}

class _LobbyModalRoute<T> extends PopupRoute<T> {
  _LobbyModalRoute({
    required this.builder,
    required this.dismissible,
    required this.label,
    required this.sheet,
    required this.openSound,
  });

  final WidgetBuilder builder;
  final bool dismissible;
  final String label;
  final bool sheet;
  final String openSound;

  @override
  TickerFuture didPush() {
    SoundEffects.play(navigator!.context, openSound);
    return super.didPush();
  }

  @override
  bool didPop(T? result) {
    SoundEffects.play(navigator!.context, AppSounds.close);
    return super.didPop(result);
  }

  @override
  Color? get barrierColor => LobbyProtoStyle.modalScrim;

  @override
  bool get barrierDismissible => dismissible;

  @override
  String? get barrierLabel => label;

  @override
  Duration get transitionDuration =>
      sheet ? LobbyModalMotionSpec.sheetEnter : LobbyModalMotionSpec.enter;

  @override
  Duration get reverseTransitionDuration =>
      sheet ? LobbyModalMotionSpec.sheetExit : LobbyModalMotionSpec.exit;

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    if (sheet) {
      return Align(
        alignment: Alignment.bottomCenter,
        child: Builder(builder: builder),
      );
    }
    return SafeArea(
      child: Center(child: Builder(builder: builder)),
    );
  }

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    final curved = CurvedAnimation(
      parent: animation,
      curve: LobbyModalMotionSpec.enterCurve,
      reverseCurve: LobbyModalMotionSpec.exitCurve,
    );
    if (sheet) {
      return SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 1),
          end: Offset.zero,
        ).animate(curved),
        child: child,
      );
    }
    return LobbyModalRise(animation: curved, child: child);
  }
}

/// 카드가 아래에서 살짝 떠오르며 커지고 또렷해지는 움직임입니다.
///
/// 길 위 팝업(경로)과 로비 안 팝업([LobbyModalPresence])이 함께 씁니다.
class LobbyModalRise extends StatelessWidget {
  const LobbyModalRise({
    super.key,
    required this.animation,
    required this.child,
    this.fade = true,
  });

  final Animation<double> animation;
  final Widget child;

  /// 카드도 함께 흐려졌다 나타날지입니다.
  final bool fade;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      child: child,
      builder: (context, child) {
        final t = animation.value;
        final scale =
            LobbyModalMotionSpec.scaleFrom +
            (1 - LobbyModalMotionSpec.scaleFrom) * t;
        final moved = Transform.translate(
          offset: Offset(0, LobbyModalMotionSpec.rise * (1 - t)),
          child: Transform.scale(scale: scale, child: child),
        );
        return fade ? Opacity(opacity: t.clamp(0.0, 1.0), child: moved) : moved;
      },
    );
  }
}

/// 로비 화면 안에 그리는 팝업(나가기 확인·프로필 설정·내보내기 확인)을
/// 부드럽게 띄우고 내립니다.
///
/// [visible]이 꺼져도 내려가는 움직임이 끝날 때까지 [child]를 그려 둡니다.
/// 안쪽 카드는 [LobbyModalCardMotion]으로 감싸면 막은 흐려지기만 하고 카드는
/// 떠오릅니다.
class LobbyModalPresence extends StatefulWidget {
  const LobbyModalPresence({
    super.key,
    required this.visible,
    required this.child,
    this.sounds = true,
  });

  final bool visible;
  final Widget child;

  /// 열고 닫는 소리를 낼지입니다. 창이 아닌 것을 띄울 때 끕니다.
  final bool sounds;

  @override
  State<LobbyModalPresence> createState() => _LobbyModalPresenceState();
}

class _LobbyModalPresenceState extends State<LobbyModalPresence>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: LobbyModalMotionSpec.enter,
    reverseDuration: LobbyModalMotionSpec.exit,
  );
  late final CurvedAnimation _curved = CurvedAnimation(
    parent: _controller,
    curve: LobbyModalMotionSpec.enterCurve,
    reverseCurve: LobbyModalMotionSpec.exitCurve,
  );
  Widget? _shown;

  @override
  void initState() {
    super.initState();
    if (widget.visible) {
      _shown = widget.child;
      _controller.forward();
    }
    _controller.addStatusListener(_onStatus);
  }

  void _onStatus(AnimationStatus status) {
    if (status == AnimationStatus.dismissed && mounted && !widget.visible) {
      setState(() => _shown = null);
    }
  }

  @override
  void didUpdateWidget(LobbyModalPresence oldWidget) {
    super.didUpdateWidget(oldWidget);
    final reduce = MediaQuery.disableAnimationsOf(context);
    if (widget.sounds && widget.visible != oldWidget.visible) {
      SoundEffects.play(
        context,
        widget.visible ? AppSounds.open : AppSounds.close,
      );
    }
    if (widget.visible) {
      _shown = widget.child;
      if (reduce) {
        _controller.value = 1;
      } else if (!oldWidget.visible) {
        _controller.forward();
      }
    } else if (oldWidget.visible) {
      if (reduce) {
        _controller.value = 0;
        _shown = null;
      } else {
        _controller.reverse();
      }
    }
  }

  @override
  void dispose() {
    _curved.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final shown = _shown;
    if (shown == null) return const SizedBox.shrink();
    return IgnorePointer(
      ignoring: !widget.visible,
      child: FadeTransition(
        opacity: _curved,
        child: _LobbyModalMotionScope(animation: _curved, child: shown),
      ),
    );
  }
}

class _LobbyModalMotionScope extends InheritedWidget {
  const _LobbyModalMotionScope({required this.animation, required super.child});

  final Animation<double> animation;

  @override
  bool updateShouldNotify(_LobbyModalMotionScope oldWidget) =>
      oldWidget.animation != animation;
}

/// [LobbyModalPresence] 안의 아래 시트(언어 고르기)를 아래에서 올라오게 합니다.
/// 밖에서는 그대로 그립니다.
class LobbyModalSheetMotion extends StatelessWidget {
  const LobbyModalSheetMotion({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scope = context
        .dependOnInheritedWidgetOfExactType<_LobbyModalMotionScope>();
    if (scope == null) return child;
    return AnimatedBuilder(
      animation: scope.animation,
      child: child,
      builder: (context, child) => FractionalTranslation(
        translation: Offset(0, 1 - scope.animation.value),
        child: child,
      ),
    );
  }
}

/// [LobbyModalPresence] 안의 카드를 떠오르게 합니다. 밖에서는 그대로 그립니다.
class LobbyModalCardMotion extends StatelessWidget {
  const LobbyModalCardMotion({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scope = context
        .dependOnInheritedWidgetOfExactType<_LobbyModalMotionScope>();
    if (scope == null) return child;
    // 막과 함께 이미 흐려지므로 카드는 움직임만 더합니다.
    return LobbyModalRise(
      animation: scope.animation,
      fade: false,
      child: child,
    );
  }
}

/// 화면 크기로 휴대폰·태블릿 시안 중 하나를 골라 비율과 치수를 알려 줍니다.
///
/// 팝업은 [LobbyCanvas] 밖에서 그려지므로 스스로 비율을 정합니다. 휴대폰을
/// 눕혀도 같은 크기로 보이도록 짧은 변·긴 변으로 비교합니다.
class LobbyModalScope extends StatelessWidget {
  const LobbyModalScope({super.key, required this.builder});

  final Widget Function(
    BuildContext context,
    LobbyMetrics metrics,
    LobbyModalSpec spec,
  )
  builder;

  static bool isTablet(BuildContext context) =>
      MediaQuery.sizeOf(context).shortestSide >= DeviceLayout.tabletBreakpoint;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final shortest = math.min(size.width, size.height);
    final longest = math.max(size.width, size.height);
    final tablet = isTablet(context);
    final metrics = tablet
        ? LobbyMetrics(
            size: Size(longest, shortest),
            design: LobbyProtoStyle.tabletCanvas,
          )
        : LobbyMetrics(
            size: Size(shortest, longest),
            design: LobbyProtoStyle.phoneCanvas,
          );
    final spec = tablet ? LobbyModalSpec.tablet : LobbyModalSpec.phone;
    return LobbyMetricsScope(
      metrics: metrics,
      child: Builder(builder: (context) => builder(context, metrics, spec)),
    );
  }
}

/// 팝업 카드입니다. [wide]면 목록이 들어가는 넓은 폭을 씁니다.
class LobbyModalCard extends StatelessWidget {
  const LobbyModalCard({
    super.key,
    required this.child,
    required this.semanticLabel,
    this.wide = false,
    this.status = false,
    this.crossAxisAlignment = CrossAxisAlignment.center,
  });

  final Widget child;
  final String semanticLabel;
  final bool wide;

  /// 버튼이 없는 진행 카드라 아래 여백을 조금 더 둡니다.
  final bool status;
  final CrossAxisAlignment crossAxisAlignment;

  @override
  Widget build(BuildContext context) {
    return LobbyModalScope(
      builder: (context, m, spec) {
        final padding = status ? spec.statusPadding : spec.padding;
        final maxWidth = MediaQuery.sizeOf(context).width;
        return Material(
          type: MaterialType.transparency,
          child: Semantics(
            scopesRoute: true,
            namesRoute: true,
            explicitChildNodes: true,
            label: semanticLabel,
            child: Container(
              key: const Key('lobby-modal-card'),
              width: math.min(
                m.px(wide ? spec.wideWidth : spec.width),
                maxWidth,
              ),
              padding: EdgeInsets.fromLTRB(
                m.px(padding.left),
                m.px(padding.top),
                m.px(padding.right),
                m.px(padding.bottom),
              ),
              decoration: BoxDecoration(
                color: LobbyProtoStyle.surfaceA(.97),
                borderRadius: BorderRadius.circular(m.px(spec.radius)),
                border: Border.all(color: LobbyProtoStyle.modalBorder),
                boxShadow: LobbyProtoStyle.modalShadow(m.scale),
              ),
              child: DefaultTextStyle.merge(
                textAlign: crossAxisAlignment == CrossAxisAlignment.center
                    ? TextAlign.center
                    : TextAlign.start,
                child: child,
              ),
            ),
          ),
        );
      },
    );
  }
}

/// 맨 위 동그란 표시입니다. 아이콘·그림·캐릭터 얼굴을 담습니다.
class LobbyModalBadge extends StatelessWidget {
  const LobbyModalBadge({super.key, required this.tone, this.icon, this.child})
    : assert(icon != null || child != null);

  /// 캐릭터 얼굴(나가기 확인)입니다.
  LobbyModalBadge.avatar({Key? key, required String assetPath})
    : this(
        key: key,
        tone: LobbyModalTone.avatar,
        child: Image.asset(assetPath, fit: BoxFit.cover),
      );

  final LobbyModalTone tone;
  final IconData? icon;

  /// 동그라미 안을 꽉 채우는 그림입니다. [icon]보다 우선합니다.
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    final spec = _specOf(context);
    final halo = tone.halo;
    final side = m.px(spec.badge);
    return Container(
      width: side,
      height: side,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: tone.background,
        boxShadow: halo == null
            ? null
            : <BoxShadow>[
                BoxShadow(
                  color: LobbyProtoStyle.surface,
                  spreadRadius: m.px(spec.badgeRing),
                ),
                BoxShadow(
                  color: halo,
                  spreadRadius: m.px(spec.badgeRing + spec.badgeHalo),
                ),
              ],
      ),
      clipBehavior: Clip.antiAlias,
      alignment: Alignment.center,
      child:
          child ??
          Icon(icon, size: m.px(spec.badgeIcon), color: tone.foreground),
    );
  }
}

/// 제목과 설명입니다. 표시가 있으면 그 아래 간격을 함께 둡니다.
class LobbyModalHeading extends StatelessWidget {
  const LobbyModalHeading({
    super.key,
    required this.title,
    this.message,
    this.badge,
  });

  final String title;
  final String? message;
  final Widget? badge;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    final spec = _specOf(context);
    final locale = Localizations.maybeLocaleOf(context);
    final message = this.message;
    final badge = this.badge;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        if (badge != null) ...<Widget>[
          badge,
          SizedBox(height: m.px(spec.badgeGap)),
        ],
        MosiText(
          title,
          textAlign: TextAlign.center,
          style: LobbyProtoStyle.text(
            m.px(spec.titleSize),
            weight: FontWeight.w900,
            letterSpacing: m.px(LobbyModalSpec.titleLetterSpacing),
            height: LobbyModalSpec.titleHeight,
            locale: locale,
          ),
        ),
        if (message != null && message.isNotEmpty) ...<Widget>[
          SizedBox(height: m.px(spec.messageGap)),
          MosiBalancedText(
            message,
            textAlign: TextAlign.center,
            style: LobbyProtoStyle.text(
              m.px(spec.messageSize),
              height: LobbyModalSpec.messageHeight,
              color: LobbyProtoStyle.textMuted,
              locale: locale,
            ),
          ),
        ],
      ],
    );
  }
}

/// 아래 버튼 줄입니다. [secondaryLabel]이 없으면 긴 버튼 하나만 둡니다.
class LobbyModalActions extends StatelessWidget {
  const LobbyModalActions({
    super.key,
    required this.primaryLabel,
    required this.onPrimary,
    this.primaryKey,
    this.primaryIcon,
    this.secondaryLabel,
    this.onSecondary,
    this.secondaryKey,
    this.primaryDanger = false,
  });

  /// 되돌릴 수 없는 동작(회원 탈퇴)이면 기본 버튼을 빨강으로 칠합니다.
  final bool primaryDanger;

  final String primaryLabel;
  final VoidCallback onPrimary;
  final Key? primaryKey;
  final IconData? primaryIcon;
  final String? secondaryLabel;
  final VoidCallback? onSecondary;
  final Key? secondaryKey;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    final spec = _specOf(context);
    final icon = primaryIcon;
    final primary = LobbyPrimaryButton(
      key: primaryKey,
      label: primaryLabel,
      onPressed: onPrimary,
      height: spec.buttonHeight,
      radius: spec.buttonRadius,
      fontSize: spec.buttonFont,
      horizontalPadding: spec.buttonPadding,
      color: primaryDanger ? LobbyProtoStyle.fresh : null,
      icon: icon == null
          ? null
          : Icon(
              icon,
              size: m.px(spec.buttonIcon),
              color: LobbyProtoStyle.surface,
            ),
    );
    final secondaryLabel = this.secondaryLabel;
    return Padding(
      padding: EdgeInsets.only(top: m.px(spec.actionsGap)),
      child: secondaryLabel == null
          ? SizedBox(width: double.infinity, child: primary)
          : Row(
              children: <Widget>[
                Expanded(
                  child: LobbyGhostButton(
                    key: secondaryKey,
                    label: secondaryLabel,
                    onPressed: onSecondary,
                    height: spec.buttonHeight,
                    radius: spec.buttonRadius,
                    fontSize: spec.buttonFont,
                    horizontalPadding: spec.buttonPadding,
                    fontWeight: FontWeight.w500,
                    foreground: LobbyProtoStyle.ink,
                    expand: true,
                  ),
                ),
                SizedBox(width: m.px(spec.buttonGap)),
                Expanded(child: primary),
              ],
            ),
    );
  }
}

/// 요청을 기다리는 동안 보이는 점 셋입니다.
class LobbyModalDots extends StatelessWidget {
  const LobbyModalDots({super.key});

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    final spec = _specOf(context);
    return Padding(
      padding: EdgeInsets.only(top: m.px(spec.dotsGap)),
      child: ExcludeSemantics(
        child: MosiLoadingDots(
          color: LobbyProtoStyle.primary,
          size: m.px(spec.dotSize),
        ),
      ),
    );
  }
}

/// 카드 안에 까는 연보라 판입니다(점검 시간·통계 항목).
class LobbyModalPanel extends StatelessWidget {
  const LobbyModalPanel({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    final spec = _specOf(context);
    final pad = spec.panelPadding;
    return Container(
      width: double.infinity,
      margin: EdgeInsets.only(top: m.px(spec.panelGap)),
      padding: EdgeInsets.fromLTRB(
        m.px(pad.left),
        m.px(pad.top),
        m.px(pad.right),
        m.px(pad.bottom),
      ),
      decoration: BoxDecoration(
        color: LobbyProtoStyle.canvasTint,
        borderRadius: BorderRadius.circular(m.px(spec.panelRadius)),
        border: Border.all(color: LobbyProtoStyle.primaryA(.1)),
      ),
      child: child,
    );
  }
}

/// 지금 그리는 팝업의 치수입니다. [LobbyModalScope] 안에서 씁니다.
LobbyModalSpec lobbyModalSpecOf(BuildContext context) => _specOf(context);

LobbyModalSpec _specOf(BuildContext context) =>
    LobbyMetrics.of(context).design == LobbyProtoStyle.tabletCanvas
    ? LobbyModalSpec.tablet
    : LobbyModalSpec.phone;

/// 화면 아래에 붙는 흰 시트의 틀입니다. [LobbyModalPresence] 안에서 바깥을 어둡게
/// 하고 아래에서 올라옵니다. [onDismiss]가 없으면 바깥을 눌러도 닫히지 않습니다.
class LobbyBottomSheetFrame extends StatelessWidget {
  const LobbyBottomSheetFrame({
    super.key,
    required this.child,
    required this.padding,
    required this.semanticLabel,
    this.onDismiss,
    this.scrim = .36,
  });

  final Widget child;
  final EdgeInsets padding;
  final String semanticLabel;
  final VoidCallback? onDismiss;

  /// 뒤 화면을 어둡게 하는 정도입니다.
  final double scrim;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    return Stack(
      children: <Widget>[
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onDismiss,
            child: ColoredBox(
              color: LobbyProtoStyle.ink.withValues(alpha: scrim),
            ),
          ),
        ),
        Align(
          alignment: Alignment.bottomCenter,
          child: LobbyModalSheetMotion(
            child: Semantics(
              scopesRoute: true,
              namesRoute: true,
              explicitChildNodes: true,
              label: semanticLabel,
              child: Container(
                width: double.infinity,
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.sizeOf(context).height * .94,
                ),
                padding: m.insets(
                  left: padding.left,
                  top: padding.top,
                  right: padding.right,
                  bottom: padding.bottom,
                ),
                decoration: BoxDecoration(
                  color: LobbyProtoStyle.surface,
                  borderRadius: BorderRadius.vertical(
                    top: Radius.circular(m.px(LobbySheetSpec.radius)),
                  ),
                  boxShadow: <BoxShadow>[
                    BoxShadow(
                      color: LobbyProtoStyle.primaryA(.2),
                      blurRadius: m.px(40),
                      offset: Offset(0, -m.px(10)),
                    ),
                  ],
                ),
                child: child,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
