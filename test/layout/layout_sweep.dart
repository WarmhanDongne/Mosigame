// 화면을 기기 크기와 언어마다 그려 가려짐·잘림을 찾는 도우미입니다.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/core/layout/device_layout.dart';
import 'package:game_kit/core/time/server_clock.dart';
import 'package:game_kit/localization/game_locale.dart';
import 'package:game_kit/phone/widgets/screen_fit.dart';
import 'package:game_kit/sound/providers/sound_provider.dart';
import 'package:project00/generated/l10n/app_localizations.dart';
import 'package:project00/platform/theme/platform_theme.dart';
import 'package:project00/preview/support/preview_room.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ignore: depend_on_referenced_packages
import 'package:firebase_core_platform_interface/test.dart';

import '../../packages/game_kit/test/support/overflow_sweep.dart';
import '../support/firebase_test_bootstrap.dart';

export '../../packages/game_kit/test/support/overflow_sweep.dart';

/// 닉네임은 가장 긴 여덟 글자를 섞어 둡니다.
const sweepNames = [
  '가나다라마바사아',
  'WWWWWWWW',
  '서윤서윤서윤서윤',
  '하린하린하린하린',
  '도윤',
  '유나유나유나유나',
  '시우',
  '지우지우지우지우',
];

/// 평소에는 잘리기 쉬운 끝 크기만 봅니다. `SWEEP_ALL=1`이면 모든 기기를 봅니다.
const _edgeDevices = {
  'iPhone SE 1',
  '아래 단추 있는 안드로이드',
  'Galaxy Z Fold 바깥',
  'iPhone Pro Max',
  '작은 분할 화면',
  'iPad 1024',
  '16:9 안드로이드 탭',
  '큰 안드로이드 탭',
};

List<SweepDevice> _picked(List<SweepDevice> devices) =>
    Platform.environment['SWEEP_ALL'] == '1'
    ? devices
    : [
        for (final device in devices)
          if (_edgeDevices.contains(device.name.replaceAll(' 가로', ''))) device,
      ];

/// `SWEEP_TEXT=1.3`처럼 주면 기기의 글자 크기 설정을 키워 봅니다.
final _textScale =
    double.tryParse(Platform.environment['SWEEP_TEXT'] ?? '') ?? 1;

/// 화면 하나입니다. [act]는 창을 열거나 단추를 누르는 일입니다.
class LayoutScene {
  const LayoutScene(
    this.build, {
    this.act,
    this.settle = const [900, 900],
    this.home,
  });

  final Widget Function() build;
  final Future<void> Function(WidgetTester tester)? act;

  /// 그린 뒤 흘려 보낼 시간(ms)들입니다.
  final List<int> settle;

  /// 화면이 [MaterialApp]을 스스로 갖고 있으면 true입니다.
  final bool? home;
}

/// 화면이 시안만큼 긴 세로 휴대폰인지입니다. 이런 기기끼리는 줄도 같아야 합니다.
bool _sameShape(SweepDevice device) =>
    device.size.shortestSide < DeviceLayout.tabletBreakpoint &&
    device.size.height / device.size.width > 2.14;

/// [scenes]를 모든 기기와 언어로 그려 겹치거나 잘린 곳이 없는지 확인합니다.
///
/// 긴 휴대폰끼리는 줄이 바뀌는 곳도 같은지 봅니다([PhoneScreenFit]).
///
/// [allow]는 일부러 겹친 그림(부채처럼 편 카드, 로비 뒤쪽의 표지 등)입니다.
void sweepLayouts(
  String label, {
  required List<SweepDevice> devices,
  required Map<String, LayoutScene> Function() scenes,
  RegExp? allow,
}) {
  for (final locale in sweepLocales) {
    testWidgets('$label: 어느 기기에서도 가려지거나 잘리지 않는다 ($locale)', (tester) async {
      _muteAudio(tester);
      await loadSweepFonts(tester);
      SharedPreferences.setMockInitialValues({});
      ServerClock.debugSetOffset(0);
      GameLocale.current = locale;
      addTearDown(() => GameLocale.current = const Locale('ko'));
      addTearDown(tester.view.reset);
      tester.platformDispatcher.textScaleFactorTestValue = _textScale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final sound = PreviewSoundProvider();
      final sweep = OverflowSweep()..start();
      final shapes = <(String, String), (SweepDevice, String)>{};
      // 중간에 멈춰도 오류 처리기를 돌려놓아야 테스트가 끝납니다.
      try {
        for (final device in _picked(devices)) {
          applySweepDevice(tester, device);
          for (final name in scenes().keys) {
            // 마감 시각이 지나지 않도록 장면을 그릴 때마다 새로 만듭니다.
            final scene = scenes()[name]!;
            sweep.where = '$device · $label · $name';
            final child = scene.build();
            await tester.pumpWidget(
              RepaintBoundary(
                child: PhoneScreenFit(
                  child: scene.home ?? false
                      ? child
                      : ChangeNotifierProvider<SoundProvider>.value(
                          value: sound,
                          child: MaterialApp(
                            debugShowCheckedModeBanner: false,
                            locale: locale,
                            localizationsDelegates:
                                AppLocalizations.localizationsDelegates,
                            supportedLocales: AppLocalizations.supportedLocales,
                            theme: PlatformTheme.light(locale: locale),
                            home: Material(child: child),
                          ),
                        ),
                ),
              ),
            );
            for (final ms in scene.settle) {
              await tester.pump(Duration(milliseconds: ms));
            }
            await scene.act?.call(tester);
            sweep
              ..scanText(tester)
              ..scanOverlap(tester);
            if (_sameShape(device)) {
              for (final MapEntry(:key, :value)
                  in sweep.textLines(tester).entries) {
                final first = shapes.putIfAbsent((
                  name,
                  key,
                ), () => (device, value));
                if (first.$2 != value) {
                  sweep.problems.add(
                    '${sweep.where} | 기기마다 줄이 다름 | "$value" '
                    '↔ ${first.$1} "${first.$2}"',
                  );
                }
              }
            }
            await sweep.shot(tester, '$label ${sweep.where} $locale');
            await tester.pumpWidget(const SizedBox());
            // 남은 타이머를 끝까지 흘려 다음 장면에 섞이지 않게 합니다.
            await tester.pump(const Duration(seconds: 1));
          }
        }
      } finally {
        sweep.problems.removeWhere(
          (problem) =>
              allow?.hasMatch(problem.replaceAll('\u2060', '')) ?? false,
        );
        sweep.stop();
      }
      expect(sweep.problems, isEmpty, reason: sweep.problems.join('\n'));
    });
  }
}

/// 테스트에는 소리 내는 기능이 없으므로 모든 소리 요청에 성공이라고 답합니다.
void _muteAudio(WidgetTester tester) {
  final messenger = tester.binding.defaultBinaryMessenger;
  messenger.allMessagesHandler = (channel, handler, message) async {
    if (channel.startsWith('xyz.luan/audioplayers')) {
      return const StandardMethodCodec().encodeSuccessEnvelope(null);
    }
    return handler?.call(message);
  };
  addTearDown(() => messenger.allMessagesHandler = null);
}

/// 게임 화면이 Firebase 서비스를 만들 수 있게 가짜 앱을 준비합니다.
void setUpLayoutSweep() {
  TestWidgetsFlutterBinding.ensureInitialized();
  TestFirebaseCoreHostApi.setUp(FirebaseTestCore());
  setUpAll(initializeFirebaseAppsForTest);
}
