import 'dart:async';

import 'package:flutter/services.dart';
import 'package:project00/platform/home/gamelist/service/game_list_service.dart';
import 'package:project00/platform/home/newgui/common/lobby_modal.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_game_guide_sheet.dart';
import 'package:project00/platform/home/room/services/room_view_service.dart';
import 'package:flutter/material.dart';
import 'package:game_kit/core/constants/room_character.dart';
import 'package:game_kit/localization/game_locale.dart';
import 'package:game_kit/mosi_ui/mosi_text.dart';
import 'package:project00/platform/home/collection/lobby_progress.dart';
import 'package:project00/platform/home/gamelist/models/game_info.dart';
import 'package:project00/platform/home/newgui/common/lobby_brand.dart';
import 'package:project00/platform/home/newgui/common/lobby_canvas.dart';
import 'package:project00/platform/home/newgui/common/lobby_collection_parts.dart';
import 'package:project00/platform/home/newgui/common/lobby_collection_strings.dart';
import 'package:project00/platform/home/newgui/common/lobby_controls.dart';
import 'package:project00/platform/home/newgui/common/lobby_models.dart';
import 'package:project00/platform/home/newgui/common/lobby_strings.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_room_steps.dart';
import 'package:project00/platform/home/newgui/phone/phone_collection_session.dart';
import 'package:project00/platform/home/room/models/room_player.dart';
import 'package:project00/platform/home/room/providers/room_provider.dart';
import 'package:project00/platform/theme/lobby_prototype_style.dart';
import 'package:project00/platform/theme/lobby_motion_tokens.dart';

/// 방에 들어온 휴대폰이 태블릿을 기다리는 화면입니다(시안의 대기 화면).
///
/// 태블릿이 게임을 고르기 전에는 고르는 중 안내를, 고른 뒤에는 그 게임의
/// 표지·인원·시간을 보여 줍니다. 자리 배치·게임 시작은 `NewGuiPhoneRoomSeat`가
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

  /// 화면이 바뀔 때 엇갈려 사라지고 나타나는 시간입니다(시안 값).
  static const Duration _swap = LobbyMotion.swap;

  @override
  State<NewGuiPhoneRoomWait> createState() => _NewGuiPhoneRoomWaitState();
}

class _NewGuiPhoneRoomWaitState extends State<NewGuiPhoneRoomWait> {
  final PhoneCollectionSession _collection = PhoneCollectionSession();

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

  RoomProvider get provider => widget.provider;

  @override
  void initState() {
    super.initState();
    unawaited(_collection.collection.refresh(widget.myUid));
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
    if (oldWidget.myUid != widget.myUid) {
      unawaited(_collection.collection.refresh(widget.myUid));
    }
  }

  @override
  void dispose() {
    unawaited(_viewWatch?.cancel());
    _guideClose?.cancel();
    _views.dispose();
    _collection.dispose();
    super.dispose();
  }

  /// 방에서 쓰는 내 이름입니다. 캐릭터만 바꿀 때 이름을 그대로 보냅니다.
  String get _nickname {
    for (final player in provider.players) {
      if (player.uid == widget.myUid) return player.nickname;
    }
    return '';
  }

