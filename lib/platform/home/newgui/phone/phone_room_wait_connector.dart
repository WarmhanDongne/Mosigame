import 'dart:async';

import 'package:flutter/services.dart';
import 'package:project00/platform/home/gamelist/service/game_list_service.dart';
import 'package:project00/platform/home/room/services/room_view_service.dart';
import 'package:flutter/material.dart';
import 'package:game_kit/core/constants/room_character.dart';
import 'package:game_kit/localization/game_locale.dart';
import 'package:project00/platform/home/gamelist/models/game_info.dart';
import 'package:project00/platform/home/newgui/common/lobby_canvas.dart';
import 'package:project00/platform/home/newgui/common/lobby_models.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_room_stage.dart';
import 'package:project00/platform/home/room/models/room_player.dart';
import 'package:project00/platform/home/room/providers/room_provider.dart';
import 'package:project00/platform/theme/lobby_prototype_style.dart';

/// 방에 들어온 휴대폰이 태블릿을 기다리는 화면입니다(시안의 대기 화면).
///
/// 태블릿이 게임을 고르기 전에는 고르는 중 안내를, 고른 뒤에는 그 게임의 표지와
/// 설명을 보여 줍니다. 자리 배치·게임 시작은 `NewGuiPhoneRoomSeat`가
/// 맡습니다.
class NewGuiPhoneRoomWait extends StatefulWidget {
  const NewGuiPhoneRoomWait({
    super.key,
    required this.provider,
    required this.myUid,
    required this.onLeave,
    this.views,
  });

  /// 테스트에서 태블릿이 보는 게임을 흘려 넣습니다.
  final RoomViewService? views;

  final RoomProvider provider;

  /// 이 휴대폰 사용자의 uid입니다. 참여자 목록에서 '(나)'를 붙입니다.
  final String? myUid;

  /// 나가기 버튼을 눌렀습니다. 버튼 위치를 함께 넘깁니다.
  final ValueChanged<Rect?> onLeave;

  @override
  State<NewGuiPhoneRoomWait> createState() => _NewGuiPhoneRoomWaitState();
}

class _NewGuiPhoneRoomWaitState extends State<NewGuiPhoneRoomWait> {
  late final RoomViewService _views = widget.views ?? RoomViewService();
  final GameService _games = GameService();

  /// 태블릿이 지금 보고 있는 게임과, 휴대폰에 띄운 설명입니다.
  StreamSubscription<RoomGameView?>? _viewWatch;
  String? _watchedRoom;
  RoomGameView? _view;
  GameInfo? _viewed;
  bool _guideOpen = false;

  /// 태블릿이 열어서 뜬 설명인지입니다. 태블릿이 닫으면 함께 닫습니다.
  bool _guideByTablet = false;

  /// 태블릿이 연 설명의 게임입니다. 태블릿이 다른 게임으로 넘어가는 사이에도 새
  /// 게임을 열 때까지 바꾸지 않습니다.
  String? _guideId;

  /// 창에 마지막으로 보여 준 게임입니다. 새 게임 정보를 읽는 동안 그대로 둡니다.
  GameInfo? _guideGame;
  Timer? _guideClose;

  /// 태블릿이 상점으로 가거나 방을 비운 뒤 창을 내리기까지 기다리는 시간입니다.
  static const Duration _guideCloseDelay = Duration(milliseconds: 900);

  /// 고른 게임이 바뀌어도 친구들이 다시 떨어지지 않게 화면을 이어 씁니다.
  final GlobalKey _stageKey = GlobalKey();

  RoomProvider get provider => widget.provider;

  @override
  void initState() {
    super.initState();
    _watchView();
  }

  void _watchView() {
    final room = provider.roomCode;
    if (room == null || room == _watchedRoom) return;
    _watchedRoom = room;
    unawaited(_viewWatch?.cancel());
    try {
      _viewWatch = _views.watch(room).listen(_onView, onError: (Object _) {});
    } on Object {
      // Firebase가 없는 Preview·테스트에서는 고른 게임만 보여 줍니다.
    }
  }

