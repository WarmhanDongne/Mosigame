// [game_sounds.dart] 는 파이널콜에서 사용하는 게임 단계에 맞는 배경음과 효과음 재생을 관리하는 파일이다.
//
// - [Package] : 파이널콜
// - [Sound] : 게임 단계에 맞는 배경음과 효과음 재생을 관리함
//
// 즉, 화면 전환과 서버 상태에 맞춰 소리를 한 번만 재생하기 위해 필요한 파일이다.

/// Final Call 전용 사운드 경로입니다. 배경음악을 뺀 소리는 모두 직접 합성했습니다.
///
/// 방 가운데 태블릿에서만 냅니다. 여러 기기가 동시에 울리면 소리가 겹칩니다.
abstract final class FinalCallSounds {
  static const _root =
      'packages/game_final_call/assets/games/final_call/sounds';

  /// 게임 진행 중 반복 재생하는 파이널콜 전용 배경음악입니다.
  ///
  /// 효과음이 아니라 BGM 전용 플레이어로 재생합니다. 반복 재생이므로 게임
  /// 화면을 떠날 때 반드시 멈춰야 합니다([GameBackgroundMusic] 사용).
  static const background = '$_root/background.m4a';

  /// 시작 장면에서 자리마다 불이 켜지는 소리입니다.
  static const drum = '$_root/drum.mp3';
  static const start = '$_root/start.mp3';

  /// 카드가 한 장씩 날아갈 때 돌아가며 냅니다.
  static const cards = <String>[
    '$_root/card0.mp3',
    '$_root/card1.mp3',
    '$_root/card2.mp3',
    '$_root/card3.mp3',
  ];

  static const turn = '$_root/turn.mp3';

  /// CALL 버튼이 눌리는 순간입니다. 포카드 CALL도 같은 소리로 시작합니다.
  static const call = '$_root/call.mp3';

  /// 점수가 정해질 때와, 가장 낮은 점수를 가리킬 때입니다.
  static const score = '$_root/score.mp3';
  static const low = '$_root/low.mp3';

  /// 하트 풍선이 터지는 순간입니다.
  static const balloon = '$_root/balloon.mp3';

  /// 우승 팀 발표(태블릿 결과 화면)가 뜨는 순간 한 번 재생합니다.
  static const win = '$_root/win.mp3';
  static const draw = '$_root/draw.mp3';

  /// 휴대폰에서 카드를 고를 때 납니다.
  static const pick = '$_root/pick.mp3';

  /// 게임 진입 준비 단계에서 미리 풀어 둘 효과음입니다. 한 판에 한 번만 나는
  /// 소리도 미리 준비하지 않으면 첫 재생이 화면보다 늦습니다.
  static const preloadTargets = [
    drum,
    start,
    ...cards,
    turn,
    call,
    score,
    low,
    balloon,
    win,
    draw,
  ];
}
