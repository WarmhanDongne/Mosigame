import 'package:flutter_test/flutter_test.dart';
import 'package:project00/preview/phone_exit_modal_preview.dart' as preview;

void main() {
  testWidgets('퇴장 Preview 버튼은 Navigator 하위 context로 전체 화면을 연다', (tester) async {
    preview.main();
    await tester.pumpAndSettle();

    await tester.tap(find.text('휴대폰 나가기 화면 열기'));
    await tester.pumpAndSettle();

    expect(find.text('게임과 그룹에서 나갈까요?'), findsOneWidget);
    expect(find.text('더 놀래요'), findsOneWidget);
  });
}
