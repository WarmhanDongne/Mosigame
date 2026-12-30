import 'dart:async';

import 'package:flutter/material.dart';
import 'package:game_kit/core/constants/room_character.dart';
import 'package:game_kit/localization/game_locale.dart';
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
  });

  final RoomProvider provider;

  /// 이 휴대폰 사용자의 uid입니다. 참여자 목록에서 '(나)'를 붙입니다.
  final String? myUid;

  /// 나가기 버튼을 눌렀습니다. 버튼 위치를 함께 넘깁니다.
  final ValueChanged<Rect?> onLeave;

  /// 화면이 바뀔 때 엇갈려 사라지고 나타나는 시간입니다(시안 값).
  static const Duration _swap = Duration(milliseconds: 250);

  @override
  State<NewGuiPhoneRoomWait> createState() => _NewGuiPhoneRoomWaitState();
}

class _NewGuiPhoneRoomWaitState extends State<NewGuiPhoneRoomWait> {
  final PhoneCollectionSession _collection = PhoneCollectionSession();

  RoomProvider get provider => widget.provider;

  @override
  void initState() {
    super.initState();
    unawaited(_collection.collection.refresh(widget.myUid));
  }

  @override
  void didUpdateWidget(NewGuiPhoneRoomWait oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.myUid != widget.myUid) {
      unawaited(_collection.collection.refresh(widget.myUid));
    }
  }

  @override
  void dispose() {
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
    final side = <LobbyGameView>[
      for (final game in provider.groupGames)
        if (game.id != selectedId) phoneLobbyGame(game, locale),
    ].take(2).toList(growable: false);

    final Widget body;
    if (!hasSelection) {
      body = KeyedSubtree(
        key: const ValueKey('phone-group-waiting'),
        child: PhoneWaitStep(
          players: players,
          watching: null,
          sideGames: side,
          roomCode: code,
        ),
      );
    } else if (selected != null) {
      body = KeyedSubtree(
        key: const ValueKey('phone-selected-game'),
        child: KeyedSubtree(
          key: ValueKey('phone-game-details-${selected.id}'),
          child: PhoneWaitStep(
            players: players,
            watching: phoneLobbyGame(selected, locale),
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
                Text(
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
    );
