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
import 'package:qr_flutter/qr_flutter.dart';
import 'package:game_kit/recovery/services/controller_room_session_store.dart';

//=======================태블릿 방 카드==============================
// 선반과 게임 상세 오른쪽에 같은 카드가 놓입니다: 위에 QR·방 코드, 가운데
// 플레이어 명단, 아래 시작 버튼.
const _playerMotionDuration = Duration(milliseconds: 260);

/// 새 참가자가 오른쪽 끝에서 미끄러져 들어오는 시간입니다. 자리가 먼저 벌어지고
/// 카드가 그 자리로 부드럽게 감속하며 들어옵니다.
const _playerEntranceDuration = Duration(milliseconds: 560);

/// 초대하기·초기화를 누르면 무늬 덮개가 방 목록 블록을 덮는 시간입니다.
const _roomCoverDuration = Duration(milliseconds: 300);

/// 서버 응답이 오면 덮개가 걷히는 시간입니다. 게임 퇴장 연출의 걷히는 반쪽
/// (전체 960ms의 절반)과 같습니다.
const _roomRevealDuration = Duration(milliseconds: 480);

/// 자리 벌어짐은 들어오기보다 짧게 끝내 카드가 빈자리로 미끄러져 들어가게 합니다.
const _playerSlotOpenDuration = Duration(milliseconds: 300);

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

  Future<void> _resetRoom() async {
    if (_isResetting || provider.isLoading) return;
    setState(() => _isResetting = true);
    try {
      await _runCovered(provider.closeRoom);
    } finally {
      if (mounted) setState(() => _isResetting = false);
    }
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
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final code = provider.roomCode;
    final Widget body;
    if (code == null) {
      body = _EmptyRoom(
        provider: provider,
        runCovered: _runCovered,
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
        MosiBox(
          padding: const EdgeInsets.all(20),
          color: widget.cardColor,
          shadowColor: widget.deep,
          child: DefaultTextStyle(
            style: MosiFonts.sans(
              locale: Localizations.maybeLocaleOf(context),
              color: MosiColors.navy,
            ),
            child: body,
          ),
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
                        color: Colors.white,
                        diamondColor: widget.coverGemColor,
                        dotColor: Colors.transparent,
                        spacing: 34,
                        diamondRadius: 7,
                      ),
                      // 덮였을 때도 방 카드 테두리처럼 보이게 잉크색 테두리를 둡니다.
                      DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: MosiColors.ink, width: 3),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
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
              borderColor: MosiColors.ink,
              shadowColor: shadowColor,
              shadowOffset: 5,
              height: 56,
              fontSize: 18,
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
                            colors: const [
                              Color(0xFFC91F3B),
                              Color(0xFFFF6B62),
                              Color(0xFFE72D42),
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
                            size: 18,
                            weight: FontWeight.w700,
                            color: Colors.white,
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
    required this.resetting,
    required this.onReset,
    required this.primaryBackground,
    required this.primaryForeground,
    required this.primaryShadow,
  });

  final RoomProvider provider;
  final Future<void> Function(Future<void> Function()) runCovered;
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
                    color: MosiColors.navy.withValues(alpha: 0.35),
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
                      size: 12,
                      color: MosiColors.navy,
                      letterSpacing: 2.5,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    context.l10n.members,
                    style: MosiFonts.sans(
                      locale: Localizations.maybeLocaleOf(context),
                      size: 17,
                      weight: FontWeight.w700,
                      color: MosiColors.navy,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        const MosiDashedDivider(),
        const Spacer(),
        Text(
          restoring ? context.l10n.reconnecting : context.l10n.noPlayers,
          textAlign: TextAlign.center,
          style: MosiFonts.sans(
            locale: Localizations.maybeLocaleOf(context),
            size: 18,
            weight: FontWeight.w700,
            color: MosiColors.navy,
          ),
        ),
        const SizedBox(height: 8),
        if (!restoring)
          Text(
            context.l10n.roomInviteHint,
            textAlign: TextAlign.center,
            style: MosiFonts.sans(
              locale: Localizations.maybeLocaleOf(context),
              size: 14,
              color: MosiColors.muted,
              height: 1.45,
            ),
          ),
        const Spacer(),
        if (provider.errorMessage != null) ...[
          Text(
            provider.errorMessage!.localized,
            key: const Key('room-create-error'),
            textAlign: TextAlign.center,
            style: MosiFonts.sans(
              locale: Localizations.maybeLocaleOf(context),
              size: 13,
              weight: FontWeight.w600,
              color: MosiColors.red,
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
          onPressed: provider.isLoading
              ? null
              : () => unawaited(runCovered(provider.createRoom)),
          height: 56,
          fontSize: 18,
          shadowOffset: 5,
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
            height: 48,
            expand: true,
          ),
        ],
      ],
    );
  }
}

