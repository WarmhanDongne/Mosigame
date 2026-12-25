import 'package:project00/platform/theme/platform_ui_dimensions.dart';
import 'package:project00/platform/theme/platform_paints.dart';
import 'package:project00/platform/localization/platform_localizations.dart';
import 'package:game_kit/localization/game_locale.dart';

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:game_kit/widgets/game_exit_route.dart';
import 'package:project00/platform/home/room/providers/room_provider.dart';
import 'package:project00/platform/home/room/services/room_common.dart';
import 'package:project00/platform/home/tablet/widgets/tablet_lobby_layout.dart';
import 'package:project00/platform/theme/platform_theme.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:game_kit/recovery/services/controller_room_session_store.dart';

//=======================태블릿 방 카드==============================
// 선반과 게임 상세 오른쪽에 같은 카드가 놓입니다: 위에 QR·방 코드, 가운데
// 플레이어 명단, 아래 시작 버튼.
const _playerMotionDuration = MosiMotion.disappear;

/// 새 참가자가 오른쪽 끝에서 미끄러져 들어오는 시간입니다. 자리가 먼저 벌어지고
/// 카드가 그 자리로 부드럽게 감속하며 들어옵니다.
const _playerEntranceDuration = MosiMotion.appear;

/// 초대하기·초기화를 누르면 무늬 덮개가 방 목록 블록을 덮는 시간입니다.
const _roomCoverDuration = Duration(milliseconds: 300);

/// 서버 응답이 오면 덮개가 걷히는 시간입니다. 게임 퇴장 연출의 걷히는 반쪽
/// (전체 960ms의 절반)과 같습니다.
const _roomRevealDuration = Duration(milliseconds: 480);

/// 초대하기로 방이 생긴 뒤 점 네 개가 QR로 모이고 코드·명단이 차례로 올라오는
/// 전체 시간입니다(시안 B · 점이 모여 QR로). 특수 연출 길이에 맞춥니다.
///
/// 연출 안의 구간 값(0~2.9)은 시안의 초 단위 그대로 두고 이 길이에 맞게
/// 줄여 재생합니다.
const _roomAssembleDuration = MosiTransitions.special;

/// 방 만들기 로딩이 너무 빨리 끝나 깜빡이지 않도록 최소로 보여 주는 시간입니다.
const _roomCreatingMinimum = Duration(milliseconds: 900);

/// 자리 벌어짐은 들어오기보다 짧게 끝내 새 참가자 카드가 자연스럽게 들어오게 합니다.
const _playerSlotOpenDuration = MosiMotion.appear;

/// 방 패널은 참가자 수와 무관하게 처음부터 네 줄을 확보합니다.
///
/// 낮은 태블릿에서는 행 사이 간격만 줄어들고, 참가자가 들어올 때 QR이나
/// 목록의 위치가 다시 계산되지는 않습니다.
const _visiblePlayerRows = 4;
const _playerRowHeight = 46.0;
const _densePlayerRowHeight = 40.0;
const _playerRowGap = 8.0;
const _densePlayerRowGap = 2.0;

/// 인원이 부족하거나 초과할 때 시작 버튼이 붉게 물들었다가 원래 게임 색으로
/// 돌아오는 시간입니다.
const _startFeedbackDuration = Duration(milliseconds: 1200);

/// 시작 버튼이 붉게 알려 주는 인원 문제의 종류입니다.
enum _StartFeedbackKind {
  insufficient('room-start-insufficient'),
  tooMany('room-start-too-many');

  const _StartFeedbackKind(this.keyPrefix);

  /// 그라데이션·문구 위젯 키의 앞부분입니다.
  final String keyPrefix;

  String get label => switch (this) {
    _StartFeedbackKind.insufficient => GameLocale.select(
      ko: '인원 부족',
      en: 'Not enough players',
      zhHans: '人数不足',
      zhHant: '人數不足',
    ),
    _StartFeedbackKind.tooMany => GameLocale.select(
      ko: '인원 초과',
      en: 'Too many players',
      zhHans: '人数过多',
      zhHant: '人數過多',
    ),
  };
}

/// 서버 응답을 기다리는 동안 흰 덮개 위에 놓이는 마름모 색입니다.
/// 보통은 게임 바탕색이고, 남색 바탕 게임은 버튼 색을 씁니다. ELEVEN은
/// 크림 바탕이 흰 덮개 위에서 보이지 않아 검정 버튼 색을 씁니다.
Color tabletRoomCoverGemColor(String gameId, MosiShelfTheme theme) =>
    theme.ground == MosiColors.navy || gameId == 'eleven'
    ? theme.btnBg
    : theme.ground;

/// 시작 버튼 글자색입니다. 꺼진 버튼은 회색 바탕(#E4E2EA) 위에 글자를 55%로
/// 그리므로, ELEVEN 크림처럼 밝은 글자는 보이지 않습니다. 이때만 다른 게임과
/// 같은 남색 글자를 쓰고, 어두운 글자를 쓰는 게임은 그대로 둡니다.
Color tabletRoomStartForeground(Color foreground, {required bool enabled}) =>
    !enabled && foreground.computeLuminance() > 0.5
    ? MosiColors.navy
    : foreground;

class TabletRoomPanel extends StatefulWidget {
  const TabletRoomPanel({
    super.key,
    required this.provider,
    this.deep = MosiColors.navy,
    this.coverGemColor = MosiColors.navy,
    this.startBackground = MosiColors.lime,
    this.startForeground = MosiColors.navy,
    this.cardColor = MosiColors.white,
    this.buttonShadow,
    this.maxSlots,
    this.onStart,
    this.startLoading = false,
    this.insufficientPlayersFeedback = 0,
    this.tooManyPlayersFeedback = 0,
    this.qrSize = 132,
  });

  final RoomProvider provider;

  /// 카드 그림자 색입니다(선반 테마의 deep).
  final Color deep;

  /// 서버 응답을 기다리는 동안 흰 덮개 위에 놓이는 마름모의 색입니다(선택한 게임의 색).
  final Color coverGemColor;
  final Color startBackground;
  final Color startForeground;

  /// 방 카드 바탕색입니다. 기본은 흰 카드입니다.
  final Color cardColor;

  /// 패널 버튼 그림자 색입니다. null이면 시작·초대 버튼은 [deep], 초기화
  /// 버튼은 먹색을 그대로 씁니다.
  final Color? buttonShadow;

  /// 빈 자리를 몇 칸까지 그릴지 정합니다. null이면 빈 자리를 그리지 않습니다.
  /// 선택한 게임의 최대 참가 인원입니다. 목록은 이 값과 무관하게 실제 참가자만
  /// 표시하고, 값은 플레이어 수 표기의 최대 인원에만 사용합니다.
  final int? maxSlots;

  /// 시작 버튼을 눌렀을 때입니다. null이면 시작 버튼을 숨깁니다.
  final VoidCallback? onStart;
  final bool startLoading;

  /// 값이 바뀔 때마다 시작 버튼의 인원 부족 피드백을 한 번 재생합니다.
  final int insufficientPlayersFeedback;

  /// 값이 바뀔 때마다 시작 버튼의 인원 초과 피드백을 한 번 재생합니다.
  final int tooManyPlayersFeedback;
  final double qrSize;

  @override
  State<TabletRoomPanel> createState() => _TabletRoomPanelState();
}

