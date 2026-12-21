import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:game_kit/mosi_ui/mosi_ui_style.dart';
import 'package:project00/platform/theme/platform_theme.dart';
import 'package:project00/platform/widgets/platform_components.dart';

void main() {
  testWidgets('platform theme exposes shared typography and modal tokens', (
    tester,
  ) async {
    late BuildContext context;
    await tester.pumpWidget(
      MaterialApp(
        theme: PlatformTheme.light(),
        home: Builder(
          builder: (value) {
            context = value;
            return const SizedBox.shrink();
          },
        ),
      ),
    );

    expect(MosiTypography.of(context).button.fontSize, 16);
    expect(MosiModalStyle.of(context).borderWidth, 3);
    expect(MosiColorTheme.of(context).onPrimary, isNotNull);
  });

  testWidgets('platform buttons use semantic colors and shared sizing', (
    tester,
  ) async {
    final theme = PlatformTheme.light(
      uiStyle: MosiUiStyle.standard.copyWith(
        buttonHeight: 64,
        buttonFontSize: 20,
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: theme,
        home: const Center(
          child: PlatformButton(label: '공용 버튼', onPressed: null),
        ),
      ),
    );

    final label = tester.widget<Text>(find.text('공용 버튼'));
    expect(label.style?.fontSize, 20);
    expect(tester.takeException(), isNull);
  });
}
