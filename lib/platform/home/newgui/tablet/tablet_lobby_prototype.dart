import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:project00/platform/auth/widgets/first_launch_guide.dart';
import 'package:project00/platform/home/collection/lobby_progress.dart';
import 'package:project00/platform/home/newgui/common/lobby_brand.dart';
import 'package:game_kit/core/layout/device_layout.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:game_kit/mosi_ui/mosi_focusable.dart';
import 'package:game_kit/mosi_ui/mosi_text.dart';
import 'package:game_kit/sound/app_sounds.dart';
import 'package:game_kit/sound/sound_effects.dart';
import 'package:project00/platform/home/newgui/common/lobby_canvas.dart';
import 'package:project00/platform/home/newgui/common/lobby_modal.dart';
import 'package:project00/platform/home/newgui/common/lobby_controls.dart';
import 'package:project00/platform/home/newgui/common/lobby_float_field.dart';
import 'package:project00/platform/home/newgui/common/lobby_float_painter.dart';
import 'package:project00/platform/home/newgui/common/lobby_cover_motion.dart';
import 'package:project00/platform/home/newgui/common/lobby_game_cover.dart';
import 'package:project00/platform/home/newgui/common/lobby_models.dart';
import 'package:project00/platform/home/newgui/common/lobby_start_state.dart';
import 'package:project00/platform/home/newgui/common/lobby_sphere.dart';
import 'package:project00/platform/home/newgui/common/lobby_sphere_view.dart';
import 'package:project00/platform/home/newgui/common/lobby_strings.dart';
import 'package:project00/platform/home/newgui/tablet/parts/tablet_lobby_party_layer.dart';
import 'package:project00/platform/home/newgui/tablet/parts/tablet_lobby_people_notice.dart';
import 'package:project00/platform/home/room/services/room_view_service.dart';
import 'package:project00/platform/sound/lobby_music.dart';
import 'package:project00/platform/home/newgui/tablet/parts/tablet_lobby_float_layer.dart';
import 'package:project00/platform/home/newgui/tablet/parts/tablet_lobby_game_picker.dart';
import 'package:project00/platform/home/newgui/tablet/parts/tablet_lobby_language_panel.dart';
import 'package:project00/platform/home/newgui/tablet/parts/tablet_lobby_join_layer.dart';
import 'package:project00/platform/home/newgui/tablet/parts/tablet_lobby_seat_layer.dart';
import 'package:project00/platform/home/newgui/tablet/parts/tablet_lobby_selection_bar.dart';
import 'package:project00/platform/home/newgui/tablet/parts/tablet_lobby_pay_layer.dart';
import 'package:project00/platform/home/newgui/tablet/parts/tablet_lobby_store_layers.dart';
import 'package:project00/platform/home/newgui/tablet/parts/tablet_lobby_top_bar.dart';
import 'package:project00/platform/home/newgui/tablet/tablet_lobby_controller.dart';
import 'package:project00/platform/theme/lobby_float_tokens.dart';
import 'package:project00/platform/theme/lobby_prototype_style.dart';
import 'package:project00/platform/theme/lobby_motion_tokens.dart';

/// 시안 그대로의 태블릿 로비입니다.
///
/// 데이터는 모두 바깥에서 받습니다. 실제 앱은 방·게임 provider를 연결하고,
/// Preview는 같은 화면을 가짜 데이터로 띄웁니다.
class TabletLobbyPrototype extends StatefulWidget {
  const TabletLobbyPrototype({
    super.key,
    required this.games,
    required this.players,
    required this.roomCode,
    this.storeGames = const <LobbyGameView>[],
    this.selectedGameId,
    this.languages = LobbyLanguageOption.all,
    this.languageCode,
    this.onSelectGame,
    this.onViewGame,
    this.onStartGame,
    this.onOpenTutorial,
    this.onRemovePlayer,
    this.onLanguage,
    this.onRequestPayment,
    this.onCreateRoom,
    this.startFromBoot = true,
    this.starting = false,
    this.playerCount,
    this.openStoreRequests,
    this.seating,
    this.demoSeating = false,
  });

  /// 구에 올릴 게임 목록입니다.
  final List<LobbyGameView> games;

  /// 상점에 올릴 게임 목록입니다.
  final List<LobbyGameView> storeGames;
  final List<LobbyPlayerView> players;
  final String roomCode;
  final String? selectedGameId;
  final List<LobbyLanguageOption> languages;

  /// 지금 쓰는 언어 코드입니다([AppLanguage.name]).
  final String? languageCode;

  final ValueChanged<LobbyGameView>? onSelectGame;

  /// 보고 있는 게임(로비·상점)이나 자세히 보는지가 바뀌었습니다.
  final ValueChanged<RoomGameView>? onViewGame;
  final ValueChanged<LobbyGameView>? onStartGame;

