/// 마피아의 소리입니다. 무대 소리와 음악은 태블릿만 냅니다.
///
/// 밤에는 휴대폰이 아무 소리도 내지 않습니다. 누르는 소리로 역할을 들키지 않게 합니다.
abstract final class MafiaSounds {
  static const _root = 'packages/game_mafia/assets/games/mafia/sounds';

  /// 밤낮으로 되풀이하는 예전 밤 음악입니다.
  static const background = '$_root/background.m4a';

  static const start = '$_root/start.mp3';

  /// 밤이 될 때 울립니다.
  static const gong = '$_root/gong.mp3';
  static const turn = '$_root/turn.mp3';
  static const open = '$_root/open.mp3';
  static const pick = '$_root/pick.mp3';

  /// 표가 하나씩 공개될 때 납니다.
  static const lock = '$_root/lock.mp3';
  static const none = '$_root/none.mp3';
  static const heart = '$_root/heart.mp3';
  static const hit = '$_root/hit.mp3';
  static const slam = '$_root/slam.mp3';
  static const win = '$_root/win.mp3';

  /// 휴대폰에서 내 신분을 들춰 볼 때 납니다.
  static const flip = '$_root/flip.mp3';

  static const tablet = [
    start,
    gong,
    turn,
    open,
    pick,
    lock,
    none,
    heart,
    hit,
    slam,
    win,
  ];
}
