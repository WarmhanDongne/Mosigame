// [app_sounds.dart] 는 여러 게임이 함께 사용하는 공통 음원 식별자를 관리하는 파일이다.
//
// - [Package] : 게임 공통 기반
// - [Sound] : 앱 공통 효과음과 재생 상태를 관리함
//
// 즉, 각 게임이 같은 소리 설정과 재생 규칙을 공유하기 위해 필요한 파일이다.

import 'package:flutter/widgets.dart';

/// 여러 게임이 함께 쓰는 공용 효과음 경로입니다.
///
/// 게임 전용 사운드는 `lib/games/<game>/sound/`에 따로 둡니다. 여기에는
/// `assets/sounds/`에 있는 것만 모읍니다.
abstract final class AppSounds {
  /// 카드가 한 장씩 날아갈 때마다 재생하는 짧은 효과음입니다.
  static const dealing = 'packages/game_kit/assets/sounds/dealing.mp3';

  /// 벌칙 결과 도장이 프로필에 찍히는 순간 재생하는 효과음입니다.
  ///
  /// 도장이 내려오기 시작할 때가 아니라 실제로 닿는 순간(진행도 0.30)에
  /// 재생합니다.
  static const stamp = 'packages/game_kit/assets/sounds/stamp.mp3';

  /// 벌칙 룰렛의 레버를 끝까지 내렸을 때 한 번 재생하는 효과음입니다.
  ///
  /// 레버가 실제로 잠기는 순간에만 재생합니다. 임계점에 못 미쳐 손을 뗀 뒤
  /// 레버가 제자리로 돌아가는 경우에는 재생하지 않습니다.
  static const lever = 'packages/game_kit/assets/sounds/lever.mp3';

  /// 앱 시작 직후 미리 준비할 짧은 효과음입니다.
  ///
  /// 준비하지 않으면 첫 재생에서 에셋을 파일로 풀어내며 소리가 화면보다 늦게
  /// 납니다. 도장처럼 한 게임에 한 번만 나는 소리는 매번 그 지연을 겪으므로
  /// 반드시 여기에 넣습니다.
  ///
  /// [roulette]과 [timer]는 파일이 길고 전용 플레이어로 재생되므로 제외합니다.
  static const preloadTargets = [dealing, lever, stamp];

  /// 마감까지 5초 남았을 때 재생하는 초읽기 소리입니다.
  ///
  /// 파일이 그 5초 구간에 맞춰져 있습니다 — 재생 직후(50ms) 첫 초읽기가
  /// 울리고, 1초 간격으로 모두 **다섯 번**(끝 세 번은 더 급하게) 울린 뒤
  /// 마감 전에 끝납니다.
  /// 그래서 마감 5초 전에 그냥 틀기만 하면 화면의 남은 초와 맞습니다.
  /// 파일을 교체할 때도 이 규격(첫 틱 즉시 + 1초 간격 5회)을 지키세요.
  ///
  /// 턴이 시간 만료 전에 끝나면 소리도 멈춰야 하므로 [roulette]과 같은
  /// 정지 가능한 채널로 재생합니다. 직접 재생하지 말고 공용
  /// `CountdownTickCue`를 쓰세요.
  static const timer = 'packages/game_kit/assets/sounds/show_countdown.mp3';

  /// 벌칙 룰렛이 도는 동안 재생하는 긴 효과음입니다.
  ///
  /// 파일이 룰렛 회전(4초)보다 길어서, 재생만 하고 두면 연출이 끝난 뒤에도
  /// 소리가 남습니다. 반드시 정지 가능한 채널로 재생하세요.
  static const roulette = 'packages/game_kit/assets/sounds/roulette.mp3';

  // --- 새 디자인의 화면 소리 ---------------------------------------------------
  // 모두 직접 합성한 소리입니다(파일 이름 show_*.mp3).

  static const _show = 'packages/game_kit/assets/sounds/show_';

  static const tap = '${_show}tap.mp3';

  /// 다른 캐릭터를 누를 때입니다.
  static const pick = '${_show}pick.mp3';

  /// 자리를 맞바꿀 때입니다.
  static const swap = '${_show}swap.mp3';

  /// 언어·로그인·이름처럼 하나를 정했을 때입니다.
  static const select = '${_show}select.mp3';

  /// 게임이나 쪽을 넘길 때입니다.
  static const page = '${_show}page.mp3';
  static const open = '${_show}open.mp3';
  static const close = '${_show}close.mp3';
  static const start = '${_show}start.mp3';
  static const enter = '${_show}enter.mp3';
  static const leave = '${_show}leave.mp3';
  static const deny = '${_show}deny.mp3';
  static const statUp = '${_show}stat_up.mp3';
  static const unlock = '${_show}unlock.mp3';
  static const win = '${_show}win.mp3';
  static const lose = '${_show}lose.mp3';
  static const draw = '${_show}draw.mp3';

  static const turn = '${_show}turn.mp3';
  static const drum = '${_show}drum.mp3';
  static const whoosh = '${_show}whoosh.mp3';
  static const flip = '${_show}flip.mp3';
  static const shuffle = '${_show}shuffle.mp3';
  static const place = '${_show}place.mp3';
  static const call = '${_show}call.mp3';
  static const score = '${_show}score.mp3';
  static const low = '${_show}low.mp3';
  static const balloon = '${_show}balloon.mp3';
  static const slam = '${_show}slam.mp3';
  static const heart = '${_show}heart.mp3';
  static const cock = '${_show}cock.mp3';
  static const aim = '${_show}aim.mp3';
  static const lock = '${_show}lock.mp3';

  static const yut = <String>[
    '${_show}yut0.mp3',
    '${_show}yut1.mp3',
    '${_show}yut2.mp3',
    '${_show}yut3.mp3',
  ];
  static const step = '${_show}step.mp3';
  static const stack = '${_show}stack.mp3';
  static const goal = '${_show}goal.mp3';
  static const gong = '${_show}gong.mp3';
  static const again = '${_show}again.mp3';
  static const back = '${_show}back.mp3';

  static const notify = '${_show}notify.mp3';
  static const buy = '${_show}buy.mp3';
  static const reveal = '${_show}reveal.mp3';

  /// 로비에서 자리 배치로 펼쳐질 때입니다.
  static const seat = '${_show}seat.mp3';

  /// 방 코드나 결제 요청을 보낼 때입니다.
  static const send = '${_show}send.mp3';

  /// 결제할 사람을 뽑는 동안 이름이 하나씩 넘어갈 때입니다.
  static const spin = '${_show}spin.mp3';

  /// 결제할 사람이 뽑혔을 때와, 그 사람이 결제하지 않을 때입니다.
  static const picked = '${_show}picked.mp3';
  static const declined = '${_show}declined.mp3';
}

/// 이 아래에서 누르는 버튼(`MosiPressable`)에 짧은 소리를 붙입니다.
///
/// 새 로비처럼 소리가 정해진 화면만 감쌉니다. 감싸지 않은 화면은 조용합니다.
class MosiTapSound extends InheritedWidget {
  const MosiTapSound({
    super.key,
    this.asset = AppSounds.tap,
    required super.child,
  });

  final String? asset;

  static String? of(BuildContext context) =>
      context.getInheritedWidgetOfExactType<MosiTapSound>()?.asset;

  @override
  bool updateShouldNotify(MosiTapSound oldWidget) => false;
}