  /// 설명 보기 화면에서 전체 설명(튜토리얼)을 엽니다. 튜토리얼이 있는 게임에만
  /// 버튼이 보입니다.
  final ValueChanged<LobbyGameView>? onOpenTutorial;
  final ValueChanged<LobbyPlayerView>? onRemovePlayer;
  final ValueChanged<LobbyLanguageOption>? onLanguage;

  /// 고른 사람의 휴대폰으로 결제를 부탁하고 진행 상태를 돌려줍니다. 비어 있으면
  /// 아직 준비 중이라고 알립니다.
  final Stream<LobbyPayRequestStatus> Function(
    LobbyGameView game,
    LobbyPlayerView payer,
  )?
  onRequestPayment;

  /// 방이 아직 없을 때 방을 만듭니다.
  final VoidCallback? onCreateRoom;

  /// 첫 화면(로고 띄우기)부터 시작할지입니다.
  final bool startFromBoot;
  final bool starting;

  /// 시작 인원 검사에 세는 사람 수입니다(관전자·나간 사람 제외).
  /// 비어 있으면 [players]의 수를 씁니다.
  final int? playerCount;

  /// 값이 바뀔 때마다 상점을 엽니다. 로비가 아닌 화면에 있으면 로비로
  /// 돌아온 뒤 엽니다.
  final ValueListenable<int>? openStoreRequests;

  /// 실제 자리 배치가 로비 위에 떠 있는지입니다. 있으면 구만 움직이고 자리
  /// 카드는 위 화면이 그립니다.
  final ValueListenable<bool>? seating;

  /// 시작을 눌렀을 때 시안의 자리 배치 화면을 보여 줍니다(Preview용).
  final bool demoSeating;

  @override
  State<TabletLobbyPrototype> createState() => _TabletLobbyPrototypeState();
}