//=======================방이 열려 있을 때==============================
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
  });

  final Set<String> staticUids;
  final Color resetShadow;
  final bool resetting;
  final VoidCallback onReset;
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
    final emptySlots = maxSlots == null
        ? 0
        : math.max(0, maxSlots! - players.length);
    return LayoutBuilder(
      builder: (context, constraints) {
        // QR은 패널 폭과 높이에 맞춘 크기로 가운데에 둡니다.
        // 위 간격은 좌우 간격과 같게 두되 28을 넘지 않습니다.
        // 참가자 수가 아니라 기기 크기만으로 계산해, 입장할 때마다 QR과
        // 명단이 움직이지 않도록 합니다. 낮은 태블릿에서도 네 줄을 먼저
        // 확보하고 남는 높이만 QR에 사용합니다.
        final short =
            constraints.maxHeight.isFinite && constraints.maxHeight < 560;
        final dense =
            constraints.maxHeight.isFinite && constraints.maxHeight < 500;
        final codeSize = dense ? 28.0 : (short ? 32.0 : 40.0);
        final rowHeight = dense ? _densePlayerRowHeight : _playerRowHeight;
        final rowGap = dense ? _densePlayerRowGap : _playerRowGap;
        final playerListHeight = (rowHeight + rowGap) * _visiblePlayerRows;
        final wanted = constraints.maxWidth >= 240 ? 176.0 : 148.0;
        var topGap = short
            ? 0.0
            : math.max(
                0.0,
                math.min(28.0, (constraints.maxWidth - wanted) / 2),
              );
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
            (start == null ? 0 : 68) +
            measuredVerticalOverhead;
        final byHeight = constraints.maxHeight.isFinite
            ? constraints.maxHeight - below - topGap
            : double.infinity;
        final side = math.max(
          48.0,
          math.min(math.min(wanted, constraints.maxWidth), byHeight),
        );
        if (!short) {
          topGap = math.max(
            0.0,
            math.min(28.0, (constraints.maxWidth - side) / 2),
          );
        }
        return _buildBody(
          context,
          capacity,
          emptySlots,
          side,
          topGap,
          codeSize,
          rowHeight,
          rowGap,
        );
      },
    );
  }

  Widget _buildBody(
    BuildContext context,
    int capacity,
    int emptySlots,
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
                onTap: () => _showRoomQrOverlay(context, roomCode),
                // 방이 생기면 코드 글자 뒤에 QR이 나타나고, 누르면 현재
                // 화면 위에 전체 화면 QR 안내를 엽니다.
                child: _QrEntrance(
                  roomCode: roomCode,
                  child: RoomQrCard(
                    roomCode: roomCode,
                    size: side,
                    framed: false,
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Center(
          child: _CopyableRoomCode(
            roomCode: roomCode,
            fontSize: codeSize,
            alignment: Alignment.center,
            staggered: true,
          ),
        ),
        const SizedBox(height: 14),
        const MosiDashedDivider(),
        const SizedBox(height: 14),
        Wrap(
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
                    size: 17,
                    weight: FontWeight.w700,
                    color: MosiColors.navy,
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  '${players.length} / $capacity',
                  style: MosiFonts.grotesk(
                    locale: Localizations.maybeLocaleOf(context),
                    size: 15,
                    color: MosiColors.navy,
                  ),
                ),
              ],
            ),
            MosiButton(
              key: const Key('room-reset-button'),
              label: resetting ? context.l10n.resetting : context.l10n.reset,
              variant: MosiButtonVariant.outline,
              foreground: MosiColors.navy,
              shadowColor: resetShadow,
              height: 34,
              fontSize: 13,
              radius: 999,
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
        if (provider.errorMessage != null && players.isEmpty) ...[
          const SizedBox(height: 8),
          Text(
            provider.errorMessage!.localized,
            style: MosiFonts.sans(
              locale: Localizations.maybeLocaleOf(context),
              size: 13,
              weight: FontWeight.w600,
              color: MosiColors.red,
            ),
          ),
        ],
        const SizedBox(height: 10),
        Expanded(
          child: !showActiveRoom && emptySlots == 0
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
                      size: 14,
                      weight: FontWeight.w600,
                      color: MosiColors.muted,
                      height: 1.45,
                    ),
                  ),
                )
              : _AnimatedPlayerList(
                  provider: provider,
                  players: players,
                  emptySlots: emptySlots,
                  staticUids: staticUids,
                  rowHeight: rowHeight,
                  rowGap: rowGap,
                ),
        ),
        if (start != null) ...[const SizedBox(height: 12), start!],
      ],
    );
  }
}

class _AnimatedPlayerList extends StatefulWidget {
  const _AnimatedPlayerList({
    required this.provider,
    required this.players,
    required this.emptySlots,
    required this.staticUids,
    required this.rowHeight,
    required this.rowGap,
  });

  final RoomProvider provider;
  final List<RoomPlayer> players;
  final int emptySlots;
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
        SliverList.builder(
          itemCount: widget.emptySlots,
          itemBuilder: (context, index) => Padding(
            padding: EdgeInsets.only(bottom: widget.rowGap),
            child: _EmptySeatRow(height: widget.rowHeight),
          ),
        ),
      ],
    );
  }
}

