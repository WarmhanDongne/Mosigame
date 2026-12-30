/// 윷놀이 두 게임의 소리 경로입니다. 배경음악을 뺀 소리는 모두 직접 합성했습니다.
///
/// 연못(전략 윷놀이)은 [_pond]에 있는 소리만 따로 쓰고, 나머지는 나무 윷판과 같습니다.
abstract final class YutSounds {
  static const _root = 'packages/game_yut/assets/games/yut/sounds';

  /// 윷놀이 태블릿 게임 중 반복 재생하는 배경음악입니다.
  static const background = '$_root/yut_background.m4a';

  static const _pond = {'gong', 'lock', 'pick', 'start', 'turn'};

  static String path(String name, {required bool pond}) =>
      '$_root/${pond && _pond.contains(name) ? 'pond_' : ''}$name.mp3';

  /// 태블릿에서 쓰는 소리 이름입니다.
  static const _names = [
    'whoosh',
    'yut0',
    'yut1',
    'yut2',
    'yut3',
    'drum',
    'start',
    'turn',
    'gong',
    'again',
    'back',
    'lock',
    'step',
    'stack',
    'place',
    'caught',
    'goal',
    'win',
  ];

  /// 첫 재생이 화면보다 늦지 않도록 게임 진입 때 미리 준비합니다.
  static List<String> preloadTargets({required bool pond}) => [
    for (final name in _names) path(name, pond: pond),
  ];
}
