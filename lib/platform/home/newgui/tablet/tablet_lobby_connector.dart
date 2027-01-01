import 'dart:async';

import 'package:game_kit/mosi_ui/mosi_alert.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:game_kit/core/constants/room_character.dart';
import 'package:game_kit/localization/game_locale.dart';
import 'package:project00/platform/home/collection/lobby_collection_gateway.dart';
import 'package:project00/platform/home/gamelist/models/game_info.dart';
import 'package:project00/platform/home/gamelist/provider/game_list_provider.dart';
import 'package:project00/platform/home/room/services/room_view_service.dart';
import 'package:project00/platform/home/newgui/common/lobby_models.dart';
import 'package:project00/platform/home/newgui/common/lobby_sphere.dart';
import 'package:project00/platform/home/newgui/tablet/tablet_lobby_prototype.dart';
import 'package:project00/platform/home/room/models/room_player.dart';
import 'package:project00/platform/home/room/providers/room_provider.dart';
import 'package:project00/platform/home/tablet/tablet_player_limits.dart';
import 'package:project00/platform/localization/locale_settings.dart';

/// 시안 로비를 실제 방·게임 데이터에 연결합니다.
///
/// 화면 그리기는 [TabletLobbyPrototype]이 모두 맡고, 이 위젯은 provider의
/// 값을 화면이 아는 모양([LobbyGameView], [LobbyPlayerView])으로 바꿔 줍니다.
class NewGuiTabletLobby extends StatelessWidget {
  const NewGuiTabletLobby({
    super.key,
    required this.gameProvider,
    required this.roomProvider,
    required this.selectedGameId,
    required this.onSelect,
    required this.onStart,
    this.onOpenTutorial,
    this.storeProvider,
    this.starting = false,
    this.startFromBoot = false,
    this.openStoreRequests,
    this.seating,
    this.collectionGateway = const DisabledLobbyCollectionGateway(),
    this.onViewGame,
  });

  /// 태블릿이 보고 있는 게임이 바뀔 때마다 휴대폰에 알립니다.
  final ValueChanged<RoomGameView>? onViewGame;

  final GameProvider gameProvider;
  final RoomProvider roomProvider;

  /// 상점 목록을 따로 읽는 provider입니다.
  final GameProvider? storeProvider;
  final String? selectedGameId;
  final ValueChanged<GameInfo> onSelect;
  final ValueChanged<GameInfo> onStart;

  /// 고른 게임의 전체 설명을 방의 모든 휴대폰과 함께 엽니다.
  final ValueChanged<GameInfo>? onOpenTutorial;
  final bool starting;
  final bool startFromBoot;

  /// 값이 바뀔 때마다 로비가 상점을 엽니다(공지의 '상점으로').
  final ValueListenable<int>? openStoreRequests;

  /// 자리 배치·게임이 로비 위에 떠 있는지입니다. 켜지면 고른 게임이 가운데로
  /// 굴러 오고, 꺼지면 로비로 돌아옵니다.
  final ValueListenable<bool>? seating;

  /// 휴대폰으로 결제를 부탁하는 경계입니다. 결제가 연결되기 전에는 준비 중만
  /// 알립니다.
  final LobbyCollectionGateway collectionGateway;

  @override
  Widget build(BuildContext context) {
    final store = storeProvider;
    return ListenableBuilder(
      listenable: Listenable.merge(<Listenable?>[
        gameProvider,
        roomProvider,
        store,
      ]),
      builder: (context, _) {
        final locale =
            Localizations.maybeLocaleOf(context) ?? const Locale('ko');
        final settings = LocaleSettingsScope.maybeOf(context);
        final games = _lobbyGames();
        final views = <LobbyGameView>[
          for (final game in games) _toView(game, locale),
        ];
        final storeViews = <LobbyGameView>[
          for (final game in _storeGames()) _toView(game, locale),
        ];
        return TabletLobbyPrototype(
          games: views,
          storeGames: storeViews,
          players: <LobbyPlayerView>[
            for (final player in roomProvider.players) _toPlayer(player),
          ],
          // 시작 검사와 같이, 들어와 있는 참가자만 셉니다(관전자·나간 사람 제외).
          playerCount: roomProvider.players
              .where((player) => player.isActive && player.isPlayer)
              .length,
          roomCode: roomProvider.roomCode ?? '',
          selectedGameId: selectedGameId,
          languageCode: settings?.language.name,
          starting: starting,
          startFromBoot: startFromBoot,
          openStoreRequests: openStoreRequests,
          seating: seating,
          onViewGame: onViewGame,
          onSelectGame: (view) {
            // 고르기는 목록을 다시 읽는 중에도 됩니다. 시작할 때 서버가 다시
            // 확인합니다.
            final game = _find(_lobbyGames(), view.id);
            if (game == null) return;
            onSelect(game);
            if (roomProvider.roomCode != null) {
              unawaited(roomProvider.selectGame(game.id));
            }
          },
          onStartGame: (view) => unawaited(_start(view.id)),
          onOpenTutorial: onOpenTutorial == null
              ? null
              : (view) {
                  final game = _find(_actionGames, view.id);
                  if (game != null) onOpenTutorial!(game);
                },
          onRequestPayment: (game, payer) => collectionGateway.requestPayment(
            gameId: game.id,
            payerUid: payer.id,
          ),
          onCreateRoom: () => unawaited(roomProvider.createRoom()),
          onRemovePlayer: (player) =>
              unawaited(_remove(MosiAlert.maybeOf(context), player)),
          onLanguage: (option) => unawaited(
            settings?.save(option.language, settings.region) ??
                Future<bool>.value(false),
          ),
        );
      },
    );
  }

