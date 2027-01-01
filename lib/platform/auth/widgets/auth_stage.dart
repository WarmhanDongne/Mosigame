import 'dart:async';
import 'dart:math' as math;

import 'package:game_kit/sound/sound_effects.dart';
import 'package:game_kit/sound/app_sounds.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:game_kit/core/layout/device_layout.dart';
import 'package:project00/platform/auth/widgets/auth_cover_sphere.dart';
import 'package:project00/platform/home/newgui/common/lobby_brand.dart';
import 'package:project00/platform/home/newgui/common/lobby_canvas.dart';
import 'package:project00/platform/home/newgui/common/lobby_modal.dart';
import 'package:project00/platform/home/newgui/common/lobby_models.dart';
import 'package:project00/platform/home/newgui/common/lobby_strings.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_lobby_modals.dart';
import 'package:project00/platform/localization/locale_settings.dart';
import 'package:project00/platform/theme/lobby_modal_tokens.dart';
import 'package:project00/platform/theme/lobby_prototype_style.dart';

/// 로그인·회원가입 화면의 바탕입니다(디자인 캔버스 '로그인').
///
/// 위에는 로고와 언어 버튼, 뒤에는 표지 구체가 있습니다. [landing]은 아래쪽에
/// 놓이고, [sheet]가 있으면 아래에서 흰 창이 올라와 그 위를 덮습니다.
/// 태블릿에서는 둘 다 가운데 카드에 담습니다.
class AuthStage extends StatefulWidget {
  const AuthStage({
    super.key,
    this.landing,
    this.sheet,
    this.sheetLabel = '',
    this.onDismissSheet,
  }) : assert(landing != null || sheet != null);

  final Widget? landing;
  final Widget? sheet;

  /// 화면을 읽어 주는 기능이 말하는 창 이름입니다.
  final String sheetLabel;

  /// 창 바깥을 눌렀을 때입니다. 없으면 눌러도 닫히지 않습니다.
  final VoidCallback? onDismissSheet;

  /// 이미 [AuthStage] 안인지입니다. 안쪽 화면은 바탕을 다시 그리지 않습니다.
  static bool contains(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_AuthStageScope>() != null;

  @override
  State<AuthStage> createState() => _AuthStageState();
}

class _AuthStageState extends State<AuthStage> {
  /// 첫 화면의 제목부터 화면 아래까지의 시안 높이입니다. 구체가 나머지를 씁니다.
  static const double _landingHeight = 388;

  /// 구체가 제목 뒤로 겹쳐 흐려지는 길이입니다.
  static const double _overlap = 64;
  static const double _topBar = 54;
  static const double _side = 20;
  static const double _bottom = 36;
  static const double _cardWidth = 460;

  bool _languageOpen = false;

  /// 입력칸은 작은 기기에서도 줄이지 않고 스크롤합니다. 큰 기기에서만 키웁니다.
  static LobbyMetrics _formMetrics(double scale) {
    const design = LobbyProtoStyle.phoneCanvas;
    return LobbyMetrics(size: design * scale.clamp(1.0, 1.2), design: design);
  }

  @override
  Widget build(BuildContext context) {
    final tablet =
        MediaQuery.sizeOf(context).shortestSide >=
        DeviceLayout.tabletBreakpoint;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: LobbyProtoStyle.canvasTint,
        // 바탕은 그대로 두고 창 안쪽만 키보드 위로 올립니다.
        resizeToAvoidBottomInset: false,
        body: _AuthStageScope(
          child: LobbyCanvas(
            design: tablet
                ? LobbyProtoStyle.tabletCanvas
                : LobbyProtoStyle.phoneCanvas,
            builder: (context, metrics) => LobbyMetricsScope(
              metrics: _formMetrics(tablet ? 1 : metrics.scale),
              child: Builder(
                builder: (context) => tablet
                    ? _tablet(context, metrics.size)
                    : _phone(context, metrics.size),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _phone(BuildContext context, Size size) {
    final m = LobbyMetrics.of(context);
    final padding = MediaQuery.viewPaddingOf(context);
    final sphereHeight = math.max(
      m.px(_topBar * 4),
      size.height - m.px(_landingHeight - _overlap),
    );
    final landing = widget.landing;
    return Stack(
      children: <Widget>[
        Positioned(
          left: 0,
          right: 0,
          top: 0,
          height: sphereHeight,
          child: _sphere(
            Size(size.width, sphereHeight),
            scale: math.max(
              size.width / m.design.width * .7,
              sphereHeight / AuthCoverSphere.designHeight,
            ),
          ),
        ),
        _bar(context, top: math.max(m.px(_topBar), padding.top)),
        if (landing != null)
          Positioned(
            left: m.px(_side),
            right: m.px(_side),
            bottom: math.max(m.px(_bottom), padding.bottom),
            child: ExcludeFocus(
              excluding: widget.sheet != null,
              child: ExcludeSemantics(
                excluding: widget.sheet != null,
                child: landing,
              ),
            ),
          ),
        Positioned.fill(
          child: LobbyModalPresence(
            visible: widget.sheet != null,
            child: LobbyBottomSheetFrame(
              semanticLabel: widget.sheetLabel,
              scrim: .32,
              padding: const EdgeInsets.only(top: 12),
              onDismiss: widget.onDismissSheet,
              child: _sheetBody(context, padding.bottom),
            ),
          ),
        ),
        _language(),
      ],
    );
  }

  Widget _sheetBody(BuildContext context, double safeBottom) {
    final m = LobbyMetrics.of(context);
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    return AnimatedPadding(
      duration: const Duration(milliseconds: 120),
      padding: EdgeInsets.only(bottom: keyboard),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: m.px(LobbySheetSpec.handleWidth),
            height: m.px(LobbySheetSpec.handleHeight),
            decoration: BoxDecoration(
              color: LobbyProtoStyle.inkA(.18),
              borderRadius: BorderRadius.circular(m.px(3)),
            ),
          ),
          Flexible(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                m.px(_side),
                m.px(9),
                m.px(_side),
                m.px(_side) +
                    (keyboard > 0 ? 0 : math.max(m.px(12), safeBottom)),
              ),
              child: widget.sheet,
            ),
          ),
        ],
      ),
    );
  }

