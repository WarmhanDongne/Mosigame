import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:game_kit/mosi_ui/mosi_game_art.dart';
import 'package:project00/generated/l10n/app_localizations.dart';
import 'package:project00/platform/home/tablet/widgets/tablet_game_detail_header.dart';
import 'package:project00/platform/theme/platform_theme.dart';

void main() {
  testWidgets('게임 상세 헤더는 가운데 모시겜 로고 없이 선반 복귀만 표시한다', (tester) async {
    var backTaps = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: PlatformTheme.light(),
        locale: const Locale('ko'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => Scaffold(
            body: TabletGameDetailHeader(
              theme: MosiGameArt.russianRoulette.detailTheme.resolve(context),
              onBack: () => backTaps++,
            ),
          ),
        ),
      ),
    );

    expect(find.byType(MosiLogo), findsNothing);
    expect(
      find.byKey(const ValueKey('tablet-game-detail-back')),
      findsOneWidget,
    );
    expect(find.text('선반'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('tablet-game-detail-back')));
    expect(backTaps, 1);
    expect(tester.takeException(), isNull);
  });
}