class _EmptySeatRow extends StatelessWidget {
  const _EmptySeatRow({required this.height});

  final double height;

  @override
  Widget build(BuildContext context) {
    return MosiDashedBorder(
      color: MosiColors.navyFaint,
      child: Container(
        height: height,
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: Text(
          GameLocale.select(
            ko: '빈 자리',
            en: 'Empty seat',
            zhHans: '空位',
            zhHant: '空位',
          ),
          style: MosiFonts.sans(
            locale: Localizations.maybeLocaleOf(context),
            size: 14,
            weight: FontWeight.w600,
            color: MosiColors.navyDim,
          ),
        ),
      ),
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

Future<void> _showRoomQrOverlay(BuildContext context, String roomCode) {
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: GameLocale.select(
      ko: 'QR 전체화면 닫기',
      en: 'Close full-screen QR code',
      zhHans: '关闭全屏二维码',
      zhHant: '關閉全螢幕 QR Code',
    ),
    barrierColor: const Color(0xE60E0A3D),
    transitionDuration: const Duration(milliseconds: 220),
    pageBuilder: (context, _, _) => Material(
      // showGeneralDialog의 페이지는 Scaffold 밖에서 그려질 수 있으므로
      // 투명 Material로 감싸 앱의 경고용 텍스트 장식이 상속되지 않게 합니다.
      type: MaterialType.transparency,
      child: SafeArea(child: _FullScreenRoomQr(roomCode: roomCode)),
    ),
    transitionBuilder: (context, animation, _, child) => FadeTransition(
      opacity: CurvedAnimation(
        parent: animation,
        curve: Curves.easeOut,
        reverseCurve: Curves.easeIn,
      ),
      child: child,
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
            child: IconButton(
              key: const Key('full-screen-room-qr-close'),
              tooltip: GameLocale.select(
                ko: 'QR 전체화면 닫기',
                en: 'Close full-screen QR code',
                zhHans: '关闭全屏二维码',
                zhHant: '關閉全螢幕 QR Code',
              ),
              icon: const Icon(
                Icons.close_rounded,
                color: MosiColors.white,
                size: 34,
              ),
              iconSize: 56,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints.tightFor(width: 56, height: 56),
              onPressed: () => Navigator.of(context).pop(),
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
                      size: 14,
                      weight: FontWeight.w700,
                      color: MosiColors.white.withValues(alpha: 0.72),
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
                      size: 15,
                      weight: FontWeight.w600,
                      color: MosiColors.white.withValues(alpha: 0.72),
                    ),
                  ),
                  const SizedBox(height: 6),
                  _CopyableRoomCode(
                    roomCode: roomCode,
                    fontSize: 88,
                    alignment: Alignment.center,
                    color: MosiColors.white,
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
                      size: 16,
                      color: MosiColors.white.withValues(alpha: 0.72),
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
        color: MosiColors.white,
        border: Border.all(color: MosiColors.ink, width: 4),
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
                          ? MosiColors.navy
                          : MosiColors.navyDim,
                    ),
                  ),
                ),
              ),
              SizedBox(width: itemGap),
              SizedBox(
                width: compact ? 30 : 36,
                height: compact ? 30 : 36,
                child: widget.isRemoving
                    ? const Padding(
                        padding: EdgeInsets.all(7),
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : IconButton(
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
                          color: MosiColors.muted,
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
              duration: const Duration(milliseconds: 180),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: MosiColors.white,
                border: Border.all(
                  color: connected ? MosiColors.ink : MosiColors.red,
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
              duration: const Duration(milliseconds: 220),
              curve: showDot ? Curves.easeOutBack : Curves.easeIn,
              child: Container(
                width: size * .37,
                height: size * .37,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: MosiColors.red,
                  border: Border.all(color: MosiColors.ink, width: 2),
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
  });

  final String roomCode;
  final double size;

  /// false면 검정 테두리 대신 연보라 얇은 테두리로 그립니다(로비 방 패널).
  final bool framed;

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
              color: Colors.white,
              border: framed
                  ? Border.all(color: MosiColors.ink, width: 3)
                  : Border.all(color: const Color(0xFFE2DBFD), width: 2),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                QrImageView(
                  data: roomCode,
                  padding: EdgeInsets.zero,
                  errorCorrectionLevel: QrErrorCorrectLevel.H,
                  eyeStyle: const QrEyeStyle(
                    eyeShape: QrEyeShape.square,
                    color: MosiColors.navy,
                  ),
                  dataModuleStyle: const QrDataModuleStyle(
                    dataModuleShape: QrDataModuleShape.square,
                    color: MosiColors.navy,
                  ),
                ),
                // 오류 정정 H 단계라 가운데를 가려도 읽힙니다.
                Container(
                  key: const Key('room-qr-logo'),
                  width: clearSpace,
                  height: clearSpace,
                  color: Colors.white,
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
      color: color,
      letterSpacing: letterSpacing ?? fontSize * 0.18,
      height: 1,
    );
    return Semantics(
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
