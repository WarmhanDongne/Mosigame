import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:game_kit/firebase/firebase_backend.dart';
import 'package:project00/platform/home/collection/lobby_collection_controller.dart';
import 'package:project00/platform/home/collection/lobby_progress.dart';
import 'package:project00/platform/home/collection/lobby_settlement.dart';

/// 게임을 여는 순간의 기록과 나온 뒤의 기록을 비교해 정산할 내용을 만듭니다.
///
/// 기록은 서버(`recordGameResult`)만 씁니다. 여러 판을 이어서 했으면 처음과
/// 마지막을 비교하고, 승부가 나지 않은 채 나왔으면 [unchanged]로 지금 기록만
/// 보여 줍니다.
///
/// 서버 기록은 게임이 끝난 뒤에 따로 도착하므로, 나온 뒤에는 문서가 바뀌기를
/// [waitLimit]까지 기다립니다. 더 기다릴 필요가 없으면 [cancel]을 부릅니다.
class PlaySettlementWatcher {
  PlaySettlementWatcher({
    required String uid,
    Future<Map<String, dynamic>?> Function()? read,
    Stream<Map<String, dynamic>?> Function()? watch,
    this.waitLimit = const Duration(seconds: 30),
  }) : _read = read ?? (() => _readUser(uid)),
       _watch = watch ?? (() => _watchUser(uid)) {
    _before = _safeRead();
  }

  final Future<Map<String, dynamic>?> Function() _read;
  final Stream<Map<String, dynamic>?> Function() _watch;

  /// 게임에서 나온 뒤 서버 기록을 기다리는 가장 긴 시간입니다.
  final Duration waitLimit;
  late final Future<Map<String, dynamic>?> _before;
  final Completer<PlaySettlement?> _result = Completer<PlaySettlement?>();
  StreamSubscription<Map<String, dynamic>?>? _subscription;
  Timer? _timer;

  static DocumentReference<Map<String, dynamic>> _user(String uid) =>
      FirebaseBackend.firestore.collection('users').doc(uid);

  static Future<Map<String, dynamic>?> _readUser(String uid) async =>
      (await _user(uid).get(const GetOptions(source: Source.server))).data();

  /// 기기에 남은 예전 값으로 정산하지 않도록 서버가 확인한 값만 봅니다.
  static Stream<Map<String, dynamic>?> _watchUser(String uid) => _user(uid)
      .snapshots(includeMetadataChanges: true)
      .where((snapshot) => !snapshot.metadata.isFromCache)
      .map((snapshot) => snapshot.data());

  Future<Map<String, dynamic>?> _safeRead() async {
    try {
      return await _read() ?? const <String, dynamic>{};
    } on Object {
      return null;
    }
  }

  /// 이번 판이 반영되기 전의 기록입니다. 읽지 못했으면 null입니다.
  Future<PlaySettlement?> unchanged(
    String gameName,
    LobbyGameOutcome outcome,
  ) async {
    final before = await _before;
    if (before == null) return null;
    final collection = LobbyCollectionController.parse(before);
    final record = collection.record;
    return PlaySettlement(
      settlement: LobbySettlement(
        gameName: gameName,
        outcome: outcome,
        before: record,
        after: record,
        streakBefore: record.streak,
        streakAfter: record.streak,
      ),
      collection: collection,
    );
  }

  /// 게임에서 나온 뒤 한 번 부릅니다. 보여 줄 정산이 없으면 null입니다.
  Future<PlaySettlement?> finish(String gameName) async {
    final before = await _before;
    if (before == null) return null;
    if (!_result.isCompleted) {
      _timer = Timer(waitLimit, cancel);
      _subscription = _watch().listen(
        (after) {
          final settlement = after == null
              ? null
              : compare(before, after, gameName);
          if (settlement != null) _complete(settlement);
        },
        onError: (Object _) => cancel(),
        onDone: cancel,
      );
    }
    return _result.future;
  }

  /// 다음 게임이 열리거나 방을 나가 정산을 보여 줄 수 없을 때 부릅니다.
  void cancel() => _complete(null);

  void _complete(PlaySettlement? settlement) {
    if (_result.isCompleted) return;
    _timer?.cancel();
    unawaited(_subscription?.cancel());
    _result.complete(settlement);
  }

  @visibleForTesting
  static PlaySettlement? compare(
    Map<String, dynamic> before,
    Map<String, dynamic> after,
    String gameName,
  ) {
    final last = after['lastPlay'];
    if (last is! Map || last['gameInstanceId'] == null) return null;
    final previous = before['lastPlay'];
    if (previous is Map &&
        previous['gameInstanceId'] == last['gameInstanceId']) {
      return null;
    }
    final from = LobbyPlayRecord.fromMap(before['playStats']);
    final collection = LobbyCollectionController.parse(after);
    return PlaySettlement(
      settlement: LobbySettlement(
        gameName: gameName,
        outcome: switch (last['outcome']) {
          'win' => LobbyGameOutcome.win,
          'draw' => LobbyGameOutcome.draw,
          _ => LobbyGameOutcome.lose,
        },
        before: from,
        after: collection.record,
        streakBefore: from.streak,
        streakAfter: collection.record.streak,
      ),
      collection: collection,
    );
  }
}

@immutable
class PlaySettlement {
  const PlaySettlement({required this.settlement, required this.collection});

  final LobbySettlement settlement;
  final LobbyCollection collection;
}
