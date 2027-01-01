import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:project00/platform/home/gamelist/provider/game_list_provider.dart';
import 'package:project00/platform/home/room/providers/room_provider.dart';

/// 태블릿 로비가 지금 갖추지 못한 것입니다.
enum TabletLobbyTrouble {
  none,

  /// 방을 만들지 못해 휴대폰이 들어올 수 없습니다.
  room,

  /// 게임 목록을 읽지 못했습니다.
  games,
}

/// 로비에 필요한 방과 게임 목록이 빠지면 스스로 다시 받아 옵니다.
///
/// 서버가 늦거나 인터넷이 끊겨 한 번 실패해도 빈 로비에 멈춰 있지 않게, 간격을
/// 늘려 가며 될 때까지 다시 합니다. 화면은 [trouble]로 안내를 띄웁니다.
class TabletLobbyKeeper extends ChangeNotifier {
  TabletLobbyKeeper({
    required this.rooms,
    required this.games,
    required this.store,
  });

  final RoomProvider rooms;
  final GameProvider games;
  final GameProvider store;

  static const List<Duration> delays = <Duration>[
    Duration(seconds: 2),
    Duration(seconds: 4),
    Duration(seconds: 8),
    Duration(seconds: 15),
    Duration(seconds: 30),
  ];

  Timer? _timer;
  int _attempt = 0;
  bool _started = false;
  bool _working = false;
  bool _disposed = false;
  TabletLobbyTrouble _trouble = TabletLobbyTrouble.none;

  /// 화면에 알릴 문제입니다. 처음 한 번은 조용히 다시 해 보고, 그래도 안 되면
  /// 알립니다.
  TabletLobbyTrouble get trouble =>
      _attempt > 0 ? _trouble : TabletLobbyTrouble.none;

  /// 지금 다시 받아 오는 중인지입니다.
  bool get retrying => _working;

  /// 이전 방 확인이 끝난 뒤 부릅니다. 여러 번 불러도 한 번만 시작합니다.
  void start() {
    if (_started || _disposed) return;
    _started = true;
    for (final source in <Listenable>[rooms, games, store]) {
      source.addListener(_check);
    }
    // 상점은 방과 따로 읽습니다. 방이 없을 때는 누구나 하는 게임을 보여 줍니다.
    unawaited(store.fetchGames());
    unawaited(games.fetchGames());
    _check();
  }

  TabletLobbyTrouble _find() {
    if (rooms.roomCode == null) return TabletLobbyTrouble.room;
    if (rooms.groupGamesLoadStatus == RoomDataLoadStatus.failure) {
      return TabletLobbyTrouble.games;
    }
    return TabletLobbyTrouble.none;
  }

  bool get _storeMissing =>
      store.errorMessage != null || games.errorMessage != null;

  void _check() {
    if (_disposed || _working) return;
    final next = _find();
    final changed = next != _trouble;
    _trouble = next;
    if (next == TabletLobbyTrouble.none && !_storeMissing) {
      _timer?.cancel();
      _timer = null;
      final wasShown = _attempt > 0;
      _attempt = 0;
      if (wasShown) notifyListeners();
      return;
    }
    if (_timer == null && !_busy) {
      _timer = Timer(delays[_attempt.clamp(0, delays.length - 1)], _retry);
    }
    if (changed) notifyListeners();
  }

  /// 이미 만들거나 읽는 중이면 끝난 뒤 다시 봅니다.
  bool get _busy =>
      (rooms.roomCode == null && rooms.isLoading) ||
      rooms.groupGamesLoadStatus == RoomDataLoadStatus.loading;

  /// 기다리지 않고 바로 다시 합니다(안내를 눌렀을 때).
  Future<void> retryNow() => _retry();

  Future<void> _retry() async {
    _timer?.cancel();
    _timer = null;
    if (_disposed || _working) return;
    _working = true;
    notifyListeners();
    try {
      switch (_find()) {
        case TabletLobbyTrouble.room:
          await rooms.createRoom();
        case TabletLobbyTrouble.games:
          await rooms.retryGroupGames();
        case TabletLobbyTrouble.none:
          break;
      }
      if (_disposed) return;
      if (store.errorMessage != null) await store.fetchGames();
      if (_disposed) return;
      if (games.errorMessage != null) await games.fetchGames();
    } on Object catch (error) {
      debugPrint('태블릿 로비를 다시 준비하지 못했습니다: $error');
    } finally {
      _working = false;
      _attempt++;
      if (!_disposed) {
        notifyListeners();
        _check();
      }
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    if (_started) {
      for (final source in <Listenable>[rooms, games, store]) {
        source.removeListener(_check);
      }
    }
    super.dispose();
  }
}
