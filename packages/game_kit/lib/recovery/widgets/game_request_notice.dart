import 'package:flutter/material.dart';
import 'package:game_kit/localization/game_locale.dart';
import 'package:game_kit/mosi_ui/mosi_alert_style.dart';
import 'package:game_kit/mosi_ui/mosi_connection_alert.dart';

/// 마지막 정상 게임 화면을 유지하면서 요청의 진행/실패를 알리는 공용 표시입니다.
/// 재시도 버튼은 현재 단계에서 여전히 유효한 명령일 때만 호출부가 제공합니다.
class GameRequestNotice extends StatelessWidget {
  const GameRequestNotice({
    super.key,
    this.busy = false,
    this.paused = false,
    this.message,
    this.onRetry,
    this.busyMessage = '서버 응답을 기다리고 있습니다…',
  });
  final bool busy;

  /// 실패가 아니라 연결과 화면 준비를 기다리며 멈춘 상태입니다.
  final bool paused;
  final String? message;
  final VoidCallback? onRetry;
  final String busyMessage;

  @override
  Widget build(BuildContext context) {
    if (!busy && (message == null || message!.isEmpty)) {
      return const SizedBox.shrink();
    }
    final text = (busy ? busyMessage : message!).localized;
    final retry = busy ? null : onRetry;
    return MosiConnectionAlert(
      phase: busy || paused
          ? MosiConnectionPhase.reconnecting
          : MosiConnectionPhase.lost,
      kind: busy
          ? MosiAlertKind.working
          : paused
          ? MosiAlertKind.unstable
          : MosiAlertKind.failed,
      labels: MosiConnectionLabels.same(text),
      // 보내는 중은 매번 창이 뜨면 거슬리므로 처음부터 그림만 보여 주고, 게임이
      // 멈춘 동안에는 왜 멈췄는지 계속 보여 줍니다.
      foldAfter: busy
          ? Duration.zero
          : paused
          ? null
          : retry == null
          ? MosiAlertStyle.foldAfter
          : MosiAlertStyle.actionHold,
      actions: [
        if (retry != null)
          MosiAlertAction(label: MosiConnectionCopy.retry, onPressed: retry),
      ],
    );
  }
}