  void _onView(RoomGameView? next) {
    if (!mounted) return;
    final before = _view;
    final opened =
        next != null &&
        next.detail &&
        !(before?.detail == true && before?.gameId == next.gameId) &&
        // 직접 닫은 창은 태블릿이 게임을 바꿔도 다시 올리지 않습니다.
        !(before?.detail == true && !_guideOpen);
    // 아직 닫지 않은 창은 내리지 않고, 태블릿이 보는 게임으로 내용만 바꿉니다.
    final follows =
        _guideOpen &&
        _guideByTablet &&
        next != null &&
        (next.detail || !next.store);
    setState(() {
      _view = next;
      if (opened) {
        _guideClose?.cancel();
        if (!_guideOpen) {
          _guideGame = null;
          unawaited(HapticFeedback.mediumImpact());
        }
        _guideOpen = true;
        _guideByTablet = true;
        _guideId = next.gameId;
      } else if (follows) {
        _guideClose?.cancel();
        _guideId = next.gameId;
      }
    });
    if (!opened && !follows && _guideOpen && _guideByTablet) {
      _guideClose?.cancel();
      _guideClose = Timer(_guideCloseDelay, () {
        if (mounted && _guideByTablet) setState(() => _guideOpen = false);
      });
    }
    if (next != null && next.gameId != before?.gameId) {
      unawaited(_loadViewed(next.gameId));
    }
  }

  /// 상점의 게임처럼 방 목록에 없는 게임은 따로 읽습니다.
  Future<void> _loadViewed(String gameId) async {
    if (_find(gameId) != null) return;
    try {
      final game = await _games.getGame(gameId);
      if (mounted && _view?.gameId == gameId) setState(() => _viewed = game);
    } on Object {
      // 읽지 못하면 고른 게임을 그대로 보여 줍니다.
    }
  }

  GameInfo? _find(String gameId) {
    for (final game in <GameInfo?>[
      _viewed,
      provider.selectedGame,
      ...provider.groupGames,
    ]) {
      if (game?.id == gameId) return game;
    }
    return null;
  }

  /// 설명 창에 보여 줄 게임입니다.
  GameInfo? get _guided {
    final id = _guideId;
    final game = _guideByTablet && id != null ? _find(id) : _shownGame;
    return _guideGame = game ?? _guideGame;
  }

  /// 대기 화면에 보이는 게임입니다. 태블릿이 보는 게임이 먼저입니다.
  GameInfo? get _shownGame {
    final viewed = _view?.gameId, selected = provider.selectedGameId;
    return (viewed == null ? null : _find(viewed)) ??
        (selected == null ? null : _selectedGame(selected));
  }

  void _openGuide() => setState(() {
    _guideClose?.cancel();
    _guideGame = null;
    _guideOpen = true;
    _guideByTablet = false;
  });

  @override
  void didUpdateWidget(NewGuiPhoneRoomWait oldWidget) {
    super.didUpdateWidget(oldWidget);
    _watchView();
  }

