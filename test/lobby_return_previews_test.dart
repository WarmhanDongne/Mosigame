import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_eleven/phone/noir_view.dart';
import 'package:game_kit/game_flow/game_flow_copy.dart';
import 'package:project00/platform/home/tablet/widgets/tablet_lobby_return_guard.dart';
import 'package:project00/preview/eleven_phone_result.dart';
import 'package:project00/preview/tablet_lobby_return_notice.dart';

// #365 Preview가 실제 위젯으로 그려지고 주요 전환이 동작하는지 확인합니다.
void main() {
  testWidgets('태블릿 로비 이동 Preview: 열기 → 퇴장 → 안내 → 로비', (tester) async {
    tester.view.physicalSize = const Size(1366, 1024);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(buildTabletLobbyReturnNoticePreview());
    await tester.tap(find.text('게임 결과 화면 열기'));
    await tester.pumpAndSettle();
    expect(find.byType(TabletLobbyReturnGuard), findsOneWidget);

    await tester.tap(find.text('참가자 퇴장 → 대기실 복귀'));
    await tester.pump();
    expect(
      find.text(GameFlowCopy.insufficientPlayersReturnToLobby),
      findsOneWidget,
    );
    await tester.pump(TabletLobbyReturnGuard.closeDelay);
    await tester.pumpAndSettle();
    expect(find.byType(TabletLobbyReturnGuard), findsNothing);
    expect(find.text('게임 결과 화면 열기'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('일레븐 휴대폰 결과 Preview: P08·P09·P10에 상단 줄이 없다', (tester) async {
    tester.view.physicalSize = const Size(1600, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(buildElevenPhoneResultPreview());
    await tester.pump(const Duration(seconds: 3));
    for (final label in const [
      'P08 이긴 사람 (A)',
      'P09 진 사람 (B)',
      'P10 무승부 · A 휴대폰',
      'P10 무승부 · B 휴대폰',
    ]) {
      await tester.tap(find.text(label).first);
      await tester.pump(const Duration(seconds: 3));
      expect(find.byType(ElevenPhoneNoirView), findsOneWidget, reason: label);
      expect(
        find.byKey(const ValueKey('eleven-phone-exit')),
        findsNothing,
        reason: label,
      );
      expect(tester.takeException(), isNull, reason: label);
    }
    await tester.tap(find.text('비교: P05 진행 중 (상단 줄 있음)').first);
    await tester.pump(const Duration(seconds: 3));
    expect(find.byKey(const ValueKey('eleven-phone-exit')), findsOneWidget);
  });
}