  Widget _tablet(BuildContext context, Size size) {
    final m = LobbyMetrics.of(context);
    final padding = MediaQuery.viewPaddingOf(context);
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    return Stack(
      children: <Widget>[
        Positioned.fill(
          child: _sphere(size, scale: size.longestSide / m.design.height * 1.6),
        ),
        _bar(context, top: math.max(m.px(28), padding.top)),
        Positioned.fill(
          top: math.max(m.px(28), padding.top) + m.px(_topBar),
          bottom: math.max(keyboard, padding.bottom),
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(_side),
              child: Container(
                width: _cardWidth,
                padding: const EdgeInsets.all(28),
                decoration: BoxDecoration(
                  color: LobbyProtoStyle.surfaceA(.97),
                  borderRadius: BorderRadius.circular(LobbySheetSpec.radius),
                  border: Border.all(color: LobbyProtoStyle.modalBorder),
                  boxShadow: LobbyProtoStyle.modalShadow(1),
                ),
                child: widget.sheet ?? widget.landing,
              ),
            ),
          ),
        ),
        _language(),
      ],
    );
  }

  /// 위(로고)와 아래(제목)로 갈수록 흐려지는 구체입니다.
  Widget _sphere(Size size, {required double scale}) {
    final centerY =
        size.height *
        AuthCoverSphere.designCenter /
        AuthCoverSphere.designHeight;
    final surface = LobbyProtoStyle.surface;
    final tint = LobbyProtoStyle.canvasTint;
    return Stack(
      clipBehavior: Clip.hardEdge,
      children: <Widget>[
        Positioned(
          left: 0,
          right: 0,
          top: centerY - size.height,
          height: size.height * 2,
          child: AuthCoverSphere(
            scale: scale,
            moving: widget.sheet == null && !_languageOpen,
          ),
        ),
        Positioned.fill(
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: const <double>[0, .16, .29, .73, .9, 1],
                  colors: <Color>[
                    surface,
                    surface.withValues(alpha: .92),
                    surface.withValues(alpha: 0),
                    tint.withValues(alpha: 0),
                    tint.withValues(alpha: .94),
                    tint,
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _bar(BuildContext context, {required double top}) {
    final m = LobbyMetrics.of(context);
    return Positioned(
      left: m.px(_side),
      right: m.px(_side),
      top: top,
      height: m.px(48),
      child: Row(
        children: <Widget>[
          LobbyBrandMark(height: 26, label: PhoneLobbyText.logoAlt),
          const Spacer(),
          PhoneLanguageButton(
            onPressed: () => setState(() => _languageOpen = true),
          ),
        ],
      ),
    );
  }

  Widget _language() {
    final settings = LocaleSettingsScope.maybeOf(context);
    void close() => setState(() => _languageOpen = false);
    return Positioned.fill(
      child: LobbyModalPresence(
        visible: _languageOpen,
        child: PhoneLanguageSheet(
          options: LobbyLanguageOption.all,
          selected: LobbyLanguageOption.current.code,
          onClose: close,
          onSelect: (option) {
            close();
            SoundEffects.play(context, AppSounds.select);
            if (settings == null) return;
            unawaited(settings.save(option.language, settings.region));
          },
        ),
      ),
    );
  }
}

class _AuthStageScope extends InheritedWidget {
  const _AuthStageScope({required super.child});

  @override
  bool updateShouldNotify(_AuthStageScope oldWidget) => false;
}
