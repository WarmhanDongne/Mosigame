import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:game_final_call/shared/widgets/party_pop.dart';
import 'package:game_final_call/tablet/widgets/result_overlay.dart';
import 'package:project00/platform/theme/platform_theme.dart';
import 'package:project00/platform/theme/special_day_theme.dart';
import 'package:project00/platform/theme/special_day_theme_service.dart';

ThemeData palette(String seed) => PlatformTheme.light(
  specialDayTheme: SpecialDayThemeData.fromMap({
    'enabled': true,
    'colors': {'primary': seed},
  }),
);
void main() {
  test('theme construction does not change the legacy active theme', () {
    MosiRuntimeColors.update(MosiColorTheme.base);
    palette('#176B45');
    PlatformTheme.dark(
      specialDayTheme: SpecialDayThemeData.fromMap({
        'enabled': true,
        'colors': {'primary': '#C62828'},
      }),
    );
    expect(MosiRuntimeColors.resolve(MosiColors.lime), MosiColors.lime);
  });
  test('semantic team colors are not remapped to the brand key color', () {
    for (final seed in ['#176B45', '#C62828']) {
      final theme = palette(seed).extension<MosiColorTheme>()!;
      for (final color in [
        FinalCallResultTeamColors.blue,
        FinalCallResultTeamColors.red,
        FinalCallResultTeamColors.green,
        const Color(0xFF3D7BFF),
        const Color(0xFFFF5A5F),
        const Color(0xFF1FB57A),
      ]) {
        expect(theme.resolve(color), color);
      }
      final text = theme.readableOn(theme.primary, theme.text);
      final a = theme.primary.computeLuminance(), b = text.computeLuminance();
      expect(
        ((a > b ? a : b) + .05) / ((a > b ? b : a) + .05),
        greaterThanOrEqualTo(4.5),
      );
    }
  });
  testWidgets('independent scopes and painters update without global state', (
    tester,
  ) async {
    final colors = <Color>[];
    Widget sample(String seed) => Theme(
      data: palette(seed),
      child: Builder(
        builder: (context) {
          colors.add(MosiColorTheme.of(context).primary);
          return const FinalCallBurstRays(size: 100);
        },
      ),
    );
    await tester.pumpWidget(
      MaterialApp(home: Row(children: [sample('#176B45'), sample('#C62828')])),
    );
    expect(
      colors,
      containsAllInOrder([const Color(0xFF176B45), const Color(0xFFC62828)]),
    );
    final previous = tester
        .widget<CustomPaint>(
          find.descendant(
            of: find.byType(FinalCallBurstRays).first,
            matching: find.byType(CustomPaint),
          ),
        )
        .painter!;
    await tester.pumpWidget(
      MaterialApp(home: Row(children: [sample('#C62828'), sample('#C62828')])),
    );
    final current = tester
        .widget<CustomPaint>(
          find.descendant(
            of: find.byType(FinalCallBurstRays).first,
            matching: find.byType(CustomPaint),
          ),
        )
        .painter!;
    expect(current.shouldRepaint(previous), isTrue);
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'one config subscription applies updates, boundaries and cancellation',
    (tester) async {
      var listens = 0, cancels = 0;
      final source = StreamController<Map<String, dynamic>?>(
        onListen: () => listens++,
        onCancel: () => cancels++,
      );
      var clock = DateTime.utc(2026, 12, 24);
      final service = SpecialDayThemeService(
        watchDocument: () => source.stream,
        clock: () => clock,
      );
      final received = <SpecialDayThemeData>[];
      final sub = service.watch(device: 'phone').listen(received.add);
      final now = clock;
      source.add({
        'enabled': true,
        'startsAt': now.add(const Duration(seconds: 1)).toIso8601String(),
        'endsAt': now.add(const Duration(seconds: 3)).toIso8601String(),
        'colors': {'primary': '#176B45'},
      });
      await tester.pump();
      expect(received.last.enabled, isFalse);
      clock = now.add(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      expect(received.last.primary, 0xFF176B45);
      clock = now.add(const Duration(seconds: 3));
      await tester.pump(const Duration(seconds: 2));
      expect(received.last.enabled, isFalse);
      // Direct document changes must update without re-creating the service.
      source.add({
        'enabled': true,
        'colors': {'primary': '#C62828'},
      });
      await tester.pump();
      expect(received.last.primary, 0xFFC62828);
      source.add(null);
      await tester.pump();
      expect(received.last.enabled, isFalse);
      expect(listens, 1);
      unawaited(sub.cancel());
      await tester.pump();
      expect(cancels, 1);
      unawaited(source.close());
      await tester.pump();
    },
  );
}
