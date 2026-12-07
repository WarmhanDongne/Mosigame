// ignore: depend_on_referenced_packages
import 'package:firebase_core_platform_interface/test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project00/platform/auth/widgets/first_launch_guide.dart';
import 'package:project00/platform/home/phone/widgets/phone_header.dart';

import 'support/firebase_test_bootstrap.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  TestFirebaseCoreHostApi.setUp(_FirebaseCore());
  setUpAll(initializeFirebaseAppsForTest);

  testWidgets('휴대폰 물음표는 첫 실행 안내를 처음부터 열고 완료하면 로비로 돌아온다', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: true),
          child: child!,
        ),
        home: const Scaffold(body: PhoneHeader()),
      ),
    );

    const helpButton = ValueKey('phone-first-launch-guide-button');
    const guide = ValueKey('first-launch-guide');
    const next = ValueKey('first-launch-guide-next');
    expect(find.byKey(helpButton), findsOneWidget);

    await tester.tap(find.byKey(helpButton));
    await tester.pumpAndSettle();

    expect(find.byType(FirstLaunchGuide), findsOneWidget);
    expect(find.byKey(guide), findsOneWidget);
    expect(find.text('1 / 3'), findsOneWidget);

    await tester.tap(find.byKey(next));
    await tester.pumpAndSettle();
    expect(find.text('2 / 3'), findsOneWidget);

    await tester.tap(find.byKey(next));
    await tester.pumpAndSettle();
    expect(find.text('3 / 3'), findsOneWidget);

    await tester.tap(find.byKey(next));
    await tester.pumpAndSettle();

    expect(find.byType(FirstLaunchGuide), findsNothing);
    expect(find.byKey(helpButton), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

class _FirebaseCore extends FirebaseTestCore {}