  /// 도전과제·상점 버튼입니다. 내 참가 정보를 읽기 전에는 누를 수 없습니다.
  List<Widget> _actions(BuildContext context) {
    final nickname = _nickname;
    final ready = nickname.isNotEmpty;
    return <Widget>[
      ValueListenableBuilder<LobbyCollection>(
        valueListenable: _collection.collection,
        builder: (context, collection, _) => LobbyRoundIconButton(
          key: const ValueKey('phone-room-challenges'),
          icon: Icons.emoji_events_outlined,
          label: LobbyChallengeText.title,
          badge: collection.hasReady,
          onPressed: ready
              ? () => unawaited(
                  _collection.openChallenges(
                    context,
                    uid: widget.myUid,
                    nickname: nickname,
                  ),
                )
              : null,
        ),
      ),
      LobbyRoundIconButton(
        key: const ValueKey('phone-room-store'),
        icon: Icons.shopping_bag_outlined,
        label: PhoneStoreText.title,
        onPressed: ready
            ? () => unawaited(
                _collection.openStore(
                  context,
                  uid: widget.myUid,
                  nickname: nickname,
                ),
              )
            : null,
      ),
    ];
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
    final side = <LobbyGameView>[
      for (final game in provider.groupGames)
        if (game.id != selectedId) phoneLobbyGame(game, locale),
    ].take(2).toList(growable: false);

    final Widget body;
    if (!hasSelection && shown == null) {
      body = KeyedSubtree(
        key: const ValueKey('phone-group-waiting'),
        child: PhoneWaitStep(
          players: players,
          watching: null,
          sideGames: side,
          roomCode: code,
        ),
      );
    } else if (shown != null) {
      body = KeyedSubtree(
        key: const ValueKey('phone-selected-game'),
        child: KeyedSubtree(
          key: ValueKey('phone-game-details-${shown.id}'),
          child: PhoneWaitStep(
            players: players,
            watching: phoneLobbyGame(shown, locale),
            onTapCard: _openGuide,
            sideGames: side,
            roomCode: code,
          ),
        ),
      );
    } else {
      final failed =
          provider.selectedGameLoadStatus == RoomDataLoadStatus.failure;
      body = KeyedSubtree(
        key: ValueKey(
          failed
              ? 'phone-game-error-$selectedId'
              : 'phone-game-loading-$selectedId',
        ),
        child: PhoneWaitStep(
          players: players,
          watching: null,
          sideGames: side,
          roomCode: code,
          emptyTitle: failed ? _loadFailed : null,
          onRetry: failed ? provider.retrySelectedGame : null,
          retryLabel: failed ? _retry : null,
        ),
      );
    }

    final guided = _guideOpen ? _guided : null;
    final disableMotion = MediaQuery.disableAnimationsOf(context);
    // 대기실 route에는 Scaffold가 없으므로 글자 기본 모양을 받을 바탕을 깝니다.
    return Material(
      type: MaterialType.transparency,
      child: LobbyCanvas(
        design: LobbyProtoStyle.phoneCanvas,
        builder: (context, metrics) => Stack(
          children: <Widget>[
            Positioned.fill(
              child: AnimatedSwitcher(
                duration: disableMotion
                    ? Duration.zero
                    : NewGuiPhoneRoomWait._swap,
                child: body,
              ),
            ),
            Positioned(
              left: metrics.px(20),
              right: metrics.px(20),
              top: metrics.px(54),
              height: metrics.px(48),
              child: PhoneRoomBar(
                onLeave: widget.onLeave,
                actions: _actions(context),
              ),
            ),
            Positioned.fill(
              child: LobbyModalPresence(
                visible: guided != null,
                child: switch (guided) {
                  null => const SizedBox.shrink(),
                  final game => PhoneGameGuideSheet(
                    game: phoneLobbyGame(game, locale),
                    live: _guideByTablet,
                    onClose: () => setState(() => _guideOpen = false),
                  ),
                },
              ),
            ),
          ],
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

/// 위쪽 줄입니다. 로고, 동그란 버튼, 나가기 순서입니다(시안의 방 안 상단).
class PhoneRoomBar extends StatelessWidget {
  const PhoneRoomBar({
    super.key,
    required this.onLeave,
    this.actions = const <Widget>[],
  });

  final ValueChanged<Rect?> onLeave;

  /// 나가기 왼쪽에 놓는 동그란 버튼입니다(도전과제·상점).
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    final locale = Localizations.maybeLocaleOf(context);
    return Row(
      children: <Widget>[
        // 영어는 로고 글자와 나가기 문구가 함께 길어집니다. 버튼은 그대로 두고
        // 로고만 남은 폭에 맞춰 줄입니다.
        Expanded(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: LobbyBrandMark(height: 26, label: PhoneLobbyText.logoAlt),
          ),
        ),
        SizedBox(width: m.px(8)),
        for (final action in actions) ...<Widget>[
          action,
          SizedBox(width: m.px(8)),
        ],
        Builder(
          builder: (buttonContext) => LobbyPillButton(
            key: const ValueKey('phone-room-leave'),
            onPressed: () => onLeave(_rectOf(buttonContext)),
            semanticLabel: PhoneLobbyText.leave,
            height: 44,
            horizontalPadding: 14,
            background: LobbyProtoStyle.surfaceA(.88),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(
                  Icons.logout_rounded,
                  size: m.px(17),
                  color: LobbyProtoStyle.ink,
                ),
                SizedBox(width: m.px(6)),
                MosiText(
                  PhoneLobbyText.leave,
                  softWrap: false,
                  style: LobbyProtoStyle.text(m.px(14), locale: locale),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// 나가기 확인 창이 버튼 자리에서 펼쳐지도록 화면 위치를 잽니다.
  static Rect? _rectOf(BuildContext context) {
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.hasSize || !box.attached) return null;
    return box.localToGlobal(Offset.zero) & box.size;
  }
}

/// 서버의 게임 정보를 휴대폰 화면이 쓰는 모양으로 바꿉니다.
LobbyGameView phoneLobbyGame(
  GameInfo game,
  Locale locale, {
  bool owned = false,
}) => LobbyGameView(
  id: game.id,
  name: game.localizedName(locale),
  players: '${game.minPlayers}–${game.maxPlayers}',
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
    );
