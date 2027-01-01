import 'package:flutter_test/flutter_test.dart';
import 'package:project00/platform/home/gamelist/models/game_info.dart';
import 'package:project00/platform/home/newgui/common/lobby_models.dart';
import 'package:project00/platform/home/newgui/common/lobby_start_state.dart';

void main() {
  test('인원이 정해진 게임은 숫자 하나로, 아니면 범위로 보여 준다', () {
    String range(int min, int max) => GameInfo.fromJson({
      'id': 'game',
      'minPlayers': min,
      'maxPlayers': max,
    }).playerRange;

    expect(range(2, 2), '2');
    expect(range(4, 4), '4');
    expect(range(2, 6), '2–6');
  });

  test('숫자 하나인 인원 표기도 최소와 최대 인원으로 읽는다', () {
    const game = LobbyGameView(
      id: 'eleven',
      name: '일레븐',
      players: '2',
      playTime: 10,
    );
    final short = LobbyStartState.forGame(game, 1);
    expect((short.minPlayers, short.maxPlayers), (2, 2));
    expect(short.needed, 1);
    expect(LobbyStartState.forGame(game, 3).extra, 1);
  });
}
