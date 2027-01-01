/// 러시안 룰렛 전용 사운드 경로입니다.
///
/// 한 방의 여러 기기에서 겹쳐 울리지 않도록 BGM과 공개 연출 효과음은
/// 진행용 태블릿에서만 재생합니다. 배경음악을 뺀 소리는 모두 직접 합성했습니다.
abstract final class RussianRouletteSounds {
  static const _root =
      'packages/game_russian_roulette/assets/games/russian_roulette/sounds';

  /// 게임 진행 동안 반복 재생하는 긴장감 있는 배경음입니다.
  static const background = '$_root/background.m4a';

  /// 시작 장면: 탄창에 총알을 넣고 돌립니다.
  static const load = '$_root/load.mp3';
  static const reel = '$_root/reel.mp3';
  static const start = '$_root/start.mp3';

  /// 고른 행동을 보여 줄 때: 돌리기·안 하기는 [lock]·[none], 방패는 [shieldUp]입니다.
  static const lock = '$_root/lock.mp3';
  static const none = '$_root/none.mp3';
  static const shieldUp = '$_root/shield_up.mp3';

  /// 총이 생존자 사이를 한 칸 이동할 때 재생합니다.
  static const gunTurn = '$_root/gun_turn.mp3';

  /// 쏘기 직전: 공이치기를 당기고, 겨누고, 심장이 뜁니다.
  static const cock = '$_root/cock.mp3';
  static const aim = '$_root/aim.mp3';
  static const heart = '$_root/heart.mp3';

  /// 쏘는 순간과 맞은 소리, 방패에 막힌 소리입니다.
  static const fire = '$_root/fire.mp3';
  static const hit = '$_root/hit.mp3';
  static const block = '$_root/block.mp3';

  /// 마지막 생존자 결과 표시에서 재생합니다.
  static const win = '$_root/win.mp3';

  /// 휴대폰에서 행동을 고를 때 납니다.
  static const pick = '$_root/pick.mp3';

  /// 첫 연출이 화면보다 늦게 들리지 않도록 진입 시 미리 준비합니다.
  static const preloadTargets = [
    load,
    reel,
    start,
    lock,
    none,
    shieldUp,
    gunTurn,
    cock,
    aim,
    heart,
    fire,
    hit,
    block,
    win,
  ];
}
