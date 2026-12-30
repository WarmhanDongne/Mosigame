import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:game_kit/mosi_ui/mosi_ui_style.dart';
import 'package:project00/platform/theme/platform_theme.dart';
import 'package:project00/platform/theme/game_visual_scope.dart';
import 'package:project00/platform/theme/special_day_theme.dart';
import 'package:project00/platform/widgets/platform_components.dart';

void main() {
  testWidgets(
    'platform controls share sizing while game routes and dialogs retain defaults',
    (tester) async {
      final config = SpecialDayThemeData.fromMap({
        'enabled': true,
        'colors': {'primary': '#176B45'},
      });
      final style = MosiUiStyle.standard.copyWith(
        buttonHeight: 68,
        buttonFontSize: 21,
        buttonShadowDepth: 9,
      );
      late BuildContext lobby;
      late MosiColorTheme gamePalette, dialogPalette;
      late MosiUiStyle gameStyle, dialogStyle;
      await tester.pumpWidget(
        MaterialApp(
          theme: PlatformTheme.light(specialDayTheme: config, uiStyle: style),
          home: Builder(
            builder: (context) {
              lobby = context;
              return Scaffold(
                body: Column(
                  children: [
                    PlatformButton(label: '로비 버튼', onPressed: () {}),
                    TextButton(
                      onPressed: () => showDialog<void>(
                        context: context,
                        builder: (_) => Dialog(
                          child: PlatformButton(
                            label: '플랫폼 모달',
                            onPressed: () {},
                          ),
                        ),
                      ),
                      child: const Text('모달 열기'),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      );
      final label = tester.widget<Text>(find.text('로비 버튼'));
      expect(label.style!.fontSize, 21);
      await tester.tap(find.text('모달 열기'));
      await tester.pumpAndSettle();
      expect(tester.widget<Text>(find.text('플랫폼 모달')).style!.fontSize, 21);
      Navigator.of(lobby).pop();
      await tester.pumpAndSettle();
      Navigator.of(lobby).push(
        MaterialPageRoute<void>(
          builder: (_) => GameVisualScope(
            child: Builder(
              builder: (gameContext) {
                gamePalette = MosiColorTheme.of(gameContext);
                gameStyle = MosiUiStyle.of(gameContext);
                return Scaffold(
                  body: TextButton(
                    onPressed: () => showDialog<void>(
                      context: gameContext,
                      builder: (dialogContext) {
                        dialogPalette = MosiColorTheme.of(dialogContext);
                        dialogStyle = MosiUiStyle.of(dialogContext);
                        return const Dialog(child: Text('게임 모달'));
                      },
                    ),
                    child: const Text('게임 모달 열기'),
                  ),
                );
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(gamePalette.enabled, isFalse);
      expect(gameStyle.buttonHeight, 52);
      await tester.tap(find.text('게임 모달 열기'));
      await tester.pumpAndSettle();
      expect(dialogPalette.enabled, isFalse);
      expect(dialogStyle.buttonHeight, 52);
      expect(tester.takeException(), isNull);
    },
  );
}
