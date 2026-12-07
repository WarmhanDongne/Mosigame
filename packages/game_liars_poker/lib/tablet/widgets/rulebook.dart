// [rulebook.dart] 태블릿 메뉴의 규칙 버튼이 여는 라이어스 포커 규칙 요약판(룰북 B안)을
// 연결하는 파일이다. 내용은 shared/widgets/rule_summary.dart에 있다.

// ========================[ import ]==========================
import 'package:flutter/material.dart';
import 'package:game_kit/models/game_room_context.dart';
import 'package:game_liars_poker/shared/widgets/rule_summary.dart';

// ============================================================

// ---------------------------------------------------------------------------
// 태블릿 규칙 설명 화면
// ---------------------------------------------------------------------------
class LiarsPokerTabletRulebook extends StatelessWidget {
  const LiarsPokerTabletRulebook({super.key, required this.provider});

  final GameRoomContext provider;

  @override
  Widget build(BuildContext context) {
    // 한 화면 요약판(룰북 B안)입니다. 그림·문구는 rule_summary.dart에 있습니다.
    return LiarsPokerTabletRuleSummary(provider: provider);
  }
}

/// 이전 클래스 이름을 사용하는 코드와 팀원 브랜치를 위한 호환 별칭입니다.
@Deprecated('LiarsPokerTabletRulebook을 사용하세요.')
typedef RoleBook = LiarsPokerTabletRulebook;
