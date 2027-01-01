// [game_sounds.dart] 는 ELEVEN에서 쓰는 배경음악과 효과음 경로를 모아 두는 파일이다.
//
// - [Package] : ELEVEN
// - [Sound] : 게임 진행 단계에 맞는 음악과 효과음을 관리함
//
// 소리는 방 가운데 태블릿에서만 낸다. 휴대폰까지 함께 울리면 같은 소리가 겹쳐 들린다.
// 새 음원은 앱 번들에 포함되어야 하므로 코드 패치(Shorebird)만으로는 전달되지 않는다.

/// ELEVEN 전용 소리 경로입니다. 2027-01-02에 사용자가 소리보드에서 듣고 정했습니다.
///
/// 배경음악은 Mad Gravity Studio "SHADY"(CC0, freesound.org/s/789664, 제작자가 이름
/// 표기를 부탁함)입니다. 효과음은 모두 CC0 녹음을 다듬은 것입니다: Kenney Casino·RPG
/// Audio, OpenGameArt "100 CC0 SFX"·"75 CC0 breaking / falling / hit sfx", Freesound
/// 683413(SholeColtis)·470710(I.fekry)·850021(Yoshicakes77).
/// Freesound에서 온 것은 아직 미리듣기 음질입니다. 원본을 받으면 같은 이름으로 바꿉니다.
/// 인트로는 Mixkit "cinematic glass hit suspense"입니다.
abstract final class ElevenSounds {
  static const _root = 'packages/game_eleven/assets/games/eleven/sounds';

  /// 새 판이 시작될 때(시작 인트로) 한 번 울립니다(4.7초).
  static const intro = '$_root/intro.m4a';

  /// 시작할 때 카드 11장이 한 번에 펼쳐집니다.
  static const cardDeal = '$_root/card_deal.mp3';

  /// 뽑은 카드를 자기 땅에 내려놓습니다.
  static const cardPlace = '$_root/card_place.mp3';

  /// 뽑은 카드가 뒤집혀 숫자가 나옵니다.
  static const cardFlip = '$_root/card_flip.mp3';

  /// 낸 카드를 끙끙 미는 세 번입니다. 세 번째는 [cardSlam]에 닿으며 끝납니다.
  static const cardPushFirst = '$_root/card_push_1.mp3';
  static const cardPushSecond = '$_root/card_push_2.mp3';
  static const cardPushLast = '$_root/card_push_3.mp3';

  /// 낸 카드가 칸에 쿵 놓입니다.
  static const cardSlam = '$_root/card_slam.mp3';

  /// 두 카드가 부딪칩니다.
  static const cardBump = '$_root/card_bump.mp3';

  /// 차례가 넘어가며 밝은 나무가 왼쪽에서 오른쪽으로 번집니다.
  static const turnWave = '$_root/turn_wave.mp3';

  /// 선공·승패 도장이 찍힙니다.
  static const stamp = '$_root/stamp.mp3';

  /// 종료 화면의 점수가 굴러가다 멈춥니다.
  static const scoreRoll = '$_root/score_roll.mp3';

  /// 이긴 사람에게 왕관이 내려옵니다.
  static const win = '$_root/win.mp3';

  /// 마감 5초 전부터 1초에 한 번씩 점점 높아지는 초읽기 다섯 번입니다.
  ///
  /// 도중에 멈춰야 하므로 [preloadTargets]에 넣지 않고 공용 `CountdownTickCue`로 냅니다.
  static const timer = '$_root/timer.mp3';

  /// 판 내내 반복되는 배경음악입니다(72초 루프). BGM 채널로 재생합니다.
  ///
  /// 반복 재생이라 화면을 떠날 때 반드시 멈춰야 하므로 [preloadTargets]에
  /// 넣지 않습니다.
  static const background = '$_root/background.m4a';

  /// 인트로가 울린 뒤 배경음악을 깔기까지 기다리는 시간입니다.
  ///
  /// 인트로에서 불이 켜지는 순간(`ElevenIntroMotion.lightsOn`)입니다. 그때는 인트로의
  /// 잔향이 거의 사라져 배경음악과 부딪치지 않습니다.
  static const backgroundAfterIntro = Duration(milliseconds: 3500);

  /// 한 프레임이 이보다 늦게 오면(백그라운드에서 돌아온 때 등) 지나간 소리를 내지
  /// 않습니다. 밀린 소리가 한꺼번에 울리는 것을 막습니다.
  static const lateLimit = Duration(milliseconds: 400);

  /// 첫 재생이 화면보다 늦지 않도록 게임 진입 때 미리 준비하는 효과음입니다.
  ///
  /// 같은 소리끼리 겹치지 않으므로 사본은 하나씩만 준비합니다(`solo`). 기기가 한 번에
  /// 준비할 수 있는 소리 수에 한계가 있습니다(`SoundService` 주석 참고).
  static const preloadTargets = [
    intro,
    cardDeal,
    cardPlace,
    cardFlip,
    cardPushFirst,
    cardPushSecond,
    cardPushLast,
    cardSlam,
    cardBump,
    turnWave,
    stamp,
    scoreRoll,
    win,
  ];

  /// 다른 게임에 들어갈 때 이 소리들을 놓아 주기 위한 preload 범위입니다.
  static const preloadScope = 'eleven';
}
