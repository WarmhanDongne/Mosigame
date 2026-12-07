// [rulebook.dart] 는 파이널콜의 태블릿 게임 규칙 화면을 구성하는 파일이다.
//
// - [Package] : 파이널콜
// - [TabletWidget] : 태블릿 게임 화면에서 재사용하는 UI를 구성함
//
// 즉, 공용 화면의 단계·결과·설정 표시를 작은 책임으로 나눠 관리하기 위해 필요한 파일이다.

// ========================[ import ]==========================
import 'package:flutter/material.dart';
import 'package:game_final_call/shared/widgets/rule_summary.dart';
import 'package:game_kit/models/game_room_context.dart';

// ============================================================

// ---------------------------------------------------------------------------
// 태블릿 규칙 설명 화면
// ---------------------------------------------------------------------------
class FinalCallTabletRoleBook extends StatelessWidget {
  const FinalCallTabletRoleBook({super.key, required this.provider});

  final GameRoomContext provider;

  @override
  Widget build(BuildContext context) {
    // 한 화면 요약판(룰북 B안)입니다. 그림·문구는 rule_summary.dart에 있습니다.
    return FinalCallTabletRuleSummary(provider: provider);
  }
}
