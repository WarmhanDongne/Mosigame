import 'dart:async';

import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/foundation.dart';
import 'package:game_kit/firebase/services/realtime_database_service.dart';

/// 태블릿이 지금 보고 있는 게임입니다(`rooms/{code}/view`).
///
/// 고른 게임(`selectedGame`)과 달리 상점의 게임도 담고, 방 진행에는 쓰지 않습니다.
@immutable
class RoomGameView {
  const RoomGameView({
    required this.gameId,
    this.store = false,
    this.detail = false,
  });

  final String gameId;

  /// 상점에서 보고 있는지입니다.
  final bool store;

  /// 그 게임을 열어 자세히 보고 있는지입니다. 그때 휴대폰에 설명이 뜹니다.
  final bool detail;

  static RoomGameView? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final gameId = raw['gameId'];
    if (gameId is! String || gameId.isEmpty) return null;
    return RoomGameView(
      gameId: gameId,
      store: raw['store'] == true,
      detail: raw['detail'] == true,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is RoomGameView &&
      other.gameId == gameId &&
      other.store == store &&
      other.detail == detail;

  @override
  int get hashCode => Object.hash(gameId, store, detail);
}

/// 태블릿이 보는 게임을 휴대폰에 알립니다.
///
/// 넘겨 볼 때마다 보내므로 함수 호출 없이 RTDB에 바로 씁니다. 늦거나 실패해도 방
/// 진행에는 영향이 없어 오류를 알리지 않고, 다음에 넘길 때 다시 보냅니다.
class RoomViewService {
  RoomViewService({this._database});

  final FirebaseDatabase? _database;
  RoomGameView? _sent;
  String? _sentRoom;
  Timer? _timer;

  DatabaseReference _ref(String roomCode) =>
      (_database ?? RealtimeDatabaseService.instance).ref(
        'rooms/$roomCode/view',
      );

  /// 빠르게 넘기는 동안에는 멈춘 뒤 마지막 것만 보냅니다.
  void send(String roomCode, RoomGameView view) {
    if (roomCode.isEmpty || (_sentRoom == roomCode && _sent == view)) return;
    _timer?.cancel();
    _timer = Timer(const Duration(milliseconds: 250), () async {
      _sentRoom = roomCode;
      _sent = view;
      try {
        await _ref(roomCode).set(<String, Object>{
          'gameId': view.gameId,
          'store': view.store,
          'detail': view.detail,
          'updatedAt': ServerValue.timestamp,
        });
      } on Object catch (error) {
        if (_sent == view) _sent = null;
        debugPrint('보는 게임 전송 실패: $error');
      }
    });
  }

  Stream<RoomGameView?> watch(String roomCode) => _ref(
    roomCode,
  ).onValue.map((event) => RoomGameView.fromJson(event.snapshot.value));

  void dispose() => _timer?.cancel();
}