class _TabletLobbyPrototypeState extends State<TabletLobbyPrototype>
    with TickerProviderStateMixin {
  TabletLobbyController? _controller;
  LobbyPlayerView? _kickTarget;

  /// 결제할 사람을 고르는 화면이 떠 있는지와, 표지가 올라간 뒤인지입니다.
  LobbyGameView? _payGame;
  bool _payRaised = false;
  Timer? _payTimer;

  TabletLobbyController get _c => _controller!;

  final LobbyFloatField _float = LobbyFloatField();
  final LobbyFloatImages _floatImages = LobbyFloatImages();

  /// 떠다니는 캐릭터를 방 사람들과 맞춥니다.
  ///
  /// 게임이나 자리 배치가 로비를 완전히 덮으면 큰 캐릭터 그림을 놓습니다. 덮은
  /// 화면이 걷히기 시작할 때 다시 읽으므로 돌아왔을 때는 그대로 보입니다.
  void _syncFloaters() {
    final covered = !TickerMode.valuesOf(context).enabled;
    _float
      ..reduceMotion = MediaQuery.disableAnimationsOf(context)
      ..sync(widget.players, room: widget.roomCode);
    _floatImages.sync(<LobbyPlayerView>[
      if (!covered)
        for (final floater in _float.floaters) floater.player,
    ], createLocalImageConfiguration(context));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _controller ??= TabletLobbyController(
      vsync: this,
      reduceMotion: MediaQuery.disableAnimationsOf(context),
      startFromBoot: widget.startFromBoot,
      slotCount: widget.games.length,
      storeCount: widget.storeGames.length,
    )..addListener(_onControllerChanged);
    _syncSelection();
    _syncFloaters();
    if (!_listeningStore) {
      widget.openStoreRequests?.addListener(_onStoreRequest);
      widget.seating?.addListener(_syncSeating);
      _listeningStore = true;
    }
  }

  @override
  void didUpdateWidget(TabletLobbyPrototype oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.roomCode == widget.roomCode) {
      _noticePeople(oldWidget.players);
    }
    if (oldWidget.roomCode != widget.roomCode) {
      // 새 방의 휴대폰에도 지금 보는 게임을 알립니다. 축하는 앞 방에서 끝냅니다.
      _viewed = null;
      _endParty();
      _notices.clear();
    }
    _syncFloaters();
    if (oldWidget.roomCode == widget.roomCode) {
      final before = {for (final player in oldWidget.players) player.id};
      for (final player in widget.players) {
        if (player.birthday && !player.left && !before.contains(player.id)) {
          _startParty(player);
        }
      }
    }
    _c
      ..slotCount = widget.games.length
      ..storeCount = widget.storeGames.length;
    if (oldWidget.openStoreRequests != widget.openStoreRequests) {
      oldWidget.openStoreRequests?.removeListener(_onStoreRequest);
      widget.openStoreRequests?.addListener(_onStoreRequest);
    }
    if (oldWidget.seating != widget.seating) {
      oldWidget.seating?.removeListener(_syncSeating);
      widget.seating?.addListener(_syncSeating);
    }
    if (oldWidget.selectedGameId != widget.selectedGameId ||
        oldWidget.games.length != widget.games.length) {
      _syncSelection();
    }
    _reportView();
  }

  final LobbyPeopleNotices _notices = LobbyPeopleNotices();

  /// 들어오고 나간 사람을 소리와 알약으로 알립니다. 나간 사람은 목록에 남아 있어도
  /// `left`로 표시되므로 방에 있는 사람만 비교합니다.
  void _noticePeople(List<LobbyPlayerView> previous) {
    Map<String, LobbyPlayerView> present(List<LobbyPlayerView> players) => {
      for (final player in players)
        if (!player.left) player.id: player,
    };
    final before = present(previous), after = present(widget.players);
    final joined = <LobbyPlayerView>[
      for (final player in after.values)
        if (!before.containsKey(player.id)) player,
    ];
    final left = <LobbyPlayerView>[
      for (final player in before.values)
        if (!after.containsKey(player.id)) player,
    ];
    if (joined.isNotEmpty) {
      SoundEffects.play(context, AppSounds.enter);
    } else if (left.isNotEmpty) {
      SoundEffects.play(context, AppSounds.leave);
    }
    if (!_showsPeople) return;
    for (final player in joined) {
      // 생일인 사람은 축하 화면이 이름을 크게 보여 줍니다.
      if (!player.birthday) {
        _notices.add(LobbyPeopleNotice(player, joined: true));
      }
    }
    for (final player in left) {
      _notices.add(LobbyPeopleNotice(player, joined: false));
    }
  }

  bool get _showsPeople =>
      _c.phase == TabletLobbyPhase.lobby || _c.phase == TabletLobbyPhase.join;

  /// 생일 축하 중인 사람의 닉네임과, 노래를 멈추는 함수입니다.
  String? _partyFor;
  Timer? _partyTimer;
  VoidCallback? _stopSong;

  void _startParty(LobbyPlayerView player) {
    _partyTimer?.cancel();
    _stopSong ??= LobbyMusic.playBirthday(context);
    _float.cheer(player.id);
    _partyFor = player.name;
    _partyTimer = Timer(TabletLobbyPartyLayer.duration, _endParty);
  }

  void _endParty() {
    _partyTimer?.cancel();
    _stopSong?.call();
    _stopSong = null;
    if (!mounted || _partyFor == null) return;
    setState(() => _partyFor = null);
  }

  /// 표지를 직접 골랐는지입니다. 넘겨 보기만 할 때와 달리 휴대폰에 설명을 띄웁니다.
  bool _picked = false;
  RoomGameView? _viewed;
  String? _reported;

  /// 지금 보는 게임을 밖에 알립니다. 밀어서 가운데에 온 게임은 고른 것으로 칩니다.
  void _reportView() {
    final store = _storeMode, phase = _c.phase;
    final game = store ? _selectedStoreGame : _selectedGame;
    if (game == null || phase == TabletLobbyPhase.boot) return;
    final detail =
        phase.isDetail ||
        phase == TabletLobbyPhase.toDetail ||
        phase == TabletLobbyPhase.toStoreDetail;
    // 밀어서 다른 게임을 찾는 동안에는 그대로 둡니다. 여기서 풀면 휴대폰의 설명
    // 창이 닫혔다가, 게임을 고를 때마다 아래에서 다시 올라옵니다.
    if (!(detail ||
        phase == TabletLobbyPhase.lobby ||
        phase == TabletLobbyPhase.fromDetail)) {
      _picked = false;
    }
    if (!store && game.id != _reported) {
      final first = _reported == null;
      _reported = game.id;
      if (!first && game.id != widget.selectedGameId) {
        widget.onSelectGame?.call(game);
      }
    }
    final view = RoomGameView(
      gameId: game.id,
      store: store,
      detail: detail || (_picked && !store),
    );
    if (view == _viewed) return;
    _viewed = view;
    widget.onViewGame?.call(view);
  }

  @override
  void dispose() {
    _notices.dispose();
    _partyTimer?.cancel();
    _stopSong?.call();
    _payTimer?.cancel();
    widget.openStoreRequests?.removeListener(_onStoreRequest);
    widget.seating?.removeListener(_syncSeating);
    _controller?.removeListener(_onControllerChanged);
    _controller?.dispose();
    _picker.dispose();
    _float.dispose();
    _floatImages.dispose();
    super.dispose();
  }

  /// 위에 뜬 자리 배치에 맞춰 구를 굴립니다. 움직이는 중이면 멈춘 뒤 다시
  /// 불리므로([_onControllerChanged]) 여기서는 기다리지 않습니다.
  void _syncSeating() {
    final seating = widget.seating;
    if (seating == null || !mounted || _c.isBusy) return;
    if (seating.value) {
      if (_c.phase == TabletLobbyPhase.lobby) _c.openSeat();
    } else if (_c.phase == TabletLobbyPhase.seat) {
      _c.closeSeat();
    }
  }

  TabletLobbyPhase? _soundPhase;
  int? _soundSelected;
  int? _soundStore;

  /// 화면이 바뀌거나 다른 표지를 고르는 순간의 소리입니다.
  void _playPhaseSound() {
    if (!mounted) return;
    final from = _soundPhase;
    final phase = _soundPhase = _c.phase;
    final moved = _soundSelected != null && _soundSelected != _c.selected;
    final shelf = _soundStore != null && _soundStore != _c.storeSelected;
    _soundSelected = _c.selected;
    _soundStore = _c.storeSelected;
    if (from == null) return;
    final sound = from == phase
        ? (moved && phase == TabletLobbyPhase.lobby) ||
                  (shelf && phase == TabletLobbyPhase.store)
              ? AppSounds.page
              : null
        : switch (phase) {
            TabletLobbyPhase.toSeat => AppSounds.seat,
            TabletLobbyPhase.toJoin ||
            TabletLobbyPhase.toStore ||
            TabletLobbyPhase.toLang ||
            TabletLobbyPhase.toDetail ||
            TabletLobbyPhase.toStoreDetail => AppSounds.open,
            TabletLobbyPhase.fromJoin ||
            TabletLobbyPhase.fromStore ||
            TabletLobbyPhase.fromLang ||
            TabletLobbyPhase.fromSeat ||
            TabletLobbyPhase.fromDetail ||
            TabletLobbyPhase.fromStoreDetail => AppSounds.close,
            _ => null,
          };
    if (sound != null) SoundEffects.play(context, sound);
  }

  /// 앱을 처음 켰을 때 본 안내를 다시 보여 줍니다. 끝까지 보면 로비로 돌아옵니다.
  /// 안내가 로비를 다 덮어도 로비 음악은 끊지 않고 이어 갑니다.
  void _openGuide() {
    SoundEffects.play(context, AppSounds.open);
    final guideRoute = PageRouteBuilder<void>(
      transitionDuration: MosiMotion.of(context, MosiMotion.enter),
      reverseTransitionDuration: MosiMotion.of(context, MosiMotion.exit),
      pageBuilder: (context, _, _) => FirstLaunchGuide(
        forTablet: true,
        onFinished: () {
          SoundEffects.play(context, AppSounds.close);
          Navigator.of(context).pop();
        },
      ),
      transitionsBuilder: (_, animation, _, child) =>
          FadeTransition(opacity: animation, child: child),
    );
    unawaited(
      LobbyMusic.keepPlayingDuringRoute(
        context,
        () => Navigator.of(context).push<void>(guideRoute),
      ),
    );
  }

  //=======================[ 리모컨 ]==============================
  final FocusNode _picker = FocusNode(debugLabel: 'lobby-game-picker');
  TabletLobbyPhase? _focusedPhase;

  /// 로비 위에 떠 있는 창이 있는지입니다. 있으면 아래 화면은 고를 수 없습니다.
  bool get _covered => _kickTarget != null || _payGame != null;

  /// 표지를 넘겨 볼 수 있는 화면인지입니다.
  bool get _browsing =>
      _c.phase == TabletLobbyPhase.lobby || _c.phase == TabletLobbyPhase.store;

  /// 화면이 바뀌면 리모컨이 처음 가리킬 자리를 정합니다. 손으로 쓸 때는 하지 않습니다.
  void _moveFocus() {
    if (_focusedPhase == _c.phase) return;
    _focusedPhase = _c.phase;
    if (!DeviceLayout.isTv && !MosiRemoteControl.active) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _covered) return;
      final scope = FocusScope.of(context, createDependency: false);
      // 위에 다른 화면이나 팝업이 열려 있으면 그쪽에 둡니다.
      if (!scope.hasFocus) return;
      if (_browsing) {
        _picker.requestFocus();
      } else if (MosiRemoteControl.idle) {
        scope.nextFocus();
      }
    });
  }

  /// 뒤로 가기가 닫을 화면입니다. 없으면 null입니다.
  VoidCallback? get _goBack {
    if (_kickTarget != null) return () => setState(() => _kickTarget = null);
    if (_payGame != null) return _closePay;
    return switch (_c.phase) {
      TabletLobbyPhase.join => _c.closeJoin,
      TabletLobbyPhase.store => _c.closeStore,
      TabletLobbyPhase.lang => _c.closeLang,
      TabletLobbyPhase.detail || TabletLobbyPhase.storeDetail => _c.closeDetail,
      _ => null,
    };
  }

  Object? _shownScreen;

  void _onControllerChanged() {
    _playPhaseSound();
    _syncSeating();
    _openPendingStore();
    if (mounted) _reportView();
    if (!mounted || _shownScreen == _c.screen) return;
    // 구가 돌기만 하는 프레임은 [_buildSphere]가 구만 다시 그립니다.
    setState(() => _shownScreen = _c.screen);
    _moveFocus();
  }

  bool _listeningStore = false;
  bool _storePending = false;
  bool _storeRetryScheduled = false;

  /// 바깥에서 상점을 열어 달라고 했습니다. 입장 화면이면 로비로 굴러 온 뒤,
  /// 다른 화면이면 로비로 돌아왔을 때 상점으로 갑니다.
  void _onStoreRequest() {
    _storePending = true;
    if (_c.phase == TabletLobbyPhase.join && !_c.isBusy) _c.closeJoin();
    _openPendingStore();
  }

  void _openPendingStore() {
    if (!_storePending || !mounted) return;
    if (_c.isBusy) {
      // 구가 아직 굴러가는 중이면 멈춘 다음 프레임에 다시 봅니다.
      if (_storeRetryScheduled) return;
      _storeRetryScheduled = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _storeRetryScheduled = false;
        _openPendingStore();
      });
      return;
    }
    if (_c.phase != TabletLobbyPhase.lobby) return;
    _storePending = false;
    _c.openStore();
  }

  /// 바깥에서 고른 게임이 바뀌면 구도 그 표지를 가운데로 옮깁니다.
  void _syncSelection() {
    final id = widget.selectedGameId;
    if (id == null || widget.games.isEmpty) return;
    final index = widget.games.indexWhere((game) => game.id == id);
    if (index >= 0 && index != _c.selected) _c.select(index);
  }

  /// 입장 화면 QR 칸을 구에 붙여 둘지입니다. 들어올 때는 빈 칸으로 바뀐
  /// 뒤부터, 나갈 때는 표지가 돌아오기 전까지 보입니다.
  bool get _qrOnSphere {
    final phase = _c.phase;
    if (phase == TabletLobbyPhase.join) return true;
    return (phase == TabletLobbyPhase.toJoin ||
            phase == TabletLobbyPhase.fromJoin) &&
        _c.motion.blank;
  }

  /// 입장 화면으로 굴러 가는 중이거나 도착했는지입니다.
  bool get _joining =>
      _c.phase == TabletLobbyPhase.join || _c.phase == TabletLobbyPhase.toJoin;

  /// 캐릭터는 게임 선택·입장 화면에서만 떠다닙니다. 자리 배치나 게임이 위에
  /// 떠 있는 동안에는 구의 상태가 바뀌므로 함께 사라집니다.
  bool get _floatVisible =>
      _kickTarget == null &&
      (_joining ||
          _c.phase == TabletLobbyPhase.lobby ||
          _c.phase == TabletLobbyPhase.fromJoin);

  LobbyGameView? get _selectedGame {
    if (widget.games.isEmpty) return null;
    final index = _c.selected.clamp(0, widget.games.length - 1);
    return widget.games[index];
  }

  LobbyGameView? get _selectedStoreGame {
    if (widget.storeGames.isEmpty) return null;
    final index = _c.storeSelected.clamp(0, widget.storeGames.length - 1);
    return widget.storeGames[index];
  }

  bool get _storeMode => _c.motion.store;

  /// 방 코드 단추입니다. 방이 아직 없으면 먼저 방을 만듭니다.
  void _openJoin() {
    if (widget.roomCode.isEmpty) widget.onCreateRoom?.call();
    _c.openJoin();
  }

  void _handleStart() {
    final game = _selectedGame;
    if (game == null) return;
    if (widget.demoSeating || widget.onStartGame == null) {
      _c.openSeat();
      return;
    }
    widget.onStartGame!(game);
  }

  void _openPay() {
    final game = _selectedStoreGame;
    if (game == null) return;
    _payTimer?.cancel();
    SoundEffects.play(context, AppSounds.open);
    setState(() {
      _payGame = game;
      _payRaised = false;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _payGame != null) setState(() => _payRaised = true);
    });
  }

  /// 표지가 제자리로 돌아온 뒤 화면을 치웁니다.
  void _closePay() {
    SoundEffects.play(context, AppSounds.close);
    setState(() => _payRaised = false);
    _payTimer?.cancel();
    _payTimer = Timer(TabletLobbyPayLayer.closeDuration, () {
      if (mounted) setState(() => _payGame = null);
    });
  }

  @override
  Widget build(BuildContext context) {
    final goBack = _goBack;
    return PopScope(
      canPop: goBack == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) goBack?.call();
      },
      child: MosiTapSound(
        child: LobbyCanvas(
          design: LobbyProtoStyle.tabletCanvas,
          builder: (context, metrics) {
            final phase = _c.phase;
            final game = _selectedGame;
            final storeGame = _selectedStoreGame;
            final payGame = _payGame;
            return Stack(
              children: <Widget>[
                Positioned.fill(
                  child: RepaintBoundary(child: _buildSphere(metrics)),
                ),
                if (_browsing)
                  Positioned.fill(
                    child: ExcludeFocus(
                      excluding: _covered,
                      child: TabletLobbyGamePicker(
                        focusNode: _picker,
                        onMove: _c.pickBeside,
                        onPick: () => _storeMode
                            ? _c.pickStore(_c.storeSelected)
                            : _handlePickGame(_c.selected),
                      ),
                    ),
                  ),
                Positioned.fill(
                  child: ExcludeFocus(
                    excluding: _covered,
                    child: TabletLobbyFloatLayer(
                      field: _float,
                      images: _floatImages,
                      visible: _floatVisible,
                      obstacles: _joining
                          ? LobbyFloatSpec.joinObstacles
                          : LobbyFloatSpec.lobbyObstacles,
                      onRemovePlayer: phase == TabletLobbyPhase.join
                          ? (player) => setState(() => _kickTarget = player)
                          : null,
                    ),
                  ),
                ),
                _layer(
                  visible: phase == TabletLobbyPhase.lobby,
                  child: Padding(
                    padding: EdgeInsets.only(
                      left: metrics.px(40),
                      right: metrics.px(40),
                      top: metrics.px(28),
                    ),
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: TabletLobbyTopBar(
                        roomCode: widget.roomCode,
                        onStore: widget.storeGames.isEmpty
                            ? null
                            : _c.openStore,
                        onLanguage: _c.openLang,
                        onHowTo: _openGuide,
                        onRoom: _openJoin,
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: metrics.px(104),
                  right: metrics.px(40),
                  child: IgnorePointer(
                    child: _FadeLayer(
                      visible: _showsPeople,
                      duration: const Duration(milliseconds: 300),
                      child: TabletLobbyPeopleNoticeView(notices: _notices),
                    ),
                  ),
                ),
                if (game != null)
                  _layer(
                    visible: phase == TabletLobbyPhase.lobby,
                    child: Align(
                      alignment: Alignment.bottomRight,
                      child: Padding(
                        padding: EdgeInsets.only(
                          right: metrics.px(40),
                          bottom: metrics.px(34),
                        ),
                        child: TabletLobbySelectionBar(
                          game: game,
                          startState: LobbyStartState.forGame(
                            game,
                            widget.playerCount ?? widget.players.length,
                          ),
                          starting: widget.starting,
                          onStart: _handleStart,
                          onDetail: _c.openDetail,
                        ),
                      ),
                    ),
                  ),
                if (storeGame != null)
                  _layer(
                    visible: phase == TabletLobbyPhase.store,
                    child: TabletLobbyStoreLayer(
                      game: storeGame,
                      onBuy: _openPay,
                      onDetail: _c.openStoreDetail,
                      onBack: _c.closeStore,
                    ),
                  ),
                _layer(
                  visible: phase == TabletLobbyPhase.lang,
                  child: Align(
                    alignment: Alignment.bottomRight,
                    child: Padding(
                      padding: EdgeInsets.only(
                        right: metrics.px(48),
                        bottom: metrics.px(40),
                      ),
                      child: LobbyPrimaryButton(
                        key: const ValueKey('lobby-language-done'),
                        label: TabletLobbyText.done,
                        onPressed: _c.closeLang,
                        horizontalPadding: 24,
                        icon: Icon(
                          Icons.check_rounded,
                          size: metrics.px(20),
                          color: LobbyProtoStyle.surface,
                        ),
                      ),
                    ),
                  ),
                ),
                _layer(
                  visible: phase.isDetail,
                  child: Align(
                    alignment: Alignment.bottomRight,
                    child: Padding(
                      padding: EdgeInsets.only(
                        right: metrics.px(48),
                        bottom: metrics.px(40),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          // 상점 설명은 아직 없는 게임이라 방에서 함께 볼 수 없습니다.
                          if (!_storeMode &&
                              game != null &&
                              game.hasTutorial &&
                              widget.onOpenTutorial != null) ...<Widget>[
                            LobbyPrimaryButton(
                              key: const ValueKey('lobby-detail-tutorial'),
                              label: TabletLobbyText.fullGuide,
                              onPressed: () => widget.onOpenTutorial!(game),
                              horizontalPadding: 24,
                              icon: Icon(
                                Icons.menu_book_rounded,
                                size: metrics.px(20),
                                color: LobbyProtoStyle.surface,
                              ),
                            ),
                            SizedBox(width: metrics.px(12)),
                          ],
                          LobbyPrimaryButton(
                            key: const ValueKey('lobby-detail-back'),
                            label: TabletLobbyText.back,
                            onPressed: _c.closeDetail,
                            horizontalPadding: 24,
                            icon: Icon(
                              Icons.chevron_left_rounded,
                              size: metrics.px(20),
                              color: LobbyProtoStyle.surface,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                _layer(
                  visible:
                      phase == TabletLobbyPhase.seat && widget.seating == null,
                  child: TabletLobbySeatLayer(
                    players: widget.players,
                    mode: _c.seatMode,
                    onMode: _c.setSeatMode,
                    onBack: _c.closeSeat,
                    onDone: () {
                      final selected = _selectedGame;
                      if (widget.demoSeating || widget.onStartGame == null) {
                        _c.closeSeat();
                        return;
                      }
                      if (selected != null) widget.onStartGame!(selected);
                    },
                  ),
                ),
                _layer(
                  visible: phase == TabletLobbyPhase.join,
                  child: TabletLobbyJoinLayer(
                    roomCode: widget.roomCode,
                    onPickGame: _c.closeJoin,
                  ),
                ),
                Positioned.fill(
                  child: TabletLobbyFloatHeldLayer(
                    field: _float,
                    images: _floatImages,
                  ),
                ),
                Positioned.fill(
                  child: LobbyModalPresence(
                    visible: _kickTarget != null,
                    child: _kickTarget != null
                        ? TabletLobbyKickDialog(
                            player: _kickTarget!,
                            onCancel: () => setState(() => _kickTarget = null),
                            onConfirm: () {
                              final target = _kickTarget;
                              setState(() => _kickTarget = null);
                              if (target != null) {
                                widget.onRemovePlayer?.call(target);
                              }
                            },
                          )
                        : const SizedBox.shrink(),
                  ),
                ),
                if (payGame != null)
                  Positioned.fill(
                    child: TabletLobbyPayLayer(
                      game: payGame,
                      raised: _payRaised,
                      players: widget.players,
                      onRequest: (payer) =>
                          widget.onRequestPayment?.call(payGame, payer) ??
                          Stream<LobbyPayRequestStatus>.value(
                            LobbyPayRequestStatus.unavailable,
                          ),
                      onClose: _closePay,
                    ),
                  ),
                Positioned.fill(
                  child: TabletLobbyPartyLayer(nickname: _partyFor),
                ),
                Positioned.fill(
                  child: _BootOverlay(visible: phase == TabletLobbyPhase.boot),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  /// 고른 표지는 설명 보기로 커지는 동안 영상을 불러 두고, 다 커지면 움직입니다.
  /// 작아지기 시작하면 바로 멈춥니다.
  LobbyCoverMotionPhase get _coverMotion => switch (_c.phase) {
    TabletLobbyPhase.toDetail ||
    TabletLobbyPhase.toStoreDetail => LobbyCoverMotionPhase.ready,
    TabletLobbyPhase.detail ||
    TabletLobbyPhase.storeDetail => LobbyCoverMotionPhase.playing,
    _ => LobbyCoverMotionPhase.still,
  };

  Widget _buildSphere(LobbyMetrics metrics) {
    // 구에 붙는 표지·카드입니다. 화면 상태가 바뀔 때만 새로 만들고, 구가 도는
    // 동안에는 만들어 둔 것의 자리만 옮깁니다.
    final parts = <Object, Widget>{};
    Widget part(Object id, Widget Function() create) =>
        parts[id] ??= RepaintBoundary(child: create());
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onPanStart: (details) => _c.dragStart(details.globalPosition),
      onPanUpdate: (details) => _c.dragUpdate(details.globalPosition),
      onPanEnd: (details) => _c.dragEnd(details.velocity.pixelsPerSecond),
      onPanCancel: _c.dragEnd,
      child: ListenableBuilder(
        listenable: _c,
        builder: (context, _) => _buildSphereFrame(metrics, part),
      ),
    );
  }

  /// 구가 도는 동안 매 프레임 불립니다. 무거운 조각은 [part]로 돌려씁니다.
  Widget _buildSphereFrame(
    LobbyMetrics metrics,
    Widget Function(Object id, Widget Function() create) part,
  ) {
    final store = _storeMode;
    final covers = store ? widget.storeGames : widget.games;
    final selected = store ? _c.storeSelected : _c.selected;
    final langVisible =
        _c.phase == TabletLobbyPhase.lang ||
        _c.phase == TabletLobbyPhase.toLang ||
        _c.phase == TabletLobbyPhase.fromLang;
    return LobbySphereView(
      metrics: metrics,
      motion: _c.motion,
      slotCount: covers.length,
      selected: selected,
      blankBuilder: (context) => const LobbyBlankTile(),
      coverBuilder: (context, index, isSelected) => part(
        ('cover', store, index, isSelected),
        () => Semantics(
          button: true,
          label: TabletLobbyText.pickLabel(covers[index].name),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => store ? _c.pickStore(index) : _handlePickGame(index),
            child: LobbyGameCover(
              game: covers[index],
              size: LobbySphereGeometry.tile,
              selected: isSelected,
              showPrice: store,
              motion: isSelected ? _coverMotion : LobbyCoverMotionPhase.still,
            ),
          ),
        ),
      ),
      overlays: <LobbySphereOverlay>[
        // 입장 화면 QR은 구의 칸 하나로 붙어 굴러 와서 정면에 멈춥니다.
        // 화면이 바뀐 뒤 따로 떠오르지 않으므로 뒤 칸과 어긋나지 않습니다.
        if (_qrOnSphere)
          LobbySphereOverlay(
            longitude: _c.joinLongitude,
            opacity: LobbySphereGeometry.cardVisibility(
              longitude: _c.joinLongitude,
              rotationY: _c.motion.rotationY,
            ),
            size: const Size(
              LobbySphereGeometry.tile,
              LobbySphereGeometry.tile,
            ),
            scale: 1,
            distance: LobbySphereGeometry.radius + 1,
            child: part('qr', () => TabletLobbyQrTile(code: widget.roomCode)),
          ),
        if (langVisible)
          LobbySphereOverlay(
            longitude: _c.languageLongitude,
            opacity: _c.phase == TabletLobbyPhase.lang ? 1 : 0,
            interactive: _c.phase == TabletLobbyPhase.lang,
            size: const Size(
              LobbySphereGeometry.languageCardSize,
              LobbySphereGeometry.languageCardSize,
            ),
            child: part(
              'language',
              () => TabletLobbyLanguagePanel(
                options: widget.languages,
                selected: widget.languageCode ?? widget.languages.first.code,
                onSelect: (option) {
                  SoundEffects.play(context, AppSounds.select);
                  widget.onLanguage?.call(option);
                },
              ),
            ),
          ),
      ],
    );
  }

  void _handlePickGame(int index) {
    // 고른 게임은 [_reportView]가 밖에 알립니다.
    _picked = true;
    _c.pickGame(index);
  }

  /// 화면 전체를 덮는 한 층입니다. 보이지 않을 때는 누르거나 고를 수 없습니다.
  Widget _layer({required bool visible, required Widget child}) {
    return Positioned.fill(
      child: IgnorePointer(
        ignoring: !visible,
        child: ExcludeFocus(
          excluding: !visible || _covered,
          child: _FadeLayer(
            visible: visible,
            duration: LobbyMotion.rise,
            child: child,
          ),
        ),
      ),
    );
  }
}

/// 서서히 나타나고 사라지는 층입니다. 다 사라진 뒤에는 안의 움직임도 멈춰,
/// 보이지 않는 화면이 계속 프레임을 그리지 않게 합니다.
class _FadeLayer extends StatefulWidget {
  const _FadeLayer({
    required this.visible,
    required this.duration,
    required this.child,
  });

  final bool visible;
  final Duration duration;
  final Widget child;

  @override
  State<_FadeLayer> createState() => _FadeLayerState();
}

class _FadeLayerState extends State<_FadeLayer> {
  late bool _gone = !widget.visible;

  @override
  void didUpdateWidget(_FadeLayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.visible) _gone = false;
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      opacity: widget.visible ? 1 : 0,
      duration: widget.duration,
      onEnd: () {
        if (!widget.visible) setState(() => _gone = true);
      },
      child: TickerMode(enabled: !_gone, child: widget.child),
    );
  }
}

/// 앱을 켰을 때 로고가 떠오르는 첫 화면입니다.
class _BootOverlay extends StatelessWidget {
  const _BootOverlay({required this.visible});

  final bool visible;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    final locale = Localizations.maybeLocaleOf(context);
    return IgnorePointer(
      child: _FadeLayer(
        visible: visible,
        duration: const Duration(milliseconds: 600),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              LobbyBrandMark(height: 72, label: TabletLobbyText.logoAlt),
              SizedBox(height: m.px(22)),
              MosiText(
                TabletLobbyText.howSub,
                style: LobbyProtoStyle.text(
                  m.px(20),
                  color: LobbyProtoStyle.textBody,
                  locale: locale,
                ),
              ),
              SizedBox(height: m.px(26)),
              const _BootDots(),
            ],
          ),
        ),
      ),
    );
  }
}

class _BootDots extends StatefulWidget {
  const _BootDots();

  @override
  State<_BootDots> createState() => _BootDotsState();
}

class _BootDotsState extends State<_BootDots>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) => Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          for (var i = 0; i < 3; i++) ...<Widget>[
            if (i > 0) SizedBox(width: m.px(8)),
            Opacity(
              opacity: _dotOpacity(i),
              child: Container(
                width: m.px(10),
                height: m.px(10),
                decoration: BoxDecoration(
                  color: LobbyProtoStyle.primary,
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  double _dotOpacity(int index) {
    final shifted = (_controller.value - index * .17) % 1;
    final wave = shifted < .5 ? shifted * 2 : (1 - shifted) * 2;
    return .25 + wave * .75;
  }
}
