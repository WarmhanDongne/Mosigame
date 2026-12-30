// [game_play_values.dart] 는 서버 상태(RTDB 값)를 안전하게 읽는 도구를 모은 파일이다.
//
// RTDB는 빈 배열과 null을 지우고, 숫자 열쇠의 표를 배열로 바꿔 보내므로 모든 값을
// 여기 있는 함수로 읽습니다.
import 'package:flutter/foundation.dart';

Map<String, dynamic> readMap(Object? value) => value is Map
    ? value.map((key, value) => MapEntry('$key', value))
    : const <String, dynamic>{};

List<T> readList<T>(Object? value) => [
  for (final item in value is Map ? value.values : value as List? ?? const [])
    if (item is T) item,
];

int readInt(Object? value, [int fallback = 0]) =>
    value is num ? value.toInt() : fallback;

Map<String, int> readCounts(Object? value) =>
    readMap(value).map((key, value) => MapEntry(key, readInt(value)));

/// 게임에 앉은 한 사람입니다.
@immutable
class GamePlayPlayer {
  const GamePlayPlayer({
    required this.uid,
    required this.nickname,
    required this.characterId,
    required this.seatIndex,
    this.alive = true,
  });

  static Map<String, GamePlayPlayer> readAll(Object? value) => {
    for (final entry in readMap(value).entries)
      entry.key: GamePlayPlayer.fromMap(entry.key, readMap(entry.value)),
  };

  factory GamePlayPlayer.fromMap(String uid, Map<String, dynamic> map) =>
      GamePlayPlayer(
        uid: uid,
        nickname: '${map['nickname'] ?? ''}',
        characterId: '${map['characterId'] ?? ''}',
        seatIndex: readInt(map['seatIndex']),
        alive: map['status'] != 'eliminated',
      );

  final String uid;
  final String nickname;
  final String characterId;
  final int seatIndex;
  final bool alive;

  static List<GamePlayPlayer> seated(Iterable<GamePlayPlayer> players) =>
      players.toList()..sort((a, b) => a.seatIndex.compareTo(b.seatIndex));
}

/// 제한 시간이 있는 단계의 남은 시간입니다.
///
/// 서버는 태블릿 연출이 끝날 때까지의 시간을 마감에 더해 보냅니다. 그래서 남은 시간이
/// 제한 시간보다 길면 아직 연출 중이고, 그동안은 조작을 열지 않습니다.
@immutable
class GamePlayDeadline {
  const GamePlayDeadline(this.at, this.limit);

  /// 마감 시각(서버 기준 ms)입니다. 0이면 마감이 없습니다.
  final int at;
  final Duration limit;

  /// 조작이 열리는 시각입니다.
  int get opensAt => at <= 0 ? 0 : at - limit.inMilliseconds;
  bool isOpen(int now) => at <= 0 || now >= opensAt;

  @override
  bool operator ==(Object other) =>
      other is GamePlayDeadline && at == other.at && limit == other.limit;
  @override
  int get hashCode => Object.hash(at, limit);
}
