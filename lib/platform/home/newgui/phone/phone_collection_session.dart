import 'dart:async';

import 'package:flutter/material.dart';
import 'package:project00/platform/auth/services/auth_service.dart';
import 'package:project00/platform/home/collection/firebase_lobby_collection_gateway.dart';
import 'package:project00/platform/home/collection/lobby_collection_controller.dart';
import 'package:project00/platform/home/collection/lobby_collection_gateway.dart';
import 'package:project00/platform/home/collection/lobby_progress.dart';
import 'package:project00/platform/home/gamelist/provider/game_list_provider.dart';
import 'package:project00/platform/home/newgui/common/lobby_models.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_challenge_sheet.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_store_sheet.dart';
import 'package:project00/platform/home/newgui/phone/phone_room_wait_connector.dart';
import 'package:project00/platform/profile/providers/profile_update_controller.dart';

/// 휴대폰의 도전과제·상점을 실제 기록·게임 목록에 연결합니다.
///
/// 홈과 방 안 대기 화면이 같은 시트를 쓰도록 여는 방법을 한곳에 둡니다.
class PhoneCollectionSession {
  PhoneCollectionSession({
    this._gateway = const FirebaseLobbyCollectionGateway(),
    this._authService,
  });

  final LobbyCollectionGateway _gateway;
  final FirebaseAuthService? _authService;

  final LobbyCollectionController collection = LobbyCollectionController();
  final ValueNotifier<List<LobbyGameView>> _games =
      ValueNotifier<List<LobbyGameView>>(const <LobbyGameView>[]);
  GameProvider? _store;
  Locale _locale = const Locale('ko');
  bool _disposed = false;

  Future<void> openChallenges(
    BuildContext context, {
    required String? uid,
    required String nickname,
    ValueChanged<String>? onUsed,
  }) {
    unawaited(collection.refresh(uid));
    return showPhoneChallengeSheet(
      context: context,
      collection: collection,
      characterId: ProfileUpdateController.instance.characterIdFor(uid),
      onClaim: (challenge) => _changed(uid, _gateway.claim(challenge)),
      onUse: (id) => _use(uid, nickname, id, onUsed),
    );
  }

  Future<void> openStore(
    BuildContext context, {
    required String? uid,
    required String nickname,
    ValueChanged<String>? onUsed,
  }) {
    unawaited(collection.refresh(uid));
    _locale = Localizations.maybeLocaleOf(context) ?? _locale;
    _loadGames();
    return showPhoneStoreSheet(
      context: context,
      collection: collection,
      games: _games,
      characterId: ProfileUpdateController.instance.characterIdFor(uid),
      onBuyCharacter: (id) => _changed(uid, _gateway.buyCharacter(id)),
      onBuyGame: (game) async {
        final result = await _gateway.buyGame(game.id);
        if (result == LobbyCollectionResult.done) _loadGames();
        return result;
      },
      onUse: (id) => _use(uid, nickname, id, onUsed),
    );
  }

  /// 서버가 저장했다고 하면 모은 캐릭터를 다시 읽은 뒤 결과를 돌려줍니다.
  Future<LobbyCollectionResult> _changed(
    String? uid,
    Future<LobbyCollectionResult> request,
  ) async {
    final result = await request;
    if (result == LobbyCollectionResult.done) await collection.refresh(uid);
    return result;
  }

  /// 상점을 처음 열 때 진열 목록을 읽고, 다시 열 때 새로 고칩니다.
  void _loadGames() {
    try {
      final store = _store ??= GameProvider(scope: GameListScope.store)
        ..addListener(_onGames);
      _onGames();
      unawaited(store.fetchGames());
    } on Object {
      // Firebase가 없는 Preview·테스트에서는 캐릭터만 보여 줍니다.
    }
  }

  void _onGames() {
    final store = _store;
    if (_disposed || store == null) return;
    _games.value = <LobbyGameView>[
      for (final game in store.games)
        phoneLobbyGame(game, _locale, owned: game.isAccessible),
    ];
  }

  /// 프로필 캐릭터를 바꿉니다. 방 안이면 저장과 함께 방의 내 모습도 바뀝니다.
  void _use(
    String? uid,
    String nickname,
    String characterId,
    ValueChanged<String>? onUsed,
  ) {
    onUsed?.call(characterId);
    if (uid == null || uid.isEmpty) return;
    unawaited(
      ProfileUpdateController.instance
          .save(
            PendingProfileUpdate(
              ownerUid: uid,
              nickname: nickname,
              nicknameChanged: false,
              profileCharacterId: characterId,
            ),
            service: _authService ?? FirebaseAuthService(),
          )
          // 실패하면 ProfileUpdateController가 다시 시도합니다.
          .catchError((Object _) {}),
    );
  }

  void dispose() {
    _disposed = true;
    _store
      ?..removeListener(_onGames)
      ..dispose();
    collection.dispose();
    _games.dispose();
  }
}
