import 'package:game_kit/phone/widgets/show_phone_header.dart';
import 'package:game_final_call/phone/widgets/hand_card_stack.dart';
import 'package:game_final_call/phone/widgets/phone_fit.dart';
// [top_bar.dart] 는 파이널콜에서 사용하는 휴대폰 게임 화면에서 재사용하는 UI를 구성하는 파일이다.
//
// - [Package] : 파이널콜
// - [PhoneWidget] : 휴대폰 게임 화면에서 재사용하는 UI를 구성함
//
// 즉, 플레이어 입력과 상태 표시를 작은 책임으로 나눠 관리하기 위해 필요한 파일이다.

// ========================[ import ]==========================
import 'package:flutter/material.dart';
import 'package:game_final_call/shared/providers/game_controller.dart';
import 'package:game_final_call/game_copy.dart';
import 'package:game_final_call/shared/widgets/rule_summary.dart';
import 'package:game_kit/phone/widgets/ripple_dialog.dart';
import 'package:game_final_call/game_theme.dart';
import 'package:game_final_call/shared/widgets/party_pop.dart';
import 'package:game_kit/localization/game_locale.dart';

// ============================================================

/// 상단바가 차지하는 높이입니다(시안 58).
///
/// 상단바는 공용 셸이 화면 위에 겹쳐 그리므로, 게임 화면은 같은 높이를 비워
/// 두어야 카드·조작부 위치가 달라지지 않습니다.
const double finalCallPhoneTopBarHeight = 58;

/// Final Call 휴대폰 상단바입니다.
///
/// 손패 위에는 지금 할 일을, 오른쪽에는 남은 시간 고리와 나가기 버튼을 둡니다.
/// 내 얼굴·하트와 짝꿍은 화면 왼쪽([FinalCallMeColumn])에 있습니다.
class FinalCallPhoneTopBar extends StatelessWidget {
  const FinalCallPhoneTopBar({
    super.key,
    required this.controller,
    required this.onExitRoom,
    this.visibleCallerUid,
  });

  final FinalCallController controller;
  final VoidCallback onExitRoom;

  /// CALL 안내를 강조해서 보여 줄 선언자입니다.
  final String? visibleCallerUid;

  static const style = ShowPhoneHeaderStyle(
    foreground: Colors.white,
    exitBack: Color(0x2EFFFFFF),
    exitTile: Colors.white,
    exitIcon: FinalCallColors.ink,
    ring: FinalCallColors.yellow,
  );

  @override
  Widget build(BuildContext context) {
    final game = controller;
    final deadline = game.turnDeadlineAt;
    final timed =
        deadline != null &&
        game.phase != 'dealing' &&
        !game.showsEliminated &&
        !game.isFinished &&
        (game.isMyTurn || game.canSubmitFinalHand);
    return FinalCallPhoneScaled(
      height: finalCallPhoneTopBarHeight,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          FinalCallPhoneLayout.edge +
              FinalCallPhoneLayout.meWidth +
              FinalCallPhoneLayout.gap,
          0,
          FinalCallPhoneLayout.edge,
          0,
        ),
        child: Row(
          children: [
            Expanded(
              child: Semantics(
                liveRegion: true,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    finalCallPhoneTitle(
                      game,
                      visibleCallerUid: visibleCallerUid,
                    ),
                    maxLines: 1,
                    style: finalCallPopText(
                      28,
                      color: Colors.white,
                      height: 1.2,
                    ),
                  ),
                ),
              ),
            ),
            if (timed) ...[
              ShowPhoneTimer(
                key: ValueKey(deadline),
                expiresAt: deadline,
                warnsTimeUp: true,
                style: style,
              ),
              const SizedBox(width: 10),
            ],
            ShowPhoneExitButton(style: style, onExit: (_) => onExitRoom()),
          ],
        ),
      ),
    );
  }
}

/// 손패 위에 크게 쓰는, 지금 할 일입니다.
String finalCallPhoneTitle(
  FinalCallController game, {
  String? visibleCallerUid,
}) {
  if (game.showsEliminated || game.isFinished) return '';
  if (game.phase == 'roundResult') {
    return GameLocale.select(
      ko: '카드를 공개해요',
      en: 'Revealing cards',
      zhHans: '正在亮牌',
      zhHant: '正在亮牌',
    );
  }
  if (game.isFinalSubmitPhase) return FinalCallCopy.submitFinal;
  if (game.isMyTurn) {
    if (game.pendingDraw != null) return FinalCallCopy.pickOrDiscard;
    if (game.phase == 'finalTurns') return FinalCallCopy.lastSwap;
    return game.holdsFourCard
        ? FinalCallCopy.fourCardMyTurn
        : FinalCallCopy.myTurn;
  }
  final caller = game.players[visibleCallerUid];
  if (caller != null) {
    return FinalCallCopy.callBy(
      caller.uid == game.uid ? FinalCallCopy.me : caller.nickname,
    );
  }
  return GameLocale.select(
    ko: '내 카드',
    en: 'My cards',
    zhHans: '我的牌',
    zhHant: '我的牌',
  );
}

/// Final Call 규칙 다이얼로그를 엽니다.
///
/// 한 화면 요약판(룰북 B안)입니다. 넘김 없이 한 판의 흐름을 다 보여 줍니다.
void showFinalCallRules(BuildContext context, [Offset? origin]) {
  final screenSize = MediaQuery.sizeOf(context);
  showPhoneRippleDialog<void>(
    context: context,
    origin: origin ?? Offset(screenSize.width - 82, 28),
    builder: (_) => const FinalCallPhoneRuleSummary(),
  );
}
