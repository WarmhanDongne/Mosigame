import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/shared/widgets/game_route_exit.dart';
import 'package:game_kit/mosi_ui/mosi_transitions.dart';
import 'package:game_kit/widgets/game_exit_route.dart';

void main() {
  testWidgets('material game route disables interactive back gestures', (
    tester,
  ) async {
    late NavigatorState navigator;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            navigator = Navigator.of(context);
            return const Scaffold(body: Center(child: Text('lobby')));
          },
        ),
      ),
    );

    late BuildContext gameContext;
    final route = GameExitMaterialPageRoute<void>(
      builder: (context) {
        gameContext = context;
        return const Scaffold(body: Center(child: Text('game')));
      },
    );
    navigator.push(route);
    await tester.pumpAndSettle();

    expect(route.popGestureEnabled, isFalse);
    expect(route.popDisposition, RoutePopDisposition.doNotPop);

    // Android 시스템 뒤로가기와 같은 maybePop은 게임을 닫지 않습니다.
    // doNotPop도 뒤로가기 요청 자체는 처리했으므로 maybePop은 true를 돌려주지만
    // 라우트는 그대로 남습니다.
    expect(await navigator.maybePop(), isTrue);
    await tester.pumpAndSettle();
    expect(find.text('game'), findsOneWidget);

    // 게임 내부의 명시적 종료는 뒤로가기 차단과 무관하게
    // 게임 라우트를 닫아야 합니다.
    exitGameRoute(gameContext);
    await tester.pumpAndSettle();
    expect(find.text('lobby'), findsOneWidget);
  });

  for (final coverEntry in [false, true]) {
    testWidgets('game exit uses the shared diagonal page wipe '
        '(${coverEntry ? 'cover' : 'material'} entry)', (tester) async {
      late NavigatorState navigator;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) {
              navigator = Navigator.of(context);
              return const Scaffold(body: Center(child: Text('lobby')));
            },
          ),
        ),
      );

      final PageRoute<void> route = coverEntry
          ? GameCoverEntryPageRoute<void>(
              cover: (_) => const ColoredBox(color: Colors.black),
              pageBuilder: (_, _, _) =>
                  const Scaffold(body: Center(child: Text('game'))),
            )
          : GameExitMaterialPageRoute<void>(
              builder: (_) => const Scaffold(body: Center(child: Text('game'))),
            );
      expect(route.popGestureEnabled, isFalse);
      expect(route.popDisposition, RoutePopDisposition.doNotPop);
      expect(route.reverseTransitionDuration, MosiTransitions.exit);
      if (coverEntry) {
        expect(route.transitionDuration, MosiTransitions.coverLift);
      }
      navigator.push(route);
      await tester.pumpAndSettle();
      expect(find.text('game'), findsOneWidget);
      ClipPath wipe() => tester.widget<ClipPath>(
        find.ancestor(
          of: find.text('game'),
          matching: find.byKey(const Key('mosi-page-wipe')),
        ),
      );
      // 다 드러난 뒤에는 자르지 않습니다.
      expect(wipe().clipper, isNull);

      navigator.pop();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 130));
      // 물러나는 중에는 대각선으로 거둬집니다.
      expect(find.text('game'), findsOneWidget);
      expect(wipe().clipper, isNotNull);

      await tester.pumpAndSettle();
      expect(find.text('lobby'), findsOneWidget);
      expect(find.text('game'), findsNothing);
    });
  }
}
