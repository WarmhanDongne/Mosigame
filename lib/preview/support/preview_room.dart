import 'package:game_kit/models/game_room_context.dart';
import 'package:game_kit/mosi_ui/mosi_game_art.dart';
import 'package:game_kit/sound/providers/sound_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 서버 없이 게임 메뉴와 시작 화면을 보기 위한 방입니다. 네 명이 있고 한 명은 끊겨 있습니다.
class PreviewRoom extends GameRoomContext {
  PreviewRoom({
    String gameId = 'russian_roulette',
    List<GameRoomPlayer>? people,
  }) : selectedGame = PreviewGameMetadata(gameId),
       _players = people ?? _defaults;

  static const _defaults = <GameRoomPlayer>[
    PreviewPlayer('p1', '지우', 'pawn', 0),
    PreviewPlayer('p2', '하준', 'yut', 1),
    PreviewPlayer('p3', '민서', 'chip', 2, isConnected: false),
    PreviewPlayer('p4', '서연', 'puzzle', 3),
  ];

  List<GameRoomPlayer> _players;

  @override
  final GameRoomMetadata selectedGame;
  @override
  String get roomCode => 'K7M2Q';
  @override
  List<GameRoomPlayer> get players => _players;
  @override
  bool get isLeaving => false;

  void setPlayers(List<GameRoomPlayer> players) {
    _players = players;
    notifyListeners();
  }

  @override
  Future<bool> removePlayer(String uid) async {
    await Future<void>.delayed(const Duration(milliseconds: 500));
    setPlayers([
      for (final player in _players)
        if (player.uid != uid) player,
    ]);
    return true;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class PreviewPlayer implements GameRoomPlayer {
  const PreviewPlayer(
    this.uid,
    this.nickname,
    this.characterId,
    this.seatIndex, {
    this.isConnected = true,
  });

  @override
  final String uid;
  @override
  final String nickname;
  @override
  final String characterId;
  @override
  final int seatIndex;
  @override
  final bool isConnected;
  @override
  String get role => 'player';
  @override
  String get status => 'active';
  @override
  bool get isPlayer => true;
  @override
  bool get isActive => true;
}

class PreviewGameMetadata implements GameRoomMetadata {
  const PreviewGameMetadata(this.id);

  @override
  final String id;
  @override
  String get name => MosiGameArt.of(id).koreanName;
  @override
  String get imageUrl => '';
  @override
  String get ruleVideoUrl => '';
}

class PreviewSoundProvider extends SoundProvider {
  PreviewSoundProvider() : super(preferences: _PreviewPreferences());
}

class _PreviewPreferences implements SharedPreferencesAsync {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
