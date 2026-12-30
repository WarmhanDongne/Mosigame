import 'dart:async';

import 'package:game_kit/core/time/server_clock.dart';
import 'package:project00/platform/home/collection/lobby_birthday.dart';
import 'package:project00/platform/home/gamelist/service/game_list_service.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_my_games_sheet.dart';
import 'package:project00/platform/home/newgui/phone/phone_birthday_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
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
    LobbyCollectionController? collection,
  }) : collection = collection ?? LobbyCollectionController();

  final LobbyCollectionGateway _gateway;
  final FirebaseAuthService? _authService;

  final LobbyCollectionController collection;
  final ValueNotifier<List<LobbyGameView>> games =
      ValueNotifier<List<LobbyGameView>>(const <LobbyGameView>[]);
  GameProvider? _store;
  Timer? _gamesRetry;
  int _gamesAttempt = 0;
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
      onClaim: _claim,
      onUse: (id) => _use(uid, nickname, id, onUsed),
    );
  }

  Future<void> openStore(
    BuildContext context, {
    required String? uid,
    required String nickname,
    ValueChanged<String>? onUsed,
    String? gameId,
  }) {
    unawaited(collection.refresh(uid));
    loadGames(Localizations.maybeLocaleOf(context));
    return showPhoneStoreSheet(
      context: context,
      collection: collection,
      games: games,
      characterId: ProfileUpdateController.instance.characterIdFor(uid),
      onBuyCharacter: (id) => _changed(uid, _gateway.buyCharacter(id), id),
      onBuyGame: (game) async {
        final result = await _gateway.buyGame(game.id);
        if (result == LobbyCollectionResult.done) loadGames();
        return result;
      },
      onUse: (id) => _use(uid, nickname, id, onUsed),
      gameId: gameId,
    );
  }

  /// 내가 할 수 있는 게임을 모아 보여 줍니다. 없는 게임을 누르면 상점을 엽니다.
  Future<void> openMyGames(
    BuildContext context, {
    required String? uid,
    required String nickname,
    ValueChanged<String>? onUsed,
  }) {
    loadGames(Localizations.maybeLocaleOf(context));
    return showPhoneMyGamesSheet(
      context: context,
      collection: collection,
      games: games,
      onMore: (game) => unawaited(
        openStore(
          context,
          uid: uid,
          nickname: nickname,
          onUsed: onUsed,
          gameId: game.id,
        ),
      ),
    );
  }

  /// 생일을 서버에 저장합니다. 저장됐으면 화면 값도 바로 바꿉니다.
  Future<LobbyBirthdaySave> saveBirthday(LobbyBirthday? birthday) async {
    final result = await _gateway.saveBirthday(birthday);
    if (_disposed) return result;
    if (result != LobbyBirthdaySave.done) {
      // 저장은 됐는데 답만 늦었을 수 있습니다. 서버 값이 이미 같으면 성공입니다.
      await collection.reload();
      return !_disposed && collection.value.birthday == birthday
          ? LobbyBirthdaySave.done
          : result;
    }
    collection.showBirthday(birthday);
    return result;
  }

  bool _celebrating = false;

  /// 오늘이 생일이면 한 해에 한 번 축하하고 게임을 선물합니다.
  ///
  /// 선물은 서버가 먼저 저장하고 화면은 그 결과를 보여 줍니다. 서버에 닿지 못하면
  /// 조용히 넘어가고, 다음에 홈으로 돌아왔을 때 다시 물어봅니다.
  Future<void> celebrate(
    BuildContext context, {
    required String? uid,
    required bool guest,
    required String nickname,
    required String characterId,
  }) async {
    final now = DateTime.fromMillisecondsSinceEpoch(ServerClock.nowMillis());
    final birthday = collection.value.birthday;
    if (_celebrating || uid == null || !(birthday?.isToday(now) ?? false)) {
      return;
    }
    _celebrating = true;
    try {
      final preferences = await SharedPreferences.getInstance();
      final key = 'birthday.celebrated.$uid';
      final year = '${now.toUtc().add(const Duration(hours: 9)).year}';
      final seen = preferences.getString(key);
      // 게스트로 축하만 받은 사람이 그날 계정을 연결하면 선물을 줍니다.
      if (seen == year || (seen == '$year-guest' && guest)) return;
      final gift = await _gateway.claimBirthdayGift();
      if (gift == null || _disposed) return;
      final game = await _giftedGame(gift.gameId);
      if (_disposed || !context.mounted) return;
      await preferences.setString(
        key,
        gift.needsAccount ? '$year-guest' : year,
      );
      if (!context.mounted) return;
      await showPhoneBirthday(
        context,
        nickname: nickname,
        characterId: characterId,
        gift: gift,
        game: game,
      );
      if (_disposed) return;
      unawaited(collection.refresh(uid));
      loadGames();
    } on Object catch (error) {
      debugPrint('생일 축하를 보여 주지 못했습니다: $error');
    } finally {
      _celebrating = false;
    }
  }

  Future<LobbyGameView?> _giftedGame(String? gameId) async {
    if (gameId == null) return null;
    final game = await GameService().getGame(gameId);
    return game == null ? null : phoneLobbyGame(game, _locale, owned: true);
  }

  /// 서버에 보내는 중인 해금입니다(캐릭터 저장 ID별).
  final Map<String, Future<LobbyCollectionResult>> _claims =
      <String, Future<LobbyCollectionResult>>{};

  /// 화면에서는 바로 풀고 서버에는 뒤에서 저장합니다. 저장하지 못하면 되돌립니다.
  Future<LobbyCollectionResult> _claim(LobbyChallenge challenge) {
    final id = challenge.characterId;
    return _claims[id] ??= _saveClaim(
      challenge,
    ).whenComplete(() => unawaited(_claims.remove(id)));
  }

  Future<LobbyCollectionResult> _saveClaim(LobbyChallenge challenge) async {
    collection.showUnlocked(challenge.characterId);
    final result = await _gateway.claim(challenge);
    if (result == LobbyCollectionResult.done) return result;
    return await collection.confirmUnlocked(challenge.characterId)
        ? LobbyCollectionResult.done
        : result;
  }

  /// 서버가 저장했다고 하면 모은 캐릭터를 다시 읽은 뒤 결과를 돌려줍니다.
  ///
  /// 답이 끊겼을 때도 다시 읽어, 서버가 이미 준 캐릭터면 받은 것으로 봅니다.
  Future<LobbyCollectionResult> _changed(
    String? uid,
    Future<LobbyCollectionResult> request,
    String characterId,
  ) async {
    final result = await request;
    if (result == LobbyCollectionResult.unavailable) return result;
    await collection.refresh(uid);
    final mine = collection.value;
    return mine.unlocked.contains(characterId) ||
            mine.owned.contains(characterId)
        ? LobbyCollectionResult.done
        : result;
  }

  /// 상점을 처음 열 때 진열 목록을 읽고, 다시 열 때 새로 고칩니다.
  void loadGames([Locale? locale]) {
    _locale = locale ?? _locale;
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
    games.value = <LobbyGameView>[
      for (final game in store.games)
        phoneLobbyGame(game, _locale, owned: game.isAccessible),
    ];
    _retryGames(store);
  }

  /// 목록을 못 읽었으면 1·2·4·8초, 그 뒤로는 15초마다 다시 읽습니다. 시트를 닫고
  /// 다시 열지 않아도 연결되면 저절로 채워집니다.
  void _retryGames(GameProvider store) {
    if (store.isLoading) return;
    if (store.errorMessage == null) {
      _gamesAttempt = 0;
      _gamesRetry?.cancel();
      _gamesRetry = null;
      return;
    }
    if (_gamesRetry != null) return;
    final wait = _gamesAttempt >= 4 ? 15 : 1 << _gamesAttempt;
    _gamesAttempt++;
    _gamesRetry = Timer(Duration(seconds: wait), () {
      _gamesRetry = null;
      if (!_disposed) unawaited(store.fetchGames());
    });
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
    final claim = _claims[characterId];
    if (claim != null) {
      // 서버는 풀린 캐릭터만 받으므로 해금이 저장된 뒤에 프로필을 보냅니다.
      unawaited(
        claim.then((result) {
          if (result == LobbyCollectionResult.done) {
            _saveUsed(uid, nickname, characterId, onUsed);
          } else if (!_disposed) {
            onUsed?.call(ProfileUpdateController.instance.characterIdFor(uid));
          }
        }),
      );
      return;
    }
    _saveUsed(uid, nickname, characterId, onUsed);
  }

  void _saveUsed(
    String uid,
    String nickname,
    String characterId,
    ValueChanged<String>? onUsed,
  ) {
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
          // 끊긴 것이면 ProfileUpdateController가 다시 보냅니다. 서버가 거절했으면
          // 원래 캐릭터로 되돌립니다.
          .catchError((Object error) {
            final updates = ProfileUpdateController.instance;
            if (_disposed || updates.shouldAutoRetry(error)) return;
            onUsed?.call(updates.characterIdFor(uid));
          }),
    );
  }

  void dispose() {
    _disposed = true;
    _gamesRetry?.cancel();
    _store
      ?..removeListener(_onGames)
      ..dispose();
    collection.dispose();
    games.dispose();
  }
}
