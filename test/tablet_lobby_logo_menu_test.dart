import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project00/generated/l10n/app_localizations.dart';
import 'package:project00/platform/home/tablet/widgets/tablet_lobby_layout.dart';

Widget _app(Widget child) => MaterialApp(
  locale: const Locale('ko'),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(backgroundColor: const Color(0xFF5A3FF0), body: child),
);

void main() {
  testWidgets('넓은 화면은 방 패널을 오른쪽 끝에 위아래로 꽉 차게 붙인다', (tester) async {
    tester.view.physicalSize = const Size(1180, 820);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      _app(
        TabletLobbyLayout(
          content: const SizedBox.expand(),
          roomPanel: Builder(
            builder: (context) {
              final slot = TabletLobbyRoomSlot.maybeOf(context);
              return SizedBox.expand(
                key: const ValueKey('slot-probe'),
                child: Text(slot?.edge == true ? 'edge' : 'card'),
              );
            },
          ),
        ),
      ),
    );
    final panel = tester.getRect(find.byKey(const ValueKey('slot-probe')));
    expect(find.text('edge'), findsOneWidget);
    expect(panel.right, 1180);
    expect(panel.top, 0);
    expect(panel.bottom, 820);
  });
}