  @override
  void dispose() {
    unawaited(_viewWatch?.cancel());
    _guideClose?.cancel();
    _views.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.maybeLocaleOf(context) ?? const Locale('ko');
    final players = provider.players
        .where((player) => player.isActive && player.isPlayer)
        .map((player) => phoneLobbyPlayer(player, widget.myUid))
        .toList(growable: false);
    final code = provider.roomCode ?? '';
    final selectedId = provider.selectedGameId;
    final hasSelection =
        selectedId != null && selectedId.isNotEmpty && !provider.isRoomFinished;
    final selected = hasSelection ? _selectedGame(selectedId) : null;
    // 태블릿이 넘겨 보는 게임을 바로 따라가고, 모르면 서버가 고른 게임을 씁니다.
    final viewedId = _view?.gameId;
    final viewed = viewedId == null || provider.isRoomFinished
        ? null
        : _find(viewedId);
    final shown = viewed ?? selected;
    final failed =
        shown == null &&
        hasSelection &&
        provider.selectedGameLoadStatus == RoomDataLoadStatus.failure;
    final guided = _guideOpen ? _guided : null;
    // 설명을 펼친 동안에는 그 게임의 표지를 함께 보여 줍니다.
    final game = guided ?? shown;
    return PhoneRoomSurface(
      child: KeyedSubtree(
        key: ValueKey<String>(switch (game) {
          final game? => 'phone-game-details-${game.id}',
          _ when failed => 'phone-game-error-$selectedId',
          _ when hasSelection => 'phone-game-loading-$selectedId',
          _ => 'phone-group-waiting',
        }),
        child: PhoneRoomStage(
          key: _stageKey,
          players: players,
          roomCode: code,
          phase: PhoneRoomPhase.wait,
          onLeave: widget.onLeave,
          game: game == null ? null : phoneLobbyGame(game, locale),
          emptyTitle: failed ? _loadFailed : null,
          onRetry: failed ? provider.retrySelectedGame : null,
          retryLabel: failed ? _retry : null,
          guideOpen: guided != null,
          onOpenGuide: _openGuide,
          onCloseGuide: () => setState(() => _guideOpen = false),
        ),
      ),
    );
  }

  /// 고른 게임 정보입니다. 따로 받은 값이 없으면 그룹 게임 목록에서 찾습니다.
  GameInfo? _selectedGame(String id) {
    final loaded = provider.selectedGame;
    if (loaded != null && loaded.id == id) return loaded;
    if (provider.selectedGameLoadStatus == RoomDataLoadStatus.failure) {
      return null;
    }
    for (final game in provider.groupGames) {
      if (game.id == id) return game;
    }
    return null;
  }

  static String get _loadFailed => GameLocale.select(
    ko: '게임 정보를 불러오지 못했어요',
    en: 'Could not load game details',
    zhHans: '无法加载游戏信息',
    zhHant: '無法載入遊戲資訊',
  );

  static String get _retry => GameLocale.select(
    ko: '다시 시도',
    en: 'Try again',
    zhHans: '重试',
    zhHant: '重試',
  );
}

/// 방 화면의 바탕입니다. 대기와 자리 배치가 함께 씁니다.
///
/// 대기실 route에는 Scaffold가 없으므로 글자 기본 모양을 받을 바탕을 깝니다.
class PhoneRoomSurface extends StatelessWidget {
  const PhoneRoomSurface({
    super.key,
    required this.child,
    this.landscape = false,
  });

  final Widget child;
  final bool landscape;

  @override
  Widget build(BuildContext context) => Material(
    type: MaterialType.transparency,
    child: LobbyCanvas(
      design: landscape
          ? LobbyProtoStyle.phoneCanvas.flipped
          : LobbyProtoStyle.phoneCanvas,
      builder: (context, _) => child,
    ),
  );
}

/// 서버의 게임 정보를 휴대폰 화면이 쓰는 모양으로 바꿉니다.
LobbyGameView phoneLobbyGame(
  GameInfo game,
  Locale locale, {
  bool owned = false,
}) => LobbyGameView(
  id: game.id,
  name: game.localizedName(locale),
  players: game.playerRange,
  playTime: game.playTime,
  description: game.localizedDescription(locale),
  imageUrl: game.imageUrl,
  owned: owned,
);

/// 방 참가자를 휴대폰 화면이 쓰는 모양으로 바꿉니다. 내 것이면 '(나)'가 붙습니다.
LobbyPlayerView phoneLobbyPlayer(RoomPlayer player, String? myUid) =>
    LobbyPlayerView(
      id: player.uid,
      name: player.nickname,
      characterAsset: roomCharacterById(player.characterId).assetPath,
      isMe: player.uid == myUid,
      offline: !player.isConnected,
      birthday: player.birthday,
      characterId: player.characterId,
      seat: player.seatIndex,
    );