  /// 내보내지 못했으면 알립니다. 알리지 않으면 눌러도 아무 일이 없는 것처럼
  /// 보입니다.
  Future<void> _remove(MosiAlert? alert, LobbyPlayerView player) async {
    if (await roomProvider.removePlayer(player.id)) return;
    final message = roomProvider.errorMessage;
    if (message == null) return;
    alert?.showMessage(message.localized, kind: MosiAlertKind.failed);
  }

  /// 방이 있으면 참가자들이 가진 게임을, 없으면 누구나 하는 게임을 보여 줍니다.
  List<GameInfo> _lobbyGames() {
    final source = roomProvider.roomCode != null
        ? roomProvider.displayedGroupGames
        : gameProvider.games;
    final seen = <String>{};
    return source.where((game) => seen.add(game.id)).toList(growable: false);
  }

  /// 사람이 막 들어와 목록을 다시 읽는 중이면 끝날 때까지 기다렸다가 시작합니다.
  Future<void> _start(String id) async {
    final room = roomProvider.roomCode;
    final started = DateTime.now();
    while (roomProvider.groupGamesLoadStatus == RoomDataLoadStatus.loading &&
        roomProvider.roomCode == room &&
        DateTime.now().difference(started) < const Duration(seconds: 12)) {
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
    if (roomProvider.roomCode != room) return;
    final game = _find(_actionGames, id);
    if (game != null) onStart(game);
  }

  List<GameInfo> get _actionGames => roomProvider.roomCode == null
      ? gameProvider.games
      : roomProvider.groupGames;

  List<GameInfo> _storeGames() {
    final source = storeProvider?.games ?? const <GameInfo>[];
    final visible = source.where((game) => game.storeVisible).toList();
    // 구에는 정해진 칸만큼만 놓입니다. 아직 없는 게임을 먼저 진열하고, 남는
    // 칸에 가진 게임을 '보유 중'으로 둡니다.
    return <GameInfo>[
      ...visible.where((game) => !_isOwned(game)),
      ...visible.where(_isOwned),
    ].take(LobbySphereGeometry.storeAngles.length).toList(growable: false);
  }

  /// 무료이거나 방 참가자 중 누군가 가진 게임인지입니다.
  bool _isOwned(GameInfo game) =>
      game.isAccessible ||
      (roomProvider.roomCode != null &&
          _find(roomProvider.displayedGroupGames, game.id) != null);

  GameInfo? _find(List<GameInfo> games, String id) {
    for (final game in games) {
      if (game.id == id) return game;
    }
    return null;
  }

  LobbyGameView _toView(GameInfo game, Locale locale) {
    final limits = tabletPlayerLimits(game, roomProvider.gameCatalog);
    return LobbyGameView(
      id: game.id,
      name: game.localizedName(locale),
      players: '${game.minPlayers}–${game.maxPlayers}',
      playTime: game.playTime,
      description: game.effectiveTabletDescriptionFor(locale),
      imageUrl: game.imageUrl,
      owned: _isOwned(game),
      minPlayers: limits.min,
      maxPlayers: limits.max,
      supportedCounts: limits.counts,
      hasTutorial: roomProvider.gameCatalog.find(game.id)?.tutorial != null,
    );
  }

  LobbyPlayerView _toPlayer(RoomPlayer player) {
    final character = roomCharacterById(player.characterId);
    return LobbyPlayerView(
      id: player.uid,
      name: player.nickname,
      characterAsset: character.assetPath,
      floatAsset: character.floatAssetPath,
      moodAsset: character.moodAssetPath,
      birthday: player.birthday,
      offline: !player.isConnected,
      left: !player.isActive,
    );
  }
}
