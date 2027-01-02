/// MaterialApp 배선입니다. 테마·인증 게이트·네트워크 가드·패치 게이트를 묶습니다.
///
/// `core/`가 아니라 앱 루트에 있는 이유: 이 파일은 platform(인증·테마)을 알아야
/// 하는데, `core`는 platform을 몰라야 합니다. 배선은 앱 셸의 일입니다
/// (`docs/engineering/PACKAGE_MIGRATION.md`).

library;

import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:game_kit/mosi_ui/mosi_focusable.dart';

//=======================앱 셸==============================

import 'dart:ui';
import 'dart:async';

import 'package:project00/generated/l10n/app_localizations.dart';
import 'package:project00/platform/localization/locale_settings.dart';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:game_kit/core/layout/device_layout.dart';
import 'package:game_kit/core/network/app_network_guard.dart';
import 'package:game_kit/core/update/shorebird_patch_gate.dart';
import 'package:game_kit/localization/game_locale.dart';
import 'package:game_kit/phone/widgets/screen_fit.dart';
import 'package:project00/games/game_registry.dart';
import 'package:project00/platform/auth/widgets/auth_gate.dart';
import 'package:project00/platform/theme/lobby_season.dart';
import 'package:project00/platform/theme/platform_theme.dart';
import 'package:project00/platform/theme/special_day_theme.dart';
import 'package:project00/platform/theme/seasonal_app_icon_service.dart';
import 'package:project00/platform/theme/special_day_theme_service.dart';
import 'package:project00/platform/theme/special_day_theme_widgets.dart';
import 'package:project00/platform/update/app_update_gate.dart';

class App extends StatefulWidget {
  const App({
    super.key,
    this.onInitialViewReady,
    this.userChanges,
    this.emailLinks,
    this.initialEmailLink,
    this.initialUpdateRequired = false,
    this.initialUpdateCheckCompleted = false,
    this.initialSpecialDayTheme,
    this.specialDayThemeService,
  });

  final Stream<User?>? userChanges;
  final VoidCallback? onInitialViewReady;
  final Stream<Uri>? emailLinks;
  final Uri? initialEmailLink;
  final bool initialUpdateRequired;
  final bool initialUpdateCheckCompleted;
  final SpecialDayThemeData? initialSpecialDayTheme;
  final SpecialDayThemeService? specialDayThemeService;

  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> {
  late SpecialDayThemeData _specialDayTheme;
  StreamSubscription<SpecialDayThemeData>? _themeSubscription;

  @override
  void initState() {
    super.initState();
    _specialDayTheme =
        widget.initialSpecialDayTheme ?? SpecialDayThemeData.none;
    unawaited(SeasonalAppIconService.apply(_specialDayTheme));
    if (widget.initialSpecialDayTheme == null ||
        widget.specialDayThemeService != null) {
      _themeSubscription =
          (widget.specialDayThemeService ?? SpecialDayThemeService())
              .watch(device: _deviceTarget)
              .listen((theme) {
                unawaited(SeasonalAppIconService.apply(theme));
                if (mounted) setState(() => _specialDayTheme = theme);
              });
    }
  }

  @override
  void dispose() {
    _themeSubscription?.cancel();
    super.dispose();
  }

  String get _deviceTarget {
    final view =
        PlatformDispatcher.instance.implicitView ??
        PlatformDispatcher.instance.views.firstOrNull;
    if (view == null) return 'phone';
    final size = view.physicalSize / view.devicePixelRatio;
    return size.shortestSide >= DeviceLayout.tabletBreakpoint
        ? 'tablet'
        : 'phone';
  }

  @override
  Widget build(BuildContext context) {
    final view =
        PlatformDispatcher.instance.implicitView ??
        PlatformDispatcher.instance.views.firstOrNull;
    final size = view != null
        ? (view.physicalSize / view.devicePixelRatio)
        : const Size(390, 844);

    final isTablet = size.shortestSide >= DeviceLayout.tabletBreakpoint;
    final currentDesignSize = isTablet
        ? const Size(834, 1194)
        // PhoneScreenFit이 이미 맞춘 만큼은 여기서 다시 키우지 않습니다.
        : const Size(390, 844) * PhoneScreenFit.scaleOf(size);

    return ScreenUtilInit(
      designSize: currentDesignSize,
      child: LocaleSettingsHost(
        builder: (context, settings) {
          GameLocale.current = settings.language.locale;
          LobbySeason.current = LobbySeason.of(
            _specialDayTheme.enabled ? _specialDayTheme.id : null,
          );
          return SpecialDayThemeScope(
            data: _specialDayTheme,
            child: MaterialApp(
              locale: settings.language.locale,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLanguage.values.map(
                (language) => language.locale,
              ),
              debugShowCheckedModeBanner: false,
              title: 'Project 00',
              theme: PlatformTheme.light(
                locale: settings.language.locale,
                specialDayTheme: _specialDayTheme,
              ),
              darkTheme: PlatformTheme.dark(
                locale: settings.language.locale,
                specialDayTheme: _specialDayTheme,
              ),
              themeMode: ThemeMode.light,
              // 서버가 요구하는 최소 빌드보다 낮으면 모든 화면 위에 스토어 업데이트
              // 안내를 덮습니다. 확인하지 못하면 그대로 통과합니다.
              builder: (context, child) {
                // 게임의 이전 전역 팔레트도 플랫폼 행사 색상을 받지 않습니다.
                MosiRuntimeColors.update(MosiColorTheme.base);
                return MosiRemoteControl(
                  child: AppUpdateGate(
                    initialUpdateRequired: widget.initialUpdateRequired,
                    checkOnStart: !widget.initialUpdateCheckCompleted,
                    child: AppNetworkGuard(
                      child: child ?? const SizedBox.shrink(),
                    ),
                  ),
                );
              },
              // 새 패치가 있으면 받는 동안만 패치 화면을 덮습니다. 확인 중에는
              // 화면을 막지 않고, 패치가 없거나 실패하면 그대로 통과합니다.
              home: widget.initialUpdateRequired
                  ? const SizedBox.shrink()
                  : SpecialDayThemeOverlay(
                      child: ShorebirdPatchGate(
                        child: AuthGate(
                          onInitialViewReady: widget.onInitialViewReady,
                          gameCatalog: const GameRegistry(),
                          showAnalyticsConsent: true,
                          userChanges: widget.userChanges,
                          emailLinks: widget.emailLinks,
                          initialEmailLink: widget.initialEmailLink,
                        ),
                      ),
                    ),
            ),
          );
        },
      ),
    );
  }
}