class _TabletRoomPanelState extends State<TabletRoomPanel>
    with TickerProviderStateMixin {
  /// 0이면 걷힌 상태, 1이면 방 목록 블록 전체가 덮인 상태입니다.
  late final AnimationController _cover = AnimationController(vsync: this);
  late final AnimationController _startFeedback = AnimationController(
    vsync: this,
    duration: _startFeedbackDuration,
  );
  _StartFeedbackKind _startFeedbackKind = _StartFeedbackKind.insufficient;
  Timer? _lastPlayerExitTimer;
  late bool _hadPlayers;
  late bool _showActiveRoom;
  late final Set<String> _staticUids;
  bool _isResetting = false;

  /// 초대하기를 누른 뒤 서버가 방을 만드는 동안 도는 점 네 개입니다.
  late final AnimationController _creatingSpin = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  );

  /// 방이 생긴 뒤 점이 QR로 모이는 연출입니다. 1이면 끝난 상태입니다.
  late final AnimationController _assemble = AnimationController(
    vsync: this,
    duration: _roomAssembleDuration,
    value: 1,
  );
  bool _creating = false;

  /// 모이는 연출을 보여 준 방 코드와, 넘겨받을 때 점들의 회전 각도입니다.
  String? _assembledCode;
  double _assembleAngle = 0;

  RoomProvider get provider => widget.provider;

  @override
  void initState() {
    super.initState();
    _staticUids = provider.players.map((player) => player.uid).toSet();
    _hadPlayers = provider.players.isNotEmpty;
    _showActiveRoom = _hadPlayers;
    provider.addListener(_handleRoomChange);
  }

  @override
  void didUpdateWidget(covariant TabletRoomPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.insufficientPlayersFeedback !=
        widget.insufficientPlayersFeedback) {
      _startFeedbackKind = _StartFeedbackKind.insufficient;
      _startFeedback.forward(from: 0);
    }
    if (oldWidget.tooManyPlayersFeedback != widget.tooManyPlayersFeedback) {
      _startFeedbackKind = _StartFeedbackKind.tooMany;
      _startFeedback.forward(from: 0);
    }
    if (identical(oldWidget.provider, provider)) return;
    oldWidget.provider.removeListener(_handleRoomChange);
    _lastPlayerExitTimer?.cancel();
    _hadPlayers = provider.players.isNotEmpty;
    _showActiveRoom = _hadPlayers;
    provider.addListener(_handleRoomChange);
  }

  /// 초대하기·초기화처럼 서버 응답을 기다리는 동작입니다.
  ///
  /// 누르는 즉시 덮개가 블록 전체를 덮고, 서버가 응답할 때까지 그대로 둡니다.
  /// 응답이 오면(성공이든 실패든) 덮개를 걷습니다.
  Future<void> _runCovered(Future<void> Function() action) async {
    if (!mounted || MediaQuery.disableAnimationsOf(context)) return action();
    final covering = _cover.animateTo(1, duration: _roomCoverDuration);
    try {
      await action();
    } finally {
      // 응답이 아주 빨라도 완전히 덮인 뒤에 걷습니다.
      await covering.orCancel.catchError((_) {});
      if (mounted) {
        unawaited(_cover.animateTo(0, duration: _roomRevealDuration));
      }
    }
  }

  /// 초기화는 기존 방을 닫고 바로 새 방을 만듭니다.
  ///
  /// 로비 시작(`TabletHome._restorePreviousControllerSession`)과 이전 방 종료
  /// (`_declinePreviousSession`)처럼 닫기가 서버에서 확인된 뒤에만 만들어,
  /// 닫기에 실패한 방 위에 새 방이 생기지 않게 합니다. 닫는 동안은 무늬
  /// 덮개, 만드는 동안은 초대하기와 같은 하얀 카드·점 연출을 쓰고, 실패하면
  /// 다시 시도 카드가 나옵니다.
  Future<void> _resetRoom() async {
    if (_isResetting || provider.isLoading) return;
    setState(() => _isResetting = true);
    var closed = false;
    try {
      await _runCovered(() async {
        await provider.closeRoom();
        closed = provider.roomCode == null && provider.errorMessage == null;
      });
    } finally {
      if (mounted) setState(() => _isResetting = false);
    }
    if (closed && mounted) await _invite();
  }

  void _handleRoomChange() {
    final hasRoom = provider.roomCode != null;
    final hasPlayers = provider.players.isNotEmpty;
    if (!hasRoom) {
      _lastPlayerExitTimer?.cancel();
      _hadPlayers = false;
      _showActiveRoom = false;
      if (mounted) setState(() {});
      return;
    }
    if (hasPlayers) {
      _lastPlayerExitTimer?.cancel();
      _hadPlayers = true;
      _showActiveRoom = true;
      if (mounted) setState(() {});
      return;
    }
    if (_hadPlayers) {
      // 마지막 사람도 오른쪽으로 빠져나간 뒤 초대 화면으로
      // 돌아가야 합니다. 즉시 교체하면 퇴장 애니메이션이 사라집니다.
      _hadPlayers = false;
      _showActiveRoom = true;
      _lastPlayerExitTimer?.cancel();
      _lastPlayerExitTimer = Timer(_playerMotionDuration, () {
        if (!mounted ||
            provider.roomCode == null ||
            provider.players.isNotEmpty) {
          return;
        }
        setState(() => _showActiveRoom = false);
      });
      if (mounted) setState(() {});
      return;
    }
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _lastPlayerExitTimer?.cancel();
    provider.removeListener(_handleRoomChange);
    _cover.dispose();
    _startFeedback.dispose();
    _creatingSpin.dispose();
    _assemble.dispose();
    super.dispose();
  }

  /// 초대하기: 오른쪽 카드를 하얗게 비우고 점 네 개를 돌리다가, 방이 생기면
  /// 그 점들이 QR 모서리와 가운데 로고로 모입니다.
  Future<void> _invite() async {
    if (_creating || provider.isLoading) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      await provider.createRoom();
      return;
    }
    setState(() => _creating = true);
    unawaited(_creatingSpin.repeat());
    final watch = Stopwatch()..start();
    try {
      await provider.createRoom();
    } finally {
      final rest = _roomCreatingMinimum - watch.elapsed;
      if (rest > Duration.zero) await Future<void>.delayed(rest);
      if (mounted) {
        final code = provider.roomCode;
        _assembleAngle = _creatingSpin.value * math.pi * 2;
        _creatingSpin.stop();
        // setState로 방 카드를 다시 그리는 순간에도 이전 완료값(1)이
        // 한 프레임 보이지 않도록, 조립 애니메이션의 시작값을 먼저
        // 고정합니다. 이후 코드·QR은 조립이 끝날 때만 완전히 드러납니다.
        if (code != null) _assemble.value = 0;
        setState(() {
          _creating = false;
          if (code != null) _assembledCode = code;
        });
        if (code != null) unawaited(_assemble.forward());
      }
    }
  }

  /// 새 방 만들기가 실패해 다시 시도를 기다리는 상태입니다. 이전 방을 복구하는
  /// 중의 실패는 기존 복구 화면(다시 시도·초기화)이 맡습니다.
  bool get _createFailed =>
      !_creating &&
      !provider.isLoading &&
      provider.roomCode == null &&
      provider.errorMessage != null &&
      ControllerRoomSessionStore.instance.roomCode == null;

  @override
  Widget build(BuildContext context) {
    final code = provider.roomCode;
    final Widget body;
    if (code == null) {
      body = _EmptyRoom(
        provider: provider,
        runCovered: _runCovered,
        onInvite: () => unawaited(_invite()),
        resetting: _isResetting,
        onReset: _resetRoom,
        primaryBackground: widget.startBackground,
        primaryForeground: widget.startForeground,
        primaryShadow: widget.buttonShadow ?? widget.deep,
      );
    } else {
      final players = _showActiveRoom
          ? List<RoomPlayer>.unmodifiable(provider.players)
          : const <RoomPlayer>[];
      final activeCount = provider.players
          .where((player) => player.isActive && player.isPlayer)
          .length;
      body = _RoomBody(
        provider: provider,
        roomCode: code,
        players: players,
        showActiveRoom: _showActiveRoom,
        maxSlots: widget.maxSlots,
        qrSize: widget.qrSize,
        staticUids: _staticUids,
        resetting: _isResetting,
        onReset: _resetRoom,
        resetShadow: widget.buttonShadow ?? MosiColors.ink,
        assemble: _assembledCode == code ? _assemble : null,
        assembleAngle: _assembleAngle,
        start: widget.onStart == null
            ? null
            // 시작할 수 있게 되는 순간 한 번만 가볍게 들립니다(로비 연출 4번).
            : MosiReadyLift(
                ready: activeCount > 0,
                child: _StartButtonFeedback(
                  animation: _startFeedback,
                  feedbackKind: _startFeedbackKind,
                  label: activeCount == 0
                      ? context.l10n.waitingPlayers
                      : context.l10n.startWithPlayers(activeCount),
                  onPressed: activeCount == 0 ? null : widget.onStart,
                  loading: widget.startLoading,
                  busyLabel: GameLocale.select(
                    ko: '게임 준비 중',
                    en: 'Getting ready',
                    zhHans: '游戏准备中',
                    zhHant: '遊戲準備中',
                  ),
                  background: widget.startBackground,
                  foreground: tabletRoomStartForeground(
                    widget.startForeground,
                    enabled: activeCount > 0,
                  ),
                  shadowColor: widget.buttonShadow ?? widget.deep,
                ),
              ),
      );
    }
    return Stack(
      fit: StackFit.passthrough,
      children: [
        _RoomPanelSurface(
          deep: widget.deep,
          color: widget.cardColor,
          child: body,
        ),
        // 방 목록 블록(테두리 안쪽 전체)을 덮는 무늬 덮개입니다.
        Positioned.fill(
          child: IgnorePointer(
            child: AnimatedBuilder(
              animation: _cover,
              builder: (context, _) {
                if (_cover.value == 0) return const SizedBox.shrink();
                return ClipRRect(
                  key: const Key('room-panel-reveal'),
                  borderRadius: BorderRadius.circular(10),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      GameExitPatternLayer(
                        coverage: Curves.easeInOutCubic.transform(_cover.value),
                        color: PlatformPaints.resolve(
                          MosiColorTheme.of(context),
                          Colors.white,
                        ),
                        diamondColor: widget.coverGemColor,
                        dotColor: Colors.transparent,
                        spacing: 34,
                        diamondRadius: 7,
                      ),
                      // 덮였을 때도 방 카드 테두리처럼 보이게 잉크색 테두리를 둡니다.
                      DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: PlatformPaints.resolve(
                              MosiColorTheme.of(context),
                              MosiColors.ink,
                            ),
                            width: 3,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
        // 초대하기를 누르면 카드 전체가 하얗게 비고 QR 자리에서 점 네 개가 돕니다.
        if (_creating)
          Positioned.fill(
            child: _CreatingRoomCover(
              spin: _creatingSpin,
              hasStart: widget.onStart != null,
            ),
          ),
        // 방 만들기가 실패하면 같은 하얀 카드에서 점이 떨어지고 다시 시도
        // 안내가 떠오릅니다(디자인 'B · 실패하면 다시 시도').
        if (_createFailed)
          Positioned.fill(
            child: _RoomCreateFailedCover(
              message: provider.errorMessage,
              hasStart: widget.onStart != null,
              onRetry: () => unawaited(_invite()),
              retryBackground: widget.startBackground,
              retryForeground: widget.startForeground,
              retryShadow: widget.deep,
            ),
          ),
      ],
    );
  }
}

/// 방 패널 바탕입니다.
///
/// 로비 오른쪽 끝에 붙는 자리([TabletLobbyRoomSlot.edge])면 화면 위아래로
/// 꽉 찬 판(내비게이션 바탕색, 본문 쪽 테두리)을 깔고 글자를 그 위 색으로
/// 바꿉니다. 그 밖(세로 화면·미리보기)에는 기존 흰 카드를 씁니다.
class _RoomPanelSurface extends StatelessWidget {
  const _RoomPanelSurface({
    required this.deep,
    required this.color,
    required this.child,
  });

  final Color deep;
  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final slot = TabletLobbyRoomSlot.maybeOf(context);
    if (slot == null || !slot.edge) {
      return MosiBox(
        padding: const EdgeInsets.all(20),
        color: color,
        shadowColor: deep,
        child: DefaultTextStyle(
          style: MosiFonts.sans(
            locale: Localizations.maybeLocaleOf(context),
            color: TabletRoomPanelInk.textOf(context),
          ),
          child: child,
        ),
      );
    }
    final colors = context.platformColors;
    final ink = colors.onNavigationSurface;
    return AnimatedContainer(
      key: const ValueKey('room-panel-edge'),
      duration: MosiMotion.fade,
      curve: MosiMotion.curve,
      padding: slot.padding,
      decoration: BoxDecoration(
        color: colors.navigationSurface,
        border: Border(
          left: BorderSide(
            color: colors.border,
            width: PlatformUiDimensions.tabletLobbyRailBorderWidth,
          ),
        ),
      ),
      child: TabletRoomPanelInk(
        text: ink,
        muted: ink.withValues(alpha: TabletRoomPanelInk.mutedAlpha),
        child: DefaultTextStyle(
          style: MosiFonts.sans(
            locale: Localizations.maybeLocaleOf(context),
            color: ink,
          ),
          child: child,
        ),
      ),
    );
  }
}

/// 방 패널 위 글자·선 색입니다. 흰 카드면 남색·회보라, 진한 판이면 그 판
/// 위에서 읽히는 색을 씁니다. 참가자 줄·방 코드·점선이 함께 따라갑니다.
class TabletRoomPanelInk extends InheritedWidget {
  const TabletRoomPanelInk({
    super.key,
    required this.text,
    required this.muted,
    required super.child,
  });

  final Color text;
  final Color muted;

  /// 진한 판 위 보조 글자의 불투명도입니다.
  static const double mutedAlpha = .78;

  static TabletRoomPanelInk? _of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<TabletRoomPanelInk>();

  static Color textOf(BuildContext context) =>
      _of(context)?.text ??
      PlatformPaints.resolve(MosiColorTheme.of(context), MosiColors.navy);

  static Color mutedOf(BuildContext context) =>
      _of(context)?.muted ??
      PlatformPaints.resolve(MosiColorTheme.of(context), MosiColors.muted);

  @override
  bool updateShouldNotify(TabletRoomPanelInk oldWidget) =>
      text != oldWidget.text || muted != oldWidget.muted;
}

class _StartButtonFeedback extends StatelessWidget {
  const _StartButtonFeedback({
    required this.animation,
    required this.feedbackKind,
    required this.label,
    required this.onPressed,
    required this.loading,
    required this.busyLabel,
    required this.background,
    required this.foreground,
    required this.shadowColor,
  });

  final Animation<double> animation;
  final _StartFeedbackKind feedbackKind;
  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final String busyLabel;
  final Color background;
  final Color foreground;
  final Color shadowColor;

  double _enter(double value, double end) =>
      Curves.easeOutCubic.transform((value / end).clamp(0.0, 1.0));

  double _exit(double value, double begin) =>
      1 -
      Curves.easeInCubic.transform(
        ((value - begin) / (1 - begin)).clamp(0.0, 1.0),
      );

  @override
  Widget build(BuildContext context) {
    final feedbackLabel = feedbackKind.label;
    return AnimatedBuilder(
      animation: animation,
      builder: (context, _) {
        final value = animation.value;
        final redStrength = math.min(_enter(value, 0.2), _exit(value, 0.72));
        final labelStrength = math.min(_enter(value, 0.26), _exit(value, 0.68));
        final showingFeedback = labelStrength > 0.5;
        final sweep = Curves.easeInOutCubic.transform(value);
        return Stack(
          children: [
            MosiButton(
              key: const Key('room-start-button'),
              label: label,
              semanticLabel: showingFeedback ? feedbackLabel : label,
              onPressed: onPressed,
              loading: loading,
              // 누른 뒤 서버 준비를 기다리는 동안 눌린 채 진행 문구를 보입니다.
              busyLabel: busyLabel,
              background: background,
              foreground: foreground.withValues(alpha: 1 - labelStrength),
              borderColor: PlatformPaints.resolve(
                MosiColorTheme.of(context),
                MosiColors.ink,
              ),
              shadowColor: shadowColor,
              shadowOffset: PlatformUiDimensions.buttonShadowOffset5,
              height: PlatformUiDimensions.buttonHeight56,
              fontSize: PlatformUiDimensions.buttonFontSize18,
              expand: true,
            ),
            if (redStrength > 0.001)
              Positioned(
                left: 3,
                top: 3,
                right: 8,
                bottom: 8,
                child: IgnorePointer(
                  child: Opacity(
                    opacity: redStrength,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(5),
                      child: DecoratedBox(
                        key: Key('${feedbackKind.keyPrefix}-gradient'),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment(-1.8 + sweep, -1),
                            end: Alignment(0.8 + sweep, 1),
                            colors: [
                              PlatformPaints.resolve(
                                MosiColorTheme.of(context),
                                PlatformPaints.roomDanger,
                              ),
                              PlatformPaints.resolve(
                                MosiColorTheme.of(context),
                                PlatformPaints.roomDangerLight,
                              ),
                              PlatformPaints.resolve(
                                MosiColorTheme.of(context),
                                PlatformPaints.roomActionDanger,
                              ),
                            ],
                            stops: const [0, 0.52, 1],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            if (labelStrength > 0.001)
              Positioned(
                left: 3,
                top: 3,
                right: 8,
                bottom: 8,
                child: IgnorePointer(
                  child: Center(
                    child: Opacity(
                      opacity: labelStrength,
                      child: Transform.translate(
                        offset: Offset(0, 3 * (1 - labelStrength)),
                        child: Text(
                          feedbackLabel,
                          key: Key('${feedbackKind.keyPrefix}-label'),
                          maxLines: 1,
                          style: MosiFonts.sans(
                            locale: Localizations.maybeLocaleOf(context),
                            size: PlatformUiDimensions.text18,
                            weight: FontWeight.w700,
                            color: PlatformPaints.resolve(
                              MosiColorTheme.of(context),
                              Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

//=======================방이 없을 때==============================
class _EmptyRoom extends StatelessWidget {
  const _EmptyRoom({
    required this.provider,
    required this.runCovered,
    required this.onInvite,
    required this.resetting,
    required this.onReset,
    required this.primaryBackground,
    required this.primaryForeground,
    required this.primaryShadow,
  });

  final RoomProvider provider;
  final Future<void> Function(Future<void> Function()) runCovered;

  /// 초대하기(방 만들기)를 누를 때입니다. 하얀 카드와 로딩 점을 띄웁니다.
  final VoidCallback onInvite;
  final bool resetting;
  final VoidCallback onReset;
  final Color primaryBackground;
  final Color primaryForeground;
  final Color primaryShadow;

  @override
  Widget build(BuildContext context) {
    final restoring =
        ControllerRoomSessionStore.instance.roomCode != null &&
        (provider.isLoading || provider.errorMessage != null);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            MosiDashedBorder(
              radius: 8,
              child: SizedBox(
                width: 132,
                height: 132,
                child: Center(
                  child: Icon(
                    Icons.qr_code_2_rounded,
                    size: 56,
                    color: TabletRoomPanelInk.textOf(
                      context,
                    ).withValues(alpha: 0.35),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'JOIN ROOM',
                    style: MosiFonts.grotesk(
                      locale: Localizations.maybeLocaleOf(context),
                      size: PlatformUiDimensions.text12,
                      color: TabletRoomPanelInk.textOf(context),
                      letterSpacing: 2.5,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    context.l10n.members,
                    style: MosiFonts.sans(
                      locale: Localizations.maybeLocaleOf(context),
                      size: PlatformUiDimensions.text17,
                      weight: FontWeight.w700,
                      color: TabletRoomPanelInk.textOf(context),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        MosiDashedDivider(color: TabletRoomPanelInk.textOf(context)),
        const Spacer(),
        Text(
          restoring ? context.l10n.reconnecting : context.l10n.noPlayers,
          textAlign: TextAlign.center,
          style: MosiFonts.sans(
            locale: Localizations.maybeLocaleOf(context),
            size: PlatformUiDimensions.text18,
            weight: FontWeight.w700,
            color: TabletRoomPanelInk.textOf(context),
          ),
        ),
        const SizedBox(height: 8),
        if (!restoring)
          Text(
            context.l10n.roomInviteHint,
            textAlign: TextAlign.center,
            style: MosiFonts.sans(
              locale: Localizations.maybeLocaleOf(context),
              size: PlatformUiDimensions.text14,
              color: TabletRoomPanelInk.mutedOf(context),
              height: 1.45,
            ),
          ),
        const Spacer(),
        // 새 방 만들기 실패는 위의 다시 시도 카드가 보여 줍니다.
        if (restoring && provider.errorMessage != null) ...[
          Text(
            provider.errorMessage!.localized,
            key: const Key('room-create-error'),
            textAlign: TextAlign.center,
            style: MosiFonts.sans(
              locale: Localizations.maybeLocaleOf(context),
              size: PlatformUiDimensions.text13,
              weight: FontWeight.w600,
              color: PlatformPaints.resolve(
                MosiColorTheme.of(context),
                MosiColors.red,
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],
        MosiButton(
          key: const Key('room-invite-button'),
          label: provider.isLoading
              ? restoring
                    ? context.l10n.checkingProgress
                    : context.l10n.creating
              : restoring
              ? context.l10n.retry
              : context.l10n.invite,
          onPressed: provider.isLoading ? null : onInvite,
          height: PlatformUiDimensions.buttonHeight56,
          fontSize: PlatformUiDimensions.buttonFontSize18,
          shadowOffset: PlatformUiDimensions.buttonShadowOffset5,
          background: primaryBackground,
          foreground: primaryForeground,
          shadowColor: primaryShadow,
          expand: true,
        ),
        if (restoring && provider.errorMessage != null) ...[
          const SizedBox(height: 8),
          MosiButton(
            key: const Key('close-unrestored-room'),
            label: resetting ? context.l10n.resetting : context.l10n.reset,
            onPressed: provider.isLoading || resetting ? null : onReset,
            background: primaryBackground,
            foreground: primaryForeground,
            shadowColor: primaryShadow,
            height: PlatformUiDimensions.buttonHeight48,
            expand: true,
          ),
        ],
      ],
    );
  }
}

//=======================방이 열려 있을 때==============================
/// 방 패널의 QR 크기·위 간격·코드 글자 크기와 명단 줄 높이입니다.
/// 방 화면과 방 만들기 로딩 덮개가 같은 자리를 쓰도록 한곳에서 계산합니다.
typedef _RoomQrMetrics = ({
  double side,
  double topGap,
  double codeSize,
  double rowHeight,
  double rowGap,
});

_RoomQrMetrics _roomQrMetrics(
  BoxConstraints constraints, {
  required bool hasStart,
}) {
  // QR은 패널 폭과 높이에 맞춘 크기로 가운데에 둡니다.
  // 위 간격은 좌우 간격과 같게 두되 28을 넘지 않습니다.
  // 참가자 수가 아니라 기기 크기만으로 계산해, 입장할 때마다 QR과
  // 명단이 움직이지 않도록 합니다. 낮은 태블릿에서도 네 줄을 먼저
  // 확보하고 남는 높이만 QR에 사용합니다.
  final short = constraints.maxHeight.isFinite && constraints.maxHeight < 560;
  final dense = constraints.maxHeight.isFinite && constraints.maxHeight < 500;
  final codeSize = dense ? 28.0 : (short ? 32.0 : 40.0);
  final rowHeight = dense ? _densePlayerRowHeight : _playerRowHeight;
  final rowGap = dense ? _densePlayerRowGap : _playerRowGap;
  final playerListHeight = (rowHeight + rowGap) * _visiblePlayerRows;
  final wanted = constraints.maxWidth >= 240 ? 176.0 : 148.0;
  var topGap = short
      ? 0.0
      : math.max(0.0, math.min(28.0, (constraints.maxWidth - wanted) / 2));
  // QR 아래 코드·구분선·플레이어 머리줄·시작 버튼과 목록 네 줄 자리입니다.
  // 글꼴의 실제 line-height와 Wrap 여유 높이도 함께 예약해야 작은 화면에서
  // 계산값보다 목록 viewport가 줄어들지 않습니다.
  const measuredVerticalOverhead = 33.0;
  final below =
      12 +
      codeSize +
      31 +
      34 +
      10 +
      playerListHeight +
      (hasStart ? 68 : 0) +
      measuredVerticalOverhead;
  final byHeight = constraints.maxHeight.isFinite
      ? constraints.maxHeight - below - topGap
      : double.infinity;
  final side = math.max(
    48.0,
    math.min(math.min(wanted, constraints.maxWidth), byHeight),
  );
  if (!short) {
    topGap = math.max(0.0, math.min(28.0, (constraints.maxWidth - side) / 2));
  }
  return (
    side: side,
    topGap: topGap,
    codeSize: codeSize,
    rowHeight: rowHeight,
    rowGap: rowGap,
  );
}

class _RoomBody extends StatelessWidget {
  const _RoomBody({
    required this.provider,
    required this.roomCode,
    required this.players,
    required this.showActiveRoom,
    required this.maxSlots,
    required this.qrSize,
    required this.start,
    required this.staticUids,
    required this.resetting,
    required this.onReset,
    this.resetShadow = MosiColors.ink,
    this.assemble,
    this.assembleAngle = 0,
  });

  final Set<String> staticUids;
  final Color resetShadow;
  final bool resetting;
  final VoidCallback onReset;

  /// 초대하기로 방이 막 생겼을 때 점이 QR로 모이는 연출입니다. null이면 없습니다.
  final Animation<double>? assemble;

  /// 로딩 점이 넘겨받을 때 돌고 있던 각도입니다.
  final double assembleAngle;
  final RoomProvider provider;
  final String roomCode;
  final List<RoomPlayer> players;
  final bool showActiveRoom;
  final int? maxSlots;
  final double qrSize;
  final Widget? start;

  @override
  Widget build(BuildContext context) {
    final capacity = maxSlots ?? RoomLimits.defaultMaxPlayers;
    return LayoutBuilder(
      builder: (context, constraints) {
        final m = _roomQrMetrics(constraints, hasStart: start != null);
        return _buildBody(
          context,
          capacity,
          m.side,
          m.topGap,
          m.codeSize,
          m.rowHeight,
          m.rowGap,
        );
      },
    );
  }

  Widget _buildBody(
    BuildContext context,
    int capacity,
    double side,
    double topGap,
    double codeSize,
    double rowHeight,
    double rowGap,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(height: topGap),
        // QR과 방 코드만 가운데에 세로로 둡니다. 안내 문구는 두지 않습니다.
        Center(
          child: Tooltip(
            message: GameLocale.select(
              ko: 'QR 코드 확대',
              en: 'Enlarge QR code',
              zhHans: '放大二维码',
              zhHant: '放大 QR Code',
            ),
            child: Semantics(
              button: true,
              label: GameLocale.select(
                ko: 'QR 코드 확대',
                en: 'Enlarge QR code',
                zhHans: '放大二维码',
                zhHant: '放大 QR Code',
              ),
              child: GestureDetector(
                key: showActiveRoom
                    ? const Key('active-room-qr-expand')
                    : const Key('invite-room-qr-expand'),
                onTapUp: (details) => _showRoomQrOverlay(
                  context,
                  roomCode,
                  origin: details.globalPosition,
                ),
                // 방이 생기면 코드 글자 뒤에 QR이 나타나고, 누르면 현재
                // 화면 위에 전체 화면 QR 안내를 엽니다.
                child: assemble == null
                    ? _QrEntrance(
                        roomCode: roomCode,
                        child: RoomQrCard(
                          roomCode: roomCode,
                          size: side,
                          framed: false,
                        ),
                      )
                    : _QrAssembly(
                        animation: assemble!,
                        angle: assembleAngle,
                        roomCode: roomCode,
                        side: side,
                      ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Center(
          child: _AssembleReveal(
            key: const Key('room-code-reveal'),
            animation: assemble,
            // 조립 중에는 방 코드가 먼저 비치지 않도록 숨기고, QR 점
            // 연출이 끝난 뒤 한 번에 표시합니다.
            from: 2.9,
            slide: 0,
            child: _CopyableRoomCode(
              roomCode: roomCode,
              fontSize: codeSize,
              alignment: Alignment.center,
              staggered: false,
              color: TabletRoomPanelInk.textOf(context),
            ),
          ),
        ),
        const SizedBox(height: 14),
        _AssembleReveal(
          animation: assemble,
          from: 2.05,
          slide: 0,
          wipe: true,
          child: MosiDashedDivider(color: TabletRoomPanelInk.textOf(context)),
        ),
        const SizedBox(height: 14),
        _AssembleReveal(
          animation: assemble,
          from: 2.2,
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 10,
            runSpacing: 8,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    GameLocale.select(
                      ko: '플레이어',
                      en: 'Players',
                      zhHans: '玩家',
                      zhHant: '玩家',
                    ),
                    style: MosiFonts.sans(
                      locale: Localizations.maybeLocaleOf(context),
                      size: PlatformUiDimensions.text17,
                      weight: FontWeight.w700,
                      color: TabletRoomPanelInk.textOf(context),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    '${players.length} / $capacity',
                    style: MosiFonts.grotesk(
                      locale: Localizations.maybeLocaleOf(context),
                      size: PlatformUiDimensions.text15,
                      color: TabletRoomPanelInk.textOf(context),
                    ),
                  ),
                ],
              ),
              MosiButton(
                key: const Key('room-reset-button'),
                label: resetting ? context.l10n.resetting : context.l10n.reset,
                variant: MosiButtonVariant.outline,
                foreground: TabletRoomPanelInk.textOf(context),
                shadowColor: resetShadow,
                height: PlatformUiDimensions.buttonHeight34,
                fontSize: PlatformUiDimensions.buttonFontSize13,
                radius: PlatformUiDimensions.buttonRadius999,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                onPressed:
                    provider.isLoading ||
                        resetting ||
                        provider.isRemovingAnyPlayer
                    ? null
                    : onReset,
              ),
            ],
          ),
        ),
        if (provider.errorMessage != null && players.isEmpty) ...[
          const SizedBox(height: 8),
          Text(
            provider.errorMessage!.localized,
            style: MosiFonts.sans(
              locale: Localizations.maybeLocaleOf(context),
              size: PlatformUiDimensions.text13,
              weight: FontWeight.w600,
              color: PlatformPaints.resolve(
                MosiColorTheme.of(context),
                MosiColors.red,
              ),
            ),
          ),
        ],
        const SizedBox(height: 10),
        Expanded(
          child: _AssembleReveal(
            animation: assemble,
            from: 2.3,
            slide: 18,
            child: !showActiveRoom
                ? Center(
                    key: const Key('room-waiting-for-players'),
                    child: Text(
                      GameLocale.select(
                        ko: '친구들이 QR을 찍으면\n여기에 이름이 떠요',
                        en: 'Names appear here\nwhen friends scan the QR code',
                        zhHans: '朋友扫描二维码后\n姓名会显示在这里',
                        zhHant: '朋友掃描 QR Code 後\n姓名會顯示在這裡',
                      ),
                      textAlign: TextAlign.center,
                      style: MosiFonts.sans(
                        locale: Localizations.maybeLocaleOf(context),
                        size: PlatformUiDimensions.text14,
                        weight: FontWeight.w600,
                        color: TabletRoomPanelInk.mutedOf(context),
                        height: 1.45,
                      ),
                    ),
                  )
                : _AnimatedPlayerList(
                    provider: provider,
                    players: players,
                    staticUids: staticUids,
                    rowHeight: rowHeight,
                    rowGap: rowGap,
                  ),
          ),
        ),
        if (start != null) ...[
          const SizedBox(height: 12),
          _AssembleReveal(
            animation: assemble,
            from: 2.5,
            slide: 16,
            child: start!,
          ),
        ],
      ],
    );
  }
}

class _AnimatedPlayerList extends StatefulWidget {
  const _AnimatedPlayerList({
    required this.provider,
    required this.players,
    required this.staticUids,
    required this.rowHeight,
    required this.rowGap,
  });

  final RoomProvider provider;
  final List<RoomPlayer> players;
  final double rowHeight;
  final double rowGap;

  /// 카드가 처음 그려질 때 이미 있던 참가자입니다. 이들은 미끄러져 들어오지
  /// 않고 제자리에 바로 보입니다(화면 전환으로 다시 그려질 때 포함).
  final Set<String> staticUids;

  @override
  State<_AnimatedPlayerList> createState() => _AnimatedPlayerListState();
}

class _AnimatedPlayerListState extends State<_AnimatedPlayerList> {
  final GlobalKey<SliverAnimatedListState> _listKey =
      GlobalKey<SliverAnimatedListState>();
  late List<RoomPlayer> _players;
  late final Set<String> _enteredUids;

  @override
  void initState() {
    super.initState();
    _players = List<RoomPlayer>.of(widget.players);
    _enteredUids = Set<String>.of(widget.staticUids);
  }

  @override
  void didUpdateWidget(covariant _AnimatedPlayerList oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncPlayers(widget.players);
  }

  void _syncPlayers(List<RoomPlayer> nextPlayers) {
    final nextUids = nextPlayers.map((player) => player.uid).toSet();

    // 퇴장은 인덱스가 바뀌지 않도록 뒤에서부터 뺍니다.
    for (var index = _players.length - 1; index >= 0; index -= 1) {
      final player = _players[index];
      if (nextUids.contains(player.uid)) continue;
      _players.removeAt(index);
      _enteredUids.remove(player.uid);
      _listKey.currentState?.removeItem(
        index,
        (context, animation) => _PlayerExitTransition(
          playerUid: player.uid,
          animation: animation,
          child: _buildPlayerTile(player),
        ),
        duration: _playerMotionDuration,
      );
    }

    final currentUids = _players.map((player) => player.uid).toSet();
    for (var index = 0; index < nextPlayers.length; index += 1) {
      final player = nextPlayers[index];
      if (currentUids.contains(player.uid)) continue;
      final insertionIndex = math.min(index, _players.length);
      _players.insert(insertionIndex, player);
      currentUids.add(player.uid);
      _listKey.currentState?.insertItem(
        insertionIndex,
        duration: _playerSlotOpenDuration,
      );
    }

    // 연결 상태·NEW 시간·삭제 로딩 같은 기존 항목의 최신 값도
    // 반영합니다. 인원수는 위 insert/remove와 이미 맞습니다.
    _players = List<RoomPlayer>.of(nextPlayers);
  }

  Widget _buildPlayerTile(RoomPlayer player) {
    return Padding(
      padding: EdgeInsets.only(bottom: widget.rowGap),
      child: _PlayerTile(
        key: ValueKey('room-player-${player.uid}'),
        player: player,
        height: widget.rowHeight,
        isRemoving: widget.provider.isRemovingPlayer(player.uid),
        onRemove: () => unawaited(widget.provider.removePlayer(player.uid)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      key: const Key('room-player-list-scroll'),
      slivers: [
        SliverAnimatedList(
          key: _listKey,
          initialItemCount: _players.length,
          itemBuilder: (context, index, animation) {
            final player = _players[index];
            // Sliver가 인덱스 이동·스크롤로 행을 다시 만들더라도 한 번
            // 등장한 참가자는 즉시 제자리에 표시합니다.
            final animateEntrance = _enteredUids.add(player.uid);
            return SizeTransition(
              sizeFactor: CurvedAnimation(
                parent: animation,
                curve: Curves.easeOutCubic,
              ),
              alignment: Alignment.topCenter,
              child: _PlayerEntranceTransition(
                key: ValueKey('room-player-entrance-${player.uid}'),
                playerUid: player.uid,
                animate: animateEntrance,
                child: _buildPlayerTile(player),
              ),
            );
          },
        ),
      ],
    );
  }
}

/// 새 참가자 카드가 목록 오른쪽 끝 너머에서 제자리로 미끄러져 들어옵니다.
///
/// 이동 거리는 카드 폭 전체라 화면 밖에서 들어오는 것처럼 보이고, 끝에서
/// 천천히 멈춥니다. 목록이 가장자리를 자르므로 패널 밖으로 삐져나오지 않습니다.
class _PlayerEntranceTransition extends StatelessWidget {
  const _PlayerEntranceTransition({
    super.key,
    required this.playerUid,
    required this.child,
    this.animate = true,
  });

  final String playerUid;
  final Widget child;
  final bool animate;

  /// 빠르게 출발해 길게 감속합니다.
  static const Curve _slideCurve = Curves.easeOutQuint;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final distance = constraints.hasBoundedWidth
            ? constraints.maxWidth
            : 320.0;
        return TweenAnimationBuilder<double>(
          tween: Tween<double>(begin: animate ? 0 : 1, end: 1),
          duration: _playerEntranceDuration,
          child: child,
          builder: (context, value, child) {
            final slide = _slideCurve.transform(value);
            // 들어오는 앞부분에서 빨리 또렷해지게 합니다.
            final opacity = Curves.easeOut.transform(
              (value / 0.45).clamp(0.0, 1.0),
            );
            return Opacity(
              opacity: opacity,
              child: Transform.translate(
                key: ValueKey('room-player-motion-$playerUid'),
                offset: Offset(distance * (1 - slide), 0),
                child: child,
              ),
            );
          },
        );
      },
    );
  }
}

class _PlayerExitTransition extends StatelessWidget {
  const _PlayerExitTransition({
    required this.playerUid,
    required this.animation,
    required this.child,
  });

  final String playerUid;
  final Animation<double> animation;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final curved = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    return SizeTransition(
      sizeFactor: curved,
      alignment: Alignment.topCenter,
      child: AnimatedBuilder(
        animation: curved,
        child: child,
        builder: (context, child) => Opacity(
          opacity: curved.value,
          child: Transform.translate(
            key: ValueKey('room-player-motion-$playerUid'),
            offset: Offset(28 * (1 - curved.value), 0),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// 방 코드 글자가 다 나온 뒤 QR이 살짝 커지며 나타납니다. 같은 방에서
/// 다시 그려질 때는 움직이지 않습니다.
class _QrEntrance extends StatelessWidget {
  const _QrEntrance({required this.roomCode, required this.child});

  final String roomCode;
  final Widget child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    key: ValueKey('qr-entrance-$roomCode'),
    tween: Tween(begin: 0, end: 1),
    duration: MosiMotion.of(context, const Duration(milliseconds: 760)),
    builder: (context, t, child) {
      // 앞의 0.44초는 코드 글자 차례, 뒤의 0.32초에 QR이 나타납니다.
      final q = Curves.easeOutCubic.transform(((t - 0.58) / 0.42).clamp(0, 1));
      return Opacity(
        opacity: q,
        child: Transform.scale(scale: 0.85 + 0.15 * q, child: child),
      );
    },
    child: child,
  );
}

Future<void> _showRoomQrOverlay(
  BuildContext context,
  String roomCode, {
  Offset? origin,
}) {
  // 통일안 팝업: 누른 QR 자리에서 원으로 퍼집니다.
  return showMosiRippleDialog<void>(
    context: context,
    origin: origin,
    barrierLabel: GameLocale.select(
      ko: 'QR 전체화면 닫기',
      en: 'Close full-screen QR code',
      zhHans: '关闭全屏二维码',
      zhHant: '關閉全螢幕 QR Code',
    ),
    barrierColor: PlatformPaints.resolve(
      MosiColorTheme.of(context),
      PlatformPaints.navyAlphaE6,
    ),
    builder: (context) => Material(
      // 팝업 페이지는 Scaffold 밖에서 그려질 수 있으므로 투명 Material로
      // 감싸 앱의 경고용 텍스트 장식이 상속되지 않게 합니다.
      type: MaterialType.transparency,
      child: SafeArea(child: _FullScreenRoomQr(roomCode: roomCode)),
    ),
  );
}

/// 태블릿 방 패널 위에 표시되는 QR 전체 화면입니다.
///
/// 흰색 카드 모달을 새로 띄우지 않고 현재 화면을 남색으로 어둡게 덮은 뒤,
/// 시안처럼 중앙에 `JOIN ROOM`·QR·방 코드만 배치합니다.
class _FullScreenRoomQr extends StatelessWidget {
  const _FullScreenRoomQr({required this.roomCode});

  final String roomCode;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final qrSize = math.min(
      400.0,
      math.max(220.0, math.min(size.width * 0.46, size.height * 0.58)),
    );
    return Semantics(
      scopesRoute: true,
      explicitChildNodes: true,
      namesRoute: true,
      label: GameLocale.select(
        ko: '방 QR 전체화면',
        en: 'Full-screen room QR code',
        zhHans: '全屏房间二维码',
        zhHant: '全螢幕房間 QR Code',
      ),
      child: Stack(
        key: const Key('full-screen-room-qr-overlay'),
        fit: StackFit.expand,
        children: [
          Positioned(
            top: 8,
            right: 8,
            child: MosiPressSink(
              child: IconButton(
                key: const Key('full-screen-room-qr-close'),
                tooltip: GameLocale.select(
                  ko: 'QR 전체화면 닫기',
                  en: 'Close full-screen QR code',
                  zhHans: '关闭全屏二维码',
                  zhHant: '關閉全螢幕 QR Code',
                ),
                icon: Icon(
                  Icons.close_rounded,
                  color: PlatformPaints.resolve(
                    MosiColorTheme.of(context),
                    MosiColors.white,
                  ),
                  size: 34,
                ),
                iconSize: 56,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints.tightFor(
                  width: 56,
                  height: 56,
                ),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
          ),
          Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'JOIN ROOM',
                    style: MosiFonts.grotesk(
                      locale: Localizations.maybeLocaleOf(context),
                      size: PlatformUiDimensions.text14,
                      weight: FontWeight.w700,
                      color: PlatformPaints.resolve(
                        MosiColorTheme.of(context),
                        MosiColors.white,
                      ).withValues(alpha: 0.72),
                      letterSpacing: 3,
                    ),
                  ),
                  const SizedBox(height: 18),
                  _FullScreenQrCard(roomCode: roomCode, size: qrSize),
                  const SizedBox(height: 26),
                  Text(
                    GameLocale.select(
                      ko: '방 코드',
                      en: 'Room code',
                      zhHans: '房间码',
                      zhHant: '房間碼',
                    ),
                    style: MosiFonts.sans(
                      locale: Localizations.maybeLocaleOf(context),
                      size: PlatformUiDimensions.text15,
                      weight: FontWeight.w600,
                      color: PlatformPaints.resolve(
                        MosiColorTheme.of(context),
                        MosiColors.white,
                      ).withValues(alpha: 0.72),
                    ),
                  ),
                  const SizedBox(height: 6),
                  _CopyableRoomCode(
                    roomCode: roomCode,
                    fontSize: PlatformUiDimensions.text88,
                    alignment: Alignment.center,
                    color: PlatformPaints.resolve(
                      MosiColorTheme.of(context),
                      MosiColors.white,
                    ),
                    letterSpacing: 6,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    GameLocale.select(
                      ko: 'QR을 스캔하거나 방 코드를 입력하세요.',
                      en: 'Scan the QR code or enter the room code.',
                      zhHans: '扫描二维码或输入房间码。',
                      zhHant: '掃描 QR Code 或輸入房間碼。',
                    ),
                    textAlign: TextAlign.center,
                    style: MosiFonts.sans(
                      locale: Localizations.maybeLocaleOf(context),
                      size: PlatformUiDimensions.text16,
                      color: PlatformPaints.resolve(
                        MosiColorTheme.of(context),
                        MosiColors.white,
                      ).withValues(alpha: 0.72),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FullScreenQrCard extends StatelessWidget {
  const _FullScreenQrCard({required this.roomCode, required this.size});

  final String roomCode;
  final double size;

  @override
  Widget build(BuildContext context) {
    const outerPadding = 18.0;
    return Container(
      key: const Key('full-screen-room-qr'),
      width: size,
      height: size,
      padding: const EdgeInsets.all(outerPadding),
      decoration: BoxDecoration(
        color: PlatformPaints.resolve(
          MosiColorTheme.of(context),
          MosiColors.white,
        ),
        border: Border.all(
          color: PlatformPaints.resolve(
            MosiColorTheme.of(context),
            MosiColors.ink,
          ),
          width: 4,
        ),
        borderRadius: BorderRadius.circular(22),
      ),
      child: RoomQrCard(
        roomCode: roomCode,
        size: size - outerPadding * 2,
        framed: false,
      ),
    );
  }
}

class _PlayerTile extends StatefulWidget {
  const _PlayerTile({
    super.key,
    required this.player,
    required this.height,
    required this.isRemoving,
    required this.onRemove,
  });

  final RoomPlayer player;
  final double height;
  final bool isRemoving;
  final VoidCallback onRemove;

  @override
  State<_PlayerTile> createState() => _PlayerTileState();
}

class _PlayerTileState extends State<_PlayerTile> {
  Timer? _newBadgeTimer;
  bool _isNew = false;

  @override
  void initState() {
    super.initState();
    _scheduleNewBadge();
  }

  @override
  void didUpdateWidget(covariant _PlayerTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.player.joinedAt != widget.player.joinedAt) {
      _scheduleNewBadge();
    }
  }

  void _scheduleNewBadge() {
    _newBadgeTimer?.cancel();
    final remaining = widget.player.newBadgeRemainingAt(DateTime.now());
    _isNew = remaining > Duration.zero;
    if (!_isNew) return;
    _newBadgeTimer = Timer(remaining, () {
      if (mounted) setState(() => _isNew = false);
    });
  }

  @override
  void dispose() {
    _newBadgeTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final player = widget.player;
    return SizedBox(
      height: widget.height,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 240;
          final itemGap = compact ? 4.0 : 6.0;
          return Row(
            children: [
              // NEW와 연결 끊김은 이름 옆 칸이 아니라 얼굴 위에 얹습니다.
              // 둘 다 줄에서 폭을 쓰지 않아 닉네임 자리가 두 배로 넓어집니다.
              _PlayerFace(
                player: player,
                size: compact ? 32 : 38,
                isNew: _isNew,
              ),
              SizedBox(width: compact ? 8 : 12),
              // 닉네임(최대 5글자)은 말줄임 없이 전부 보여 줍니다. 칸보다 길면
              // 잘라 내지 않고 글자를 조금 줄입니다.
              Expanded(
                child: FittedBox(
                  key: ValueKey('player-nickname-${player.uid}'),
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    player.nickname,
                    maxLines: 1,
                    style: MosiFonts.sans(
                      locale: Localizations.maybeLocaleOf(context),
                      size: compact ? 14 : 16,
                      weight: FontWeight.w700,
                      color: player.isConnected
                          ? TabletRoomPanelInk.textOf(context)
                          : TabletRoomPanelInk.textOf(
                              context,
                            ).withValues(alpha: .5),
                    ),
                  ),
                ),
              ),
              SizedBox(width: itemGap),
              SizedBox(
                width: compact ? 30 : 36,
                height: compact ? 30 : 36,
                child: widget.isRemoving
                    ? Center(
                        child: MosiLoadingDots(
                          color: TabletRoomPanelInk.textOf(context),
                          size: 6,
                        ),
                      )
                    : MosiPressSink(
                        child: IconButton(
                          tooltip: GameLocale.select(
                            ko: '내보내기',
                            en: 'Remove player',
                            zhHans: '移出玩家',
                            zhHant: '移出玩家',
                          ),
                          padding: EdgeInsets.zero,
                          onPressed: widget.onRemove,
                          icon: Icon(
                            Icons.close_rounded,
                            size: compact ? 18 : 20,
                            color: TabletRoomPanelInk.mutedOf(context),
                          ),
                        ),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// 참가자 얼굴입니다. 상태를 이름 옆이 아니라 얼굴 위에 담습니다.
///
/// 방금 들어온 사람은 오른쪽 위에 빨간 점이 붙고, 연결이 끊긴 사람은 얼굴이
/// 흐려지며 테두리가 빨갛게 바뀝니다. 둘 다 줄에서 가로 폭을 쓰지 않으므로
/// 닉네임이 줄 안쪽을 거의 다 쓸 수 있습니다.
/// 디자인: Claude Design '참가자 목록 NEW 표시 3안' A안.
class _PlayerFace extends StatelessWidget {
  const _PlayerFace({
    required this.player,
    required this.size,
    required this.isNew,
  });

  final RoomPlayer player;
  final double size;
  final bool isNew;

  /// 얼굴을 흑백으로 만들면서 한 번에 흐리게 합니다. Opacity 위젯과 달리
  /// 화면 밖 버퍼를 만들지 않아 상태가 바뀌는 프레임이 깜빡이지 않습니다.
  static const _disconnectedFilter = ColorFilter.matrix(<double>[
    .2126, .7152, .0722, 0, 0, //
    .2126, .7152, .0722, 0, 0, //
    .2126, .7152, .0722, 0, 0, //
    0, 0, 0, .55, 0, //
  ]);

  @override
  Widget build(BuildContext context) {
    final connected = player.isConnected;
    final borderWidth = connected ? 2.5 : 3.0;
    final showDot = connected && isNew;
    // 점은 눈으로만 알 수 있으므로 상태를 읽어 주는 문구도 함께 답니다.
    final status = connected
        ? (isNew
              ? GameLocale.select(
                  ko: '방금 들어옴',
                  en: 'Just joined',
                  zhHans: '刚加入',
                  zhHant: '剛加入',
                )
              : null)
        : context.l10n.connectionLost;
    Widget face = MosiFace(
      characterId: player.characterId,
      size: size - borderWidth * 2,
    );
    if (!connected) {
      face = ColorFiltered(colorFilter: _disconnectedFilter, child: face);
    }
    return SizedBox.square(
      dimension: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Semantics(
            key: ValueKey('player-face-${player.uid}'),
            container: true,
            label: status,
            // 얼굴 이미지의 캐릭터 이름과 상태가 합쳐지지 않게 상태를
            // 독립 라벨로 읽습니다. 참가자 이름은 같은 행에서 따로 읽힙니다.
            excludeSemantics: true,
            child: AnimatedContainer(
              duration: MosiMotion.state,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: PlatformPaints.resolve(
                  MosiColorTheme.of(context),
                  MosiColors.white,
                ),
                border: Border.all(
                  color: connected
                      ? PlatformPaints.resolve(
                          MosiColorTheme.of(context),
                          MosiColors.ink,
                        )
                      : PlatformPaints.resolve(
                          MosiColorTheme.of(context),
                          MosiColors.red,
                        ),
                  width: borderWidth,
                ),
              ),
              child: ClipOval(child: face),
            ),
          ),
          // 들어온 지 얼마 안 된 사람만 점이 붙고, 시간이 지나면 줄어들며 사라집니다.
          Positioned(
            right: -2,
            top: -2,
            child: AnimatedScale(
              key: ValueKey('player-new-${player.uid}'),
              scale: showDot ? 1 : 0,
              duration: MosiMotion.appear,
              curve: showDot ? Curves.easeOutBack : Curves.easeIn,
              child: Container(
                width: size * .37,
                height: size * .37,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: PlatformPaints.resolve(
                    MosiColorTheme.of(context),
                    MosiColors.red,
                  ),
                  border: Border.all(
                    color: PlatformPaints.resolve(
                      MosiColorTheme.of(context),
                      MosiColors.ink,
                    ),
                    width: 2,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 참여 코드 QR을 정사각형 카드로 그립니다.
///
/// [size]는 최대 한 변이고, 부모가 더 좁으면 그만큼 줄어듭니다.
///
/// 이 위젯은 **부모가 크기를 제한해 주지 않아도** 스스로 정사각형을 만듭니다.
/// 예전에는 `AspectRatio`를 썼는데, 활성 방 화면에서 이 카드가 Column 안의
/// Row 직속 자식이라 가로·세로가 모두 무한이었고 그때마다
/// `RenderAspectRatio has unbounded constraints`로 화면이 통째로 죽었습니다.
class RoomQrCard extends StatelessWidget {
  const RoomQrCard({
    super.key,
    required this.roomCode,
    required this.size,
    this.framed = true,
    this.borderOpacity = 1,
  });

  final String roomCode;
  final double size;

  /// false면 검정 테두리 대신 연보라 얇은 테두리로 그립니다(로비 방 패널).
  final bool framed;

  /// 테두리 불투명도입니다. 방이 생기는 연출에서 테두리를 마지막에 켭니다.
  final double borderOpacity;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // 부모가 준 여유와 요청 크기 중 작은 쪽으로 한 변을 정합니다.
        // 무한 제약은 여유가 없다는 뜻이 아니므로 요청 크기를 그대로 씁니다.
        final available = math.min(constraints.maxWidth, constraints.maxHeight);
        final side = available.isFinite ? math.min(size, available) : size;
        // 가운데 흰 여백 안에 모시겜 심볼을 놓습니다. 여백이 QR 점과 로고를
        // 떼어 놓아 로고가 또렷하게 보입니다.
        final clearSpace = side * 0.26;
        final logo = side * 0.16;
        return SizedBox(
          width: side,
          height: side,
          child: Container(
            padding: EdgeInsets.all(side * (framed ? 0.07 : 0.04)),
            decoration: BoxDecoration(
              color: PlatformPaints.resolve(
                MosiColorTheme.of(context),
                Colors.white,
              ),
              border: framed
                  ? Border.all(
                      color: PlatformPaints.resolve(
                        MosiColorTheme.of(context),
                        MosiColors.ink,
                      ),
                      width: 3,
                    )
                  : Border.all(
                      color: PlatformPaints.resolve(
                        MosiColorTheme.of(context),
                        PlatformPaints.roomBrandSoft,
                      ).withValues(alpha: borderOpacity.clamp(0.0, 1.0)),
                      width: 2,
                    ),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                QrImageView(
                  data: roomCode,
                  padding: EdgeInsets.zero,
                  errorCorrectionLevel: QrErrorCorrectLevel.H,
                  eyeStyle: QrEyeStyle(
                    eyeShape: QrEyeShape.square,
                    color: PlatformPaints.resolve(
                      MosiColorTheme.of(context),
                      MosiColors.navy,
                    ),
                  ),
                  dataModuleStyle: QrDataModuleStyle(
                    dataModuleShape: QrDataModuleShape.square,
                    color: PlatformPaints.resolve(
                      MosiColorTheme.of(context),
                      MosiColors.navy,
                    ),
                  ),
                ),
                // 오류 정정 H 단계라 가운데를 가려도 읽힙니다.
                Container(
                  key: const Key('room-qr-logo'),
                  width: clearSpace,
                  height: clearSpace,
                  color: PlatformPaints.resolve(
                    MosiColorTheme.of(context),
                    Colors.white,
                  ),
                  alignment: Alignment.center,
                  child: SvgPicture.asset(
                    'assets/images/logo/mosigame_symbol.svg',
                    width: logo,
                    height: logo,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _CopyableRoomCode extends StatelessWidget {
  const _CopyableRoomCode({
    required this.roomCode,
    required this.fontSize,
    this.alignment = Alignment.centerLeft,
    this.staggered = false,
    this.color = MosiColors.navy,
    this.letterSpacing,
  });

  final String roomCode;
  final double fontSize;
  final Alignment alignment;

  /// 새 방 코드가 생기면 글자가 한 자씩 차례로 또렷해집니다.
  final bool staggered;
  final Color color;
  final double? letterSpacing;

  @override
  Widget build(BuildContext context) {
    final style = MosiFonts.grotesk(
      locale: Localizations.maybeLocaleOf(context),
      size: fontSize,
      color: context.mosiColor(color),
      letterSpacing: letterSpacing ?? fontSize * 0.18,
      height: 1,
    );
    return Semantics(
      key: const Key('room-code-display'),
      button: true,
      label: GameLocale.select(
        ko: '방 코드 $roomCode 복사',
        en: 'Copy room code $roomCode',
        zhHans: '复制房间码 $roomCode',
        zhHant: '複製房間碼 $roomCode',
      ),
      child: GestureDetector(
        onTap: () async {
          await Clipboard.setData(ClipboardData(text: roomCode));
          if (!context.mounted) return;
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text(
                  GameLocale.select(
                    ko: '방 코드가 복사되었습니다.',
                    en: 'Room code copied.',
                    zhHans: '房间码已复制。',
                    zhHant: '房間碼已複製。',
                  ),
                ),
              ),
            );
        },
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: alignment,
          child: staggered
              ? MosiStaggeredText(text: roomCode, style: style)
              : Text(roomCode, style: style),
        ),
      ),
    );
  }
}

//=======================초대하기 · 방 만들기 연출==============================
// 시안 'B · 점이 모여 QR로': 초대하기를 누르면 카드가 하얗게 비고 QR 자리에서
// 점 네 개가 돕니다. 방이 생기면 점 셋은 QR 세 모서리로, 하나는 가운데 로고로
// 날아가 자리를 잡고, 초록 줄이 위에서 아래로 훑으며 나머지 QR 점을 찍습니다.
// 이어서 연보라 테두리 → 방 코드 → 구분선·명단·시작 버튼 순서로 나타납니다.

double _seg(double t, double a, double b) =>
    ((t - a) / (b - a)).clamp(0.0, 1.0);

/// 로딩 점의 궤도 반지름과 점 크기입니다.
const _orbitRadius = 22.0;
const _orbitDot = 10.0;

/// 궤도의 가운데는 QR 가운데보다 조금 위입니다(아래에 안내 글자가 놓입니다).
const _orbitLift = 6.0;

/// 로딩 중 점 네 개의 각도입니다. 넘겨받을 때도 같은 식을 이어 씁니다.
double _orbitAngle(double base, int index) => base + index * math.pi / 2;

class _CreatingRoomCover extends StatelessWidget {
  const _CreatingRoomCover({required this.spin, required this.hasStart});

  final Animation<double> spin;
  final bool hasStart;

  @override
  Widget build(BuildContext context) {
    final white = PlatformPaints.resolve(
      MosiColorTheme.of(context),
      Colors.white,
    );
    final navy = PlatformPaints.resolve(
      MosiColorTheme.of(context),
      MosiColors.navy,
    );
    return TweenAnimationBuilder<double>(
      key: const Key('room-creating-cover'),
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOut,
      builder: (context, fade, child) => Opacity(opacity: fade, child: child),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: PlatformPaints.resolve(
                MosiColorTheme.of(context),
                MosiColors.ink,
              ),
              width: 3,
            ),
          ),
          // 카드 안쪽 여백(20)과 테두리(3)만큼 들어가 방 화면의 QR 자리와 맞춥니다.
          child: Padding(
            padding: const EdgeInsets.all(23),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final m = _roomQrMetrics(constraints, hasStart: hasStart);
                final center = Offset(
                  constraints.maxWidth / 2,
                  m.topGap + m.side / 2 - _orbitLift,
                );
                return AnimatedBuilder(
                  animation: spin,
                  builder: (context, _) {
                    final base = spin.value * math.pi * 2;
                    return Stack(
                      clipBehavior: Clip.none,
                      children: [
                        for (var i = 0; i < 4; i++)
                          Builder(
                            builder: (context) {
                              final a = _orbitAngle(base, i);
                              final pulse =
                                  1 + 0.25 * math.sin(base * 2 + i * 1.3);
                              final size = _orbitDot * pulse;
                              return Positioned(
                                left:
                                    center.dx +
                                    _orbitRadius * math.cos(a) -
                                    size / 2,
                                top:
                                    center.dy +
                                    _orbitRadius * math.sin(a) -
                                    size / 2,
                                child: Container(
                                  width: size,
                                  height: size,
                                  decoration: BoxDecoration(
                                    color: navy,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              );
                            },
                          ),
                        Positioned(
                          left: 0,
                          right: 0,
                          top: center.dy + _orbitRadius + 30,
                          child: Text(
                            GameLocale.select(
                              ko: '방을 만들고 있어요',
                              en: 'Creating your room',
                              zhHans: '正在创建房间',
                              zhHant: '正在建立房間',
                            ),
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: MosiFonts.sans(
                              locale: Localizations.maybeLocaleOf(context),
                              size: PlatformUiDimensions.text14,
                              weight: FontWeight.w600,
                              color: PlatformPaints.resolve(
                                MosiColorTheme.of(context),
                                MosiColors.muted,
                              ),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// 로딩 점이 QR의 세 모서리와 가운데 로고로 모이며 QR이 찍히는 장면입니다.
/// [animation]이 1이면 평소의 QR 카드와 같습니다.
class _QrAssembly extends StatelessWidget {
  const _QrAssembly({
    required this.animation,
    required this.angle,
    required this.roomCode,
    required this.side,
  });

  final Animation<double> animation;
  final double angle;
  final String roomCode;
  final double side;

  /// 방 코드 QR은 21×21 칸(버전 1)입니다.
  static const _modules = 21;

  @override
  Widget build(BuildContext context) {
    final navy = PlatformPaints.resolve(
      MosiColorTheme.of(context),
      MosiColors.navy,
    );
    return AnimatedBuilder(
      animation: animation,
      builder: (context, _) {
        final card = RoomQrCard(
          roomCode: roomCode,
          size: side,
          framed: false,
          borderOpacity: animation.value >= 1
              ? 1
              : Curves.easeOut.transform(
                  _seg(animation.value * 2.9, 1.35, 1.65),
                ),
        );
        if (animation.value >= 1) return card;
        final t = animation.value * 2.9;
        final fly = Curves.easeInOutCubic.transform(_seg(t, 0, 0.65));
        final settle = Curves.easeOutCubic.transform(_seg(t, 0.5, 0.8));
        final rings = Curves.easeOutCubic.transform(_seg(t, 0.65, 0.95));
        final wipe = Curves.easeInOutCubic.transform(_seg(t, 0.75, 1.55));
        final logoFade = 1 - _seg(t, 1.2, 1.45);

        // RoomQrCard와 같은 안쪽 여백(4%)과 테두리(2)를 뺀 QR 칸 크기입니다.
        final inset = side * 0.04 + 2;
        final module = (side - inset * 2) / _modules;
        final finders = [
          Offset(inset + 3.5 * module, inset + 3.5 * module),
          Offset(side - inset - 3.5 * module, inset + 3.5 * module),
          Offset(inset + 3.5 * module, side - inset - 3.5 * module),
        ];
        final logoCenter = Offset(side / 2, side / 2);
        final orbitCenter = Offset(side / 2, side / 2 - _orbitLift);
        final logoSize = side * 0.16;

        Widget dot(int i) {
          final isLogo = i == 3;
          final target = isLogo ? logoCenter : finders[i];
          final a = _orbitAngle(angle + t * 5.2, i);
          final from =
              orbitCenter +
              Offset(_orbitRadius * math.cos(a), _orbitRadius * math.sin(a));
          final at = Offset.lerp(from, target, fly)!;
          final end = isLogo ? logoSize : module * 3;
          final size = _orbitDot + (end - _orbitDot) * settle;
          final radius = isLogo
              ? _orbitDot / 2 + (logoSize * 0.22 - _orbitDot / 2) * settle
              : _orbitDot / 2 * (1 - settle);
          return Positioned(
            left: at.dx - size / 2,
            top: at.dy - size / 2,
            child: Opacity(
              opacity: isLogo ? logoFade : 1,
              child: Container(
                width: size,
                height: size,
                decoration: BoxDecoration(
                  color: Color.lerp(
                    navy,
                    isLogo ? MosiColors.violet : navy,
                    settle,
                  ),
                  borderRadius: BorderRadius.circular(radius),
                ),
              ),
            ),
          );
        }

        return SizedBox(
          width: side,
          height: side,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              // 초록 줄이 지나간 위쪽만 QR이 찍혀 보입니다.
              ClipRect(clipper: _TopReveal(wipe), child: card),
              // 점이 닿으면 모서리 네모 테두리가 펼쳐집니다(실제 QR 모서리와 같은 자리).
              for (final center in finders)
                Positioned(
                  left: center.dx - module * 3.5,
                  top: center.dy - module * 3.5,
                  child: Opacity(
                    opacity: rings,
                    child: Transform.scale(
                      scale: 0.45 + 0.55 * rings,
                      child: Container(
                        width: module * 7,
                        height: module * 7,
                        decoration: BoxDecoration(
                          border: Border.all(color: navy, width: module),
                        ),
                      ),
                    ),
                  ),
                ),
              for (var i = 0; i < 4; i++) dot(i),
              if (wipe > 0 && wipe < 1)
                Positioned(
                  left: 0,
                  right: 0,
                  top: side * wipe - 1.5,
                  height: 3,
                  child: const ColoredBox(color: MosiColors.lime),
                ),
            ],
          ),
        );
      },
    );
  }
}

/// 위에서부터 [fraction]만큼만 보여 줍니다.
class _TopReveal extends CustomClipper<Rect> {
  const _TopReveal(this.fraction);

  final double fraction;

  @override
  Rect getClip(Size size) =>
      Rect.fromLTWH(0, 0, size.width, size.height * fraction);

  @override
  bool shouldReclip(_TopReveal oldClipper) => oldClipper.fraction != fraction;
}

/// 왼쪽에서부터 [fraction]만큼만 보여 줍니다.
class _LeftReveal extends CustomClipper<Rect> {
  const _LeftReveal(this.fraction);

  final double fraction;

  @override
  Rect getClip(Size size) =>
      Rect.fromLTWH(0, 0, size.width * fraction, size.height);

  @override
  bool shouldReclip(_LeftReveal oldClipper) => oldClipper.fraction != fraction;
}

/// 방이 막 생긴 연출 중에 [from]초부터 0.4초 동안 아래에서 올라오며 나타납니다.
/// [animation]이 null이면 그대로 그립니다.
class _AssembleReveal extends StatelessWidget {
  const _AssembleReveal({
    super.key,
    required this.animation,
    required this.from,
    required this.child,
    this.slide = 10,
    this.wipe = false,
  });

  final Animation<double>? animation;
  final double from;
  final double slide;

  /// true면 왼쪽에서 오른쪽으로 그어지듯 나타납니다(구분선).
  final bool wipe;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final animation = this.animation;
    if (animation == null) return child;
    return AnimatedBuilder(
      animation: animation,
      child: child,
      builder: (context, child) {
        if (animation.value >= 1) return child!;
        final p = Curves.easeOutCubic.transform(
          _seg(animation.value * 2.9, from, from + 0.4),
        );
        if (wipe) return ClipRect(clipper: _LeftReveal(p), child: child);
        return Opacity(
          opacity: p,
          child: Transform.translate(
            offset: Offset(0, (1 - p) * slide),
            child: child,
          ),
        );
      },
    );
  }
}

/// 방 만들기 실패 카드입니다. 로딩 점이 멈춰 떨어지며 사라지고, 같은 자리에
/// ! 표시·안내·다시 시도 버튼이 요소 등장 규칙(280ms, 0.92배·8px)으로
/// 떠오릅니다. 다시 시도 버튼은 방 패널의 색 테마를 그대로 씁니다.
class _RoomCreateFailedCover extends StatefulWidget {
  const _RoomCreateFailedCover({
    required this.message,
    required this.hasStart,
    required this.onRetry,
    required this.retryBackground,
    required this.retryForeground,
    required this.retryShadow,
  });

  final String? message;
  final bool hasStart;
  final VoidCallback onRetry;
  final Color retryBackground;
  final Color retryForeground;
  final Color retryShadow;

  @override
  State<_RoomCreateFailedCover> createState() => _RoomCreateFailedCoverState();
}

class _RoomCreateFailedCoverState extends State<_RoomCreateFailedCover>
    with SingleTickerProviderStateMixin {
  // 점이 떨어지는 0.4초 + 안내가 차례로 떠오르는 0.5초입니다.
  late final AnimationController _play = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (MediaQuery.disableAnimationsOf(context)) {
        _play.value = 1;
      } else {
        unawaited(_play.forward());
      }
    });
  }

  @override
  void dispose() {
    _play.dispose();
    super.dispose();
  }

  /// [startMs]부터 [MosiMotion.appear] 동안 0.92배·8px 아래에서 떠오릅니다.
  Widget _appear(int startMs, Widget child) => AnimatedBuilder(
    animation: _play,
    child: child,
    builder: (context, child) {
      final total = _play.duration!.inMilliseconds;
      final p = MosiMotion.curve.transform(
        ((_play.value * total - startMs) / MosiMotion.appear.inMilliseconds)
            .clamp(0.0, 1.0),
      );
      return Opacity(
        opacity: p,
        child: Transform.translate(
          offset: Offset(0, MosiMotion.appearRise * (1 - p)),
          child: Transform.scale(
            scale: MosiMotion.appearScale + (1 - MosiMotion.appearScale) * p,
            child: child,
          ),
        ),
      );
    },
  );

  @override
  Widget build(BuildContext context) {
    final theme = MosiColorTheme.of(context);
    final locale = Localizations.maybeLocaleOf(context);
    final white = PlatformPaints.resolve(theme, Colors.white);
    final ink = PlatformPaints.resolve(theme, MosiColors.ink);
    final navy = PlatformPaints.resolve(theme, MosiColors.navy);
    final muted = PlatformPaints.resolve(theme, MosiColors.muted);
    final coral = PlatformPaints.resolve(theme, MosiColors.coral);
    final message = widget.message;
    return ClipRRect(
      key: const Key('room-create-failed-cover'),
      borderRadius: BorderRadius.circular(10),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: ink, width: 3),
        ),
        child: Padding(
          padding: const EdgeInsets.all(23),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final m = _roomQrMetrics(constraints, hasStart: widget.hasStart);
              final center = Offset(
                constraints.maxWidth / 2,
                m.topGap + m.side / 2 - _orbitLift,
              );
              return Stack(
                clipBehavior: Clip.none,
                children: [
                  // 멈춘 로딩 점이 주황으로 바뀌며 아래로 떨어져 사라집니다.
                  AnimatedBuilder(
                    animation: _play,
                    builder: (context, _) {
                      final fall = Curves.easeInCubic.transform(
                        (_play.value * 900 / 400).clamp(0.0, 1.0),
                      );
                      if (fall >= 1) return const SizedBox.shrink();
                      return Stack(
                        clipBehavior: Clip.none,
                        children: [
                          for (var i = 0; i < 4; i++)
                            Builder(
                              builder: (context) {
                                final a = _orbitAngle(0, i);
                                return Positioned(
                                  left:
                                      center.dx +
                                      _orbitRadius * math.cos(a) -
                                      _orbitDot / 2,
                                  top:
                                      center.dy +
                                      _orbitRadius * math.sin(a) -
                                      _orbitDot / 2 +
                                      46 * fall,
                                  child: Opacity(
                                    opacity: 1 - fall,
                                    child: Container(
                                      width: _orbitDot,
                                      height: _orbitDot,
                                      decoration: BoxDecoration(
                                        color: Color.lerp(
                                          navy,
                                          coral,
                                          (fall * 3).clamp(0.0, 1.0),
                                        ),
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                        ],
                      );
                    },
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    top: center.dy - 34,
                    child: Column(
                      children: [
                        _appear(
                          350,
                          Container(
                            width: 60,
                            height: 60,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: coral.withValues(alpha: 0.22),
                              shape: BoxShape.circle,
                              border: Border.all(color: ink, width: 3),
                            ),
                            child: Text(
                              '!',
                              style: MosiFonts.grotesk(
                                locale: locale,
                                size: 30,
                                weight: FontWeight.w700,
                                color: navy,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        _appear(
                          450,
                          Column(
                            children: [
                              Text(
                                GameLocale.select(
                                  ko: '방을 만들지 못했어요',
                                  en: "Couldn't create the room",
                                  zhHans: '无法创建房间',
                                  zhHant: '無法建立房間',
                                ),
                                textAlign: TextAlign.center,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: MosiFonts.sans(
                                  locale: locale,
                                  size: PlatformUiDimensions.text18,
                                  weight: FontWeight.w700,
                                  color: navy,
                                ),
                              ),
                              const SizedBox(height: 8),
                              MosiBalancedText(
                                message?.localized ??
                                    GameLocale.select(
                                      ko: '인터넷 연결을 확인하고 다시 시도해 주세요',
                                      en: 'Check your connection and try again',
                                      zhHans: '请检查网络连接后重试',
                                      zhHant: '請檢查網路連線後再試一次',
                                    ),
                                key: const Key('room-create-error'),
                                textAlign: TextAlign.center,
                                style: MosiFonts.sans(
                                  locale: locale,
                                  size: PlatformUiDimensions.text14,
                                  color: muted,
                                  height: 1.45,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: _appear(
                      550,
                      MosiButton(
                        key: const Key('room-create-retry'),
                        label: context.l10n.retry,
                        onPressed: widget.onRetry,
                        height: PlatformUiDimensions.buttonHeight56,
                        fontSize: PlatformUiDimensions.buttonFontSize18,
                        shadowOffset: PlatformUiDimensions.buttonShadowOffset5,
                        background: widget.retryBackground,
                        foreground: widget.retryForeground,
                        shadowColor: widget.retryShadow,
                        expand: true,
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
