/// 로비 화면이 함께 쓰는 전환 시간입니다.
///
/// 버튼·항목의 작은 움직임은 `MosiMotion`, 팝업과 시트는 `LobbyModalSpec`을 씁니다.
/// 여기에는 화면과 단계가 바뀌는 시간만 둡니다.
abstract final class LobbyMotion {
  /// 같은 자리의 내용이 바뀌는 시간입니다.
  static const Duration swap = Duration(milliseconds: 250);

  /// 카드·안내가 떠오르는 시간입니다.
  static const Duration rise = Duration(milliseconds: 420);

  /// 화면과 층이 옮겨 가는 시간입니다.
  static const Duration move = Duration(milliseconds: 450);
}
