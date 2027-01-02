/// 무거운 13의 소리입니다.
///
/// 한 방에서 겹쳐 울리지 않도록 무대 소리와 음악은 태블릿만 내고, 휴대폰은 고르는 소리만 냅니다.
abstract final class HeavySounds {
  static const _root =
      'packages/game_heavy_thirteen/assets/games/heavy_thirteen/sounds';

  /// 판 내내 되풀이하는 배경음악입니다. 마디 끝에서 잘라 이어 들어도 박자가 맞습니다.
  ///
  /// 받은 원본 파일: maksymmalko-game-game-music-581017.mp3
  static const background = '$_root/background.m4a';

  /// 시작: 짐꾼이 솟아올라 인사하고, 모두 떠오르면 울립니다.
  static const hello = '$_root/hello.mp3';
  static const rise = '$_root/rise.mp3';
  static const start = '$_root/start.mp3';

  static const turn = '$_root/turn.mp3';

  /// 조개로 덮기, 한꺼번에 열기입니다.
  static const lock = '$_root/lock.mp3';
  static const open = '$_root/open.mp3';

  /// 돌 놓기, 거의 다 찼다는 경고, 패스입니다.
  static const stone = '$_root/stone.mp3';
  static const warn = '$_root/warn.mp3';
  static const none = '$_root/none.mp3';

  /// 침몰: 기우뚱 → 가라앉기 → 돌이 튀어나오기 → 벌점으로 떨어지기입니다.
  static const tilt = '$_root/sink0.mp3';
  static const sink = '$_root/sink1.mp3';
  static const spit = '$_root/spit.mp3';
  static const land = '$_root/land.mp3';

  static const win = '$_root/win.mp3';

  /// 휴대폰에서 돌과 칩을 고를 때 납니다.
  static const pick = '$_root/pick.mp3';
  static const chip = '$_root/chip.mp3';

  static const tablet = [
    hello,
    rise,
    start,
    turn,
    lock,
    open,
    stone,
    warn,
    none,
    tilt,
    sink,
    spit,
    land,
    win,
  ];
}
