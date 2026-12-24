// [player_layout_editor.dart] 는 태블릿에서 플레이어 자리 배치를 편집하는 화면을 구성하는 파일이다.
//
// - [Package] : 게임 공통 기반
// - [PlayerLayout] : 태블릿의 플레이어 자리 배치와 편집 규칙을 관리함
//
// 즉, 인원과 기기 크기에 맞춰 자리를 안정적으로 배치하기 위해 필요한 파일이다.

// ========================[ import ]==========================
import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:game_kit/sound/app_sounds.dart';
import 'package:game_kit/sound/sound_effects.dart';
import 'package:game_kit/core/layout/app_system_ui.dart';
import 'package:game_kit/player_layouts/models/player_layout.dart';
import 'package:game_kit/player_layouts/services/player_slot_positions.dart';
import 'package:game_kit/player_layouts/widgets/player_layout_skin.dart';
import 'package:game_kit/tablet/widgets/game_setup_back_button.dart';
import 'package:game_kit/phone/widgets/game_action_tour.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:game_kit/mosi_ui/mosi_game_art.dart';
import 'package:game_kit/localization/game_locale.dart';

// ============================================================

typedef PlayerLayoutPrepared =
    Future<bool> Function(PlayerLayoutModel playerLayout);
typedef PlayerLayoutCompleted = void Function(PlayerLayoutModel playerLayout);
typedef PlayerLayoutCancelled = Future<bool> Function();

/// 자리 카드에서는 짧은 닉네임이 한눈에 읽히는 것이 우선입니다. 카드 폭보다
/// 시스템 글자 배율이 커져도 세 글자 이름이 `글…`처럼 잘리지 않게 하고,
/// 더 긴 이름만 앞 세 글자 뒤에 줄임표를 붙입니다.
String _seatCardNickname(String nickname) {
  final trimmed = nickname.trim();
  final characters = trimmed.runes.toList(growable: false);
  if (characters.length <= 3) return trimmed;
  return '${String.fromCharCodes(characters.take(3))}…';
}

/// 화면 낭독기가 읽는 자리 카드 이름입니다.
String _seatCardLabel(
  PlayerLayoutPlayer player,
  int seatNumber,
  MosiSeatTeamSide? team,
  int teamSeatNumber,
) => team == null
    ? GameLocale.select(
        ko: '$seatNumber번 자리 ${player.nickname}',
        en: 'Seat $seatNumber, ${player.nickname}',
        zhHans: '$seatNumber 号座位，${player.nickname}',
        zhHant: '$seatNumber 號座位，${player.nickname}',
      )
    : GameLocale.select(
        ko: '${team.name} $teamSeatNumber번 자리 ${player.nickname}',
        en: '${team.name}, seat $teamSeatNumber, ${player.nickname}',
        zhHans: '${team.name} $teamSeatNumber 号座位，${player.nickname}',
        zhHant: '${team.name} $teamSeatNumber 號座位，${player.nickname}',
      );

/// 자리 배치 완료 연출에서 의자가 좌석 순서대로 진입하도록 만든 진행률입니다.
///
/// 각 의자는 전체 타임라인의 24% 동안 이동하고, 남은 의자 구간을 좌석 수에
/// 맞춰 시작 시간차로 나눕니다. 마지막 의자는 타임라인 1.0에 도착합니다.
double chairEntranceProgress({
  required double timeline,
  required int seatIndex,
  required int seatCount,
}) {
  if (seatCount <= 0 || seatIndex < 0 || seatIndex >= seatCount) return 0;
  const sequenceStart = 0.52;
  const moveDuration = 0.24;
  final stagger = seatCount == 1
      ? 0.0
      : (1 - sequenceStart - moveDuration) / (seatCount - 1);
  final start = sequenceStart + stagger * seatIndex;
  return Interval(
    start,
    start + moveDuration,
    curve: Curves.easeOutCubic,
  ).transform(timeline.clamp(0.0, 1.0));
}

/// 2~6명의 플레이어 자리를 하나의 화면에서 배치하는 편집기입니다.
class PlayerLayoutEditor extends StatefulWidget {
  PlayerLayoutEditor({
    super.key,
    required this.initialLayout,
    required this.onPrepare,
    required this.onComplete,
    required this.onCancel,
    required this.tableColor,
    this.tableBackgroundImage,
    this.tableImage,
    this.chairImage,
    this.tableBuilder,
    this.chairBuilder,
    this.seatTheme = MosiSeatTheme.fallback,
    this.zoomHandoff = true,
    this.tabletMarkerQuarterTurns = 0,
    this.showSeatLayoutTools = true,
    this.edgeMargin,
    this.previousLayout,
    this.slotPositionsBuilder,
    this.tourViewerUid,
    this.showShuffleButton = true,
    this.showSeatLayoutModeButton = true,
    this.skin,
  }) : assert(
         initialLayout.playerCount >= 2 && initialLayout.playerCount <= 12,
         '지원하는 플레이어 수는 2~12명입니다.',
       );

  final PlayerLayoutModel initialLayout;

  /// 지난 게임에서 쓴 자리 배치입니다. 유효하면 화면 진입 시 기본 배치로
  /// 사용합니다. 새 참가자가 있으면 [initialLayout]을 그대로 씁니다.
  final PlayerLayoutModel? previousLayout;

  /// 게임 규칙상 좌석이 특정 면에 놓여야 할 때 쓰는 좌표 계산기입니다.
  /// 생략하면 모든 게임이 사용하던 공용 원형 좌표를 그대로 사용합니다.
  final SeatingCardPositionsBuilder? slotPositionsBuilder;

  /// 자리 바꾸기 안내를 본 진행자를 구분하는 UID입니다. 없으면 안내를 띄우지
  /// 않습니다.
  final String? tourViewerUid;

  /// 자리 배치 상단의 `섞기` 버튼을 표시할지입니다.
  ///
  /// 게임별 자리 규칙에서 임의 섞기를 허용하지 않을 때 false로 끕니다.
  final bool showShuffleButton;

  /// 자리 배치 상단의 `모서리 자리 / 면 자리` 전환 버튼을 표시할지입니다.
  ///
  /// false여도 전달받은 초기 [PlayerLayoutModel.seatLayoutMode]는 유지됩니다.
  final bool showSeatLayoutModeButton;

  final PlayerLayoutPrepared onPrepare;
  final PlayerLayoutCompleted onComplete;
  final PlayerLayoutCancelled onCancel;

  /// false면 착석 연출 뒤 테이블 확대(줌) 없이 바로 [onComplete]를 부릅니다.
  /// 게임이 자기 입장 연출(예: 윷놀이 창호문)을 따로 쓸 때 끕니다.
  final bool zoomHandoff;

  /// 가운데 '태블릿' 표시를 시계 방향으로 돌릴 횟수(90도 단위)입니다.
  final int tabletMarkerQuarterTurns;

  /// 상단의 '섞기'·'모서리 자리' 버튼을 보일지입니다. 기본값은 보임입니다.
  ///
  /// false면 두 버튼을 숨기고 자리 방식도 바꿀 수 없으므로, 지난 게임에 저장된
  /// 방식 대신 게임 기본 방식([slotPositionsBuilder]가 있으면 면 자리)으로
  /// 고정합니다. 안내 알약은 대기실 버튼 폭만큼 양쪽을 똑같이 비워 화면
  /// 가운데에 두고, 좁은 화면에서는 문구를 자르지 않고 글자를 줄입니다.
  final bool showSeatLayoutTools;

  /// 대기실 버튼(왼쪽)과 설정 완료 버튼(오른쪽·아래)의 화면 가장자리 여백입니다.
  ///
  /// null이면 기존 여백(대기실 16, 설정 완료 안전 영역 안쪽 28)을 씁니다.
  /// 값을 주면 두 버튼 모두 화면 가장자리에서 이 값만큼 떨어지고, 시스템
  /// 영역(홈 바 등)이 더 크면 그만큼 띄웁니다.
  final double? edgeMargin;

  /// 설정 완료 연출에서 중앙 테이블에 쓰는 바탕색입니다. [tableBackgroundImage]가
  /// 없거나 아직 안 그려졌을 때를 대비한 입장할 게임의 배경 이미지와 같은 톤입니다.
  final Color tableColor;

  /// 테이블에 입힐 게임 배경 이미지입니다. 다음 게임 화면과 같은 이미지를 넘기면
  /// 테이블이 확대될 때 이질감 없이 게임 화면으로 이어집니다.
  final ImageProvider? tableBackgroundImage;

  /// 위에서 내려다본 테이블 이미지입니다. 주어지면 [tableColor]로 그리던 원형
  /// 테이블 대신 이 이미지를 씁니다.
  final ImageProvider? tableImage;

  /// 위에서 내려다본 의자 이미지입니다. 등받이가 위, 앉는 방향이 아래를 향하는
  /// 그림을 기준으로 각 자리에서 테이블 중심을 바라보도록 회전시킵니다.
  final ImageProvider? chairImage;

  /// 테이블을 위젯으로 그립니다. null을 돌려주면 [tableImage]·[tableColor]를 씁니다.
  final Widget? Function(BuildContext context)? tableBuilder;

  /// 각 자리의 의자를 위젯으로 그립니다(회전 없음). null을 돌려주면
  /// [chairImage] 또는 기본 의자 아이콘을 씁니다.
  final Widget? Function(BuildContext context, int seatIndex)? chairBuilder;

  /// 시안(SeatSync)의 게임별 색입니다. 플랫폼이 게임 id로 골라 넘깁니다.
  final MosiSeatTheme seatTheme;

  /// 플랫폼이 자기 디자인으로 화면을 그릴 때 넘깁니다. 없으면 기존 모습입니다.
  final PlayerLayoutSkin? skin;

  @override
  State<PlayerLayoutEditor> createState() => _PlayerLayoutEditorState();
}

class _PlayerLayoutEditorState extends State<PlayerLayoutEditor>
    with TickerProviderStateMixin {
  /// 디자인 기준 화면 폭입니다(Figma tablet-screen-8-seating-*: 1280x800).
  static const double _designBoardWidth = 1280;

  //=======================자리 바꾸기 안내==============================
  /// 카드를 끌어 자리를 바꿀 수 있다는 것을 한 번만 보여 주는 시계입니다.
  ///
  /// 모델은 건드리지 않고 그리기 위치만 잠깐 옮겨, 두 카드가 서로 자리를
  /// 바꿨다가 제자리로 돌아옵니다. 어둠은 카드 아래 한 겹으로 깔고 불빛은
  /// 카드에 붙여, 카드가 떠난 자리에 빛이 남지 않습니다.
  /// 디자인: Claude Design '모시겜 조작 안내 모션 · 화면이 스스로'.
  late final AnimationController _tour = AnimationController(
    vsync: this,
    // 자리 이동 안내가 너무 급하게 지나가지 않도록 전체 2초로 재생합니다.
    duration: const Duration(milliseconds: 2000),
  );
  bool _tourAsked = false;
  String? _tourViewerUid;

  /// 안내에서 자리를 바꿔 보이는 두 좌석입니다.
  static const _tourSlotA = 0;
  static const _tourSlotB = 1;

  /// 진행자 계정별로 이 태블릿에서 한 번만 보여 줍니다.
  static const _tourKey = 'seating';

  /// 안내 문구 알약의 높이입니다(디자인 696x48).
  static const double _bannerHeight = 48;

  /// 버튼을 숨긴 화면에서 대기실 버튼과 안내 알약 사이 최소 간격입니다
  /// (시안: 버튼 끝 약 126 → 알약 영역 150).
  static const double _hintGap = 24;

  /// 가운데 태블릿 자리 표시의 크기입니다(디자인 300x200).
  static const Size _tabletMarkerSize = Size(300, 200);

  /// 인원에 따라 카드가 세 단계로 작아집니다(디자인 4·6인 / 9인 / 12인).
  _SeatCardMetrics _metricsFor(Size boardSize) {
    final skin = widget.skin;
    if (skin != null) {
      return _SeatCardMetrics.large.resized(
        skin.cardSize(boardSize, _playerCount),
      );
    }
    final base = switch (_playerCount) {
      <= 6 => _SeatCardMetrics.large,
      <= 9 => _SeatCardMetrics.medium,
      _ => _SeatCardMetrics.small,
    };
    // 1280보다 좁은 태블릿에서도 화면 대비 같은 비율로 보이게 줄입니다.
    return base.scaled((boardSize.width / _designBoardWidth).clamp(0.72, 1.15));
  }

  /// 카드 중심이 이만큼 가까워지면 자리를 맞바꿉니다. 카드가 작아질수록
  /// 자리 간격도 좁아지므로 카드 너비에 비례합니다.
  double _swapTriggerDistance(Size cardSize) => cardSize.width * 0.6;

  /// 테이블 크기에 비례해 어느 화면에서도 같은 비율로 보이게 합니다.
  double _chairSizeFor(Size boardSize) =>
      (_tableDiameter(boardSize) * 0.34).clamp(72.0, 170.0);
  static const Duration _zoomHold = Duration(milliseconds: 250);

  /// 모서리·면 배치를 바꿀 때 이름 카드가 테이블 둘레를 따라 도는 시간입니다.
  static const Duration _layoutModeTransitionDuration = Duration(
    milliseconds: 650,
  );

  // 입장 연출(블록 퇴장 → 테이블 등장 → 의자 착석)은 [_entranceController]로,
  // 그 뒤 테이블로 카메라가 줌인해 화면이 게임 배경색으로 가득 차는 연출은
  // 별도의 [_zoomController]로 재생합니다. 둘을 분리해야 착석이 끝난 뒤 잠깐
  // 멈춰 있다가(=_zoomHold) 줌인을 시작할 수 있습니다.
  /// 입장 연출 2.3초 안의 시각(초)입니다. 시안 SeatSync의 타임라인을 따릅니다.
  static const double _entranceSeconds = 1.6;

  /// [start]초부터 [duration]초 동안의 진행률(0~1)입니다.
  double _phase(
    double t,
    double start,
    double duration, [
    Curve curve = Curves.linear,
  ]) {
    final seconds = t * _entranceSeconds;
    return curve.transform(((seconds - start) / duration).clamp(0.0, 1.0));
  }

  /// 좌석 순서에 따른 시간차(초)입니다. 첫 의자는 0.4초, 마지막 의자는 0.95초에
  /// 나타나기 시작해 1.5초 안에 모두 자리를 잡습니다.
  double _seatDelay(int seatIndex) {
    if (_playerCount <= 1) return 0.4;
    return 0.4 + 0.55 * seatIndex / (_playerCount - 1);
  }

  late List<int> _playerSlotIndexes;
  late SeatLayoutMode _seatLayoutMode;

  List<Offset> _slotPositions = const [];
  final Map<int, Offset> _draggingPositions = {};
  late final AnimationController _entranceController;
  late final AnimationController _zoomController;
  late final AnimationController _layoutModeController;
  late final Listenable _transitionAnimation;

  /// 모서리·면 전환 직전의 좌석 위치입니다. 새 좌표와 함께 원호를 계산합니다.
  List<Offset>? _layoutTransitionFrom;
  double _layoutTransitionAngle = 0;

  int? _draggingPlayerIndex;
  int? _hoveredSlotIndex;

  /// 눌러서 고른 자리입니다. 다른 자리를 누르면 두 자리를 맞바꿉니다.
  int? _selectedSlotIndex;
  final math.Random _random = math.Random();
  bool _isCompleting = false;
  bool _isCancelling = false;
  bool _handedOffToGame = false;

  int get _playerCount => widget.initialLayout.playerCount;

  /// 화면에 처음 보일 자리 방식입니다.
  ///
  /// 자리 방식 버튼을 숨긴 게임은 바꿀 방법이 없으므로, 지난 게임에 저장된
  /// 방식과 관계없이 게임 기본 방식으로 고정합니다.
  SeatLayoutMode _resolveSeatLayoutMode() {
    final fallback = widget.slotPositionsBuilder == null
        ? SeatLayoutMode.corners
        : SeatLayoutMode.sides;
    if (!widget.showSeatLayoutTools) return fallback;
    return widget.previousLayout?.seatLayoutMode ??
        widget.initialLayout.seatLayoutMode ??
        fallback;
  }

  @override
  void initState() {
    super.initState();
    _playerSlotIndexes = List<int>.from(
      _resolvePreviousSlots() ?? widget.initialLayout.seatIndexes,
    );
    _seatLayoutMode = _resolveSeatLayoutMode();
    _entranceController = AnimationController(
      vsync: this,
      // 테이블 뒤에 의자가 좌석 순서대로 충분한 시간차를 두고 들어옵니다.
      duration: const Duration(milliseconds: 1600),
    );
    _zoomController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );
    _layoutModeController = AnimationController(
      vsync: this,
      duration: _layoutModeTransitionDuration,
      value: 1,
    );
    _transitionAnimation = Listenable.merge([
      _entranceController,
      _zoomController,
      _layoutModeController,
    ]);
    unawaited(_maybeStartSeatTour());
  }

  @override
  void didUpdateWidget(covariant PlayerLayoutEditor oldWidget) {
    super.didUpdateWidget(oldWidget);
    // 같은 자리에서 참가자 수가 바뀌면 좌석표를 다시 만듭니다. 이전 좌석표를
    // 그대로 쓰면 자리 번호가 범위를 벗어나 화면이 깨집니다.
    if (oldWidget.initialLayout.playerCount !=
        widget.initialLayout.playerCount) {
      _playerSlotIndexes = List<int>.from(
        _resolvePreviousSlots() ?? widget.initialLayout.seatIndexes,
      );
      _seatLayoutMode = _resolveSeatLayoutMode();
      _draggingPositions.clear();
      _draggingPlayerIndex = null;
      _hoveredSlotIndex = null;
      _layoutTransitionFrom = null;
      _layoutModeController.value = 1;
    }
  }

  @override
  void dispose() {
    _tour.dispose();
    _entranceController.dispose();
    _zoomController.dispose();
    _layoutModeController.dispose();
    if (!_handedOffToGame) {
      //================상태바 표시=================
      // 태블릿 로비도 같은 전체 화면 영역을 쓰므로 시스템 바를 다시 켜지 않습니다.
      unawaited(AppSystemUi.enterTabletPlatformFullscreen());
    }
    super.dispose();
  }

  //=======================자리 바꾸기 안내==============================
  /// 화면이 열리면 아직 안 본 진행자에게 안내를 바로 돌립니다.
  Future<void> _maybeStartSeatTour() async {
    if (_tourAsked) return;
    _tourAsked = true;
    if (_playerCount < 2) return;
    final uid = widget.tourViewerUid ?? '';
    if (uid.isEmpty) return;
    _tourViewerUid = uid;
    if (await GameTourSeenStore.isSeen(uid, _tourKey)) return;
    if (!mounted) return;
    if (_isCompleting || _draggingPlayerIndex != null) return;
    _tour.forward(from: 0).whenComplete(_stopSeatTour);
  }

  /// 카드에 손이 닿거나 안내가 다 돌면 멈추고 본 것으로 남깁니다.
  void _stopSeatTour() {
    if (!_tourAsked) return;
    final wasOn = _tour.isAnimating || _tour.value > 0;
    _tour.stop();
    _tour.value = 0;
    if (!wasOn) return;
    final uid = _tourViewerUid;
    if (uid != null) unawaited(GameTourSeenStore.markSeen(uid, _tourKey));
    if (mounted) setState(() {});
  }

  /// 안내에서 카드가 잠깐 가 있는 위치입니다.
  ///
  /// 카드의 색·크기·그림자는 바꾸지 않고 그리기 위치만 옮깁니다. 실제 좌석
  /// 번호도 바뀌지 않습니다.
  Offset _seatTourShift(int slotIndex, Size boardSize) {
    final t = _tour.value;
    if (t == 0 || _slotPositions.length <= _tourSlotB) return Offset.zero;
    final partner = switch (slotIndex) {
      _tourSlotA => _tourSlotB,
      _tourSlotB => _tourSlotA,
      _ => null,
    };
    if (partner == null) return Offset.zero;

    double span(double from, double to) =>
        ((t - from) / (to - from)).clamp(0.0, 1.0);

    final from = _slotPositions[slotIndex];
    final to = _slotPositions[partner];
    final delta = Offset(
      (to.dx - from.dx) * boardSize.width,
      (to.dy - from.dy) * boardSize.height,
    );
    // 상대 자리로 갔다가 제자리로 돌아옵니다.
    final move = Curves.easeInOutCubic.transform(span(.26, .52));
    final back = Curves.easeInOutCubic.transform(span(.90, 1));
    return delta * (move - move * back);
  }

  void _startDragging(int playerIndex) {
    _play(AppSounds.pick);
    _stopSeatTour();
    final currentSlotIndex = _playerSlotIndexes[playerIndex];

    setState(() {
      _selectedSlotIndex = null;
      _draggingPlayerIndex = playerIndex;
      _hoveredSlotIndex = null;
      _draggingPositions[playerIndex] = _slotPositions[currentSlotIndex];
    });
  }

  /// 카드를 눌러 고르고, 다른 카드를 눌러 맞바꿉니다(시안). 끌어서 옮기기도
  /// 그대로 쓸 수 있습니다.
  void _tapPlayer(int playerIndex) {
    if (_isCompleting) return;
    _stopSeatTour();
    final slot = _playerSlotIndexes[playerIndex];
    final selected = _selectedSlotIndex;
    if (selected == null) {
      _play(AppSounds.pick);
      setState(() => _selectedSlotIndex = slot);
      return;
    }
    if (selected == slot) {
      setState(() => _selectedSlotIndex = null);
      return;
    }
    _play(AppSounds.swap);
    final selectedPlayer = _playerSlotIndexes.indexOf(selected);
    setState(() {
      if (selectedPlayer != -1) _playerSlotIndexes[selectedPlayer] = slot;
      _playerSlotIndexes[playerIndex] = selected;
      _selectedSlotIndex = null;
    });
  }

  List<int>? _resolvePreviousSlots() {
    final previous = widget.previousLayout;
    if (previous == null || previous.playerCount != _playerCount) return null;
    final slots = <int>[];
    for (final player in widget.initialLayout.players) {
      final seat = previous.playerByUid(player.uid)?.seatIndex;
      if (seat == null) return null;
      slots.add(seat);
    }
    final unique = slots.toSet();
    if (unique.length != _playerCount ||
        unique.any((seat) => seat < 0 || seat >= _playerCount)) {
      return null;
    }
    return List<int>.unmodifiable(slots);
  }

  void _shuffle() {
    if (_isCompleting || _layoutModeController.isAnimating) return;
    final slots = List<int>.generate(_playerCount, (index) => index)
      ..shuffle(_random);
    setState(() {
      _playerSlotIndexes = slots;
      _selectedSlotIndex = null;
    });
  }

  void _toggleSeatLayoutMode() {
    if (_isCompleting ||
        _layoutModeController.isAnimating ||
        _slotPositions.length != _playerCount) {
      return;
    }
    _layoutTransitionFrom = List<Offset>.unmodifiable(_slotPositions);
    final nextMode = _seatLayoutMode == SeatLayoutMode.corners
        ? SeatLayoutMode.sides
        : SeatLayoutMode.corners;
    _layoutTransitionAngle =
        (nextMode == SeatLayoutMode.sides ? 1 : -1) * math.pi / _playerCount;
    setState(() {
      _seatLayoutMode = nextMode;
      _selectedSlotIndex = null;
      _draggingPositions.clear();
    });
    _layoutModeController.forward(from: 0);
  }

  Future<void> _cancel() async {
    if (_isCompleting || _isCancelling || !mounted) return;
    setState(() => _isCancelling = true);
    final canLeave = await widget.onCancel();
    if (!mounted) return;
    if (canLeave) {
      Navigator.of(context).pop();
      return;
    }
    setState(() => _isCancelling = false);
  }

  void _movePlayer({
    required int playerIndex,
    required DragUpdateDetails details,
    required Size boardSize,
    required Size cardSize,
  }) {
    final currentPosition =
        _draggingPositions[playerIndex] ??
        _slotPositions[_playerSlotIndexes[playerIndex]];

    final maxX = math.max(0.0, 1 - (cardSize.width / boardSize.width));
    final maxY = math.max(0.0, 1 - (cardSize.height / boardSize.height));
    final nextPosition = Offset(
      (currentPosition.dx + details.delta.dx / boardSize.width).clamp(0, maxX),
      (currentPosition.dy + details.delta.dy / boardSize.height).clamp(0, maxY),
    );

    setState(() {
      _draggingPositions[playerIndex] = nextPosition;
    });

    _checkNearbySlot(
      playerIndex: playerIndex,
      draggingPosition: nextPosition,
      boardSize: boardSize,
      cardSize: cardSize,
    );
  }

  void _checkNearbySlot({
    required int playerIndex,
    required Offset draggingPosition,
    required Size boardSize,
    required Size cardSize,
  }) {
    final draggedCenter = Offset(
      draggingPosition.dx * boardSize.width + cardSize.width / 2,
      draggingPosition.dy * boardSize.height + cardSize.height / 2,
    );
    final currentSlotIndex = _playerSlotIndexes[playerIndex];
    final trigger = _swapTriggerDistance(cardSize);

    int? nearbySlotIndex;
    double nearestDistance = double.infinity;

    for (var slotIndex = 0; slotIndex < _slotPositions.length; slotIndex++) {
      if (slotIndex == currentSlotIndex) continue;

      final slotPosition = _slotPositions[slotIndex];
      final slotCenter = Offset(
        slotPosition.dx * boardSize.width + cardSize.width / 2,
        slotPosition.dy * boardSize.height + cardSize.height / 2,
      );
      final distance = (draggedCenter - slotCenter).distance;

      if (distance <= trigger && distance < nearestDistance) {
        nearestDistance = distance;
        nearbySlotIndex = slotIndex;
      }
    }

    if (nearbySlotIndex == null) {
      _hoveredSlotIndex = null;
      return;
    }
    if (_hoveredSlotIndex == nearbySlotIndex) return;

    _swapPlayerSlots(
      playerIndex: playerIndex,
      targetSlotIndex: nearbySlotIndex,
    );
    _hoveredSlotIndex = nearbySlotIndex;
  }

  /// 새 디자인(skin)을 입힌 화면에서만 소리를 냅니다.
  void _play(String sound) {
    if (widget.skin != null) SoundEffects.play(context, sound);
  }

  void _swapPlayerSlots({
    required int playerIndex,
    required int targetSlotIndex,
  }) {
    _play(AppSounds.swap);
    final currentSlotIndex = _playerSlotIndexes[playerIndex];
    if (currentSlotIndex == targetSlotIndex) return;

    final targetPlayerIndex = _playerSlotIndexes.indexOf(targetSlotIndex);
    setState(() {
      if (targetPlayerIndex != -1 && targetPlayerIndex != playerIndex) {
        _playerSlotIndexes[targetPlayerIndex] = currentSlotIndex;
      }
      _playerSlotIndexes[playerIndex] = targetSlotIndex;
    });
  }

  void _finishDragging(int playerIndex) {
    setState(() {
      _draggingPositions.remove(playerIndex);
      _draggingPlayerIndex = null;
      _hoveredSlotIndex = null;
    });
  }

  Future<void> _completeSetting() async {
    if (_isCompleting || _layoutModeController.isAnimating) return;
    var handedOffToGame = false;

    final completedLayout = widget.initialLayout
        .updateSeats(_playerSlotIndexes)
        .withSeatLayoutMode(_seatLayoutMode);

    debugPrint('플레이어 자리 번호: ${completedLayout.seatIndexes}');
    setState(() {
      _isCompleting = true;
      _selectedSlotIndex = null;
    });

    try {
      // 게임 화면의 첫 프레임에서 배경 디코딩을 기다리며 검게 보이지 않도록,
      // 자리 배치 연출과 동시에 다음 화면 배경을 메모리에 준비합니다.
      final backgroundReady = _precacheGameBackground();

      // 확정한 좌석의 서버 준비를 착석 연출과 함께 시작합니다. 두 작업의 오류를
      // 즉시 구독하고, 모두 끝나기 전에는 줌이나 게임 화면 전환을 시작하지 않습니다.
      final ready = await Future.wait<bool>([
        Future<bool>.sync(() => widget.onPrepare(completedLayout)),
        () async {
          await _entranceController.forward(from: 0).orCancel;
          if (!mounted) return false;
          await Future<void>.delayed(_zoomHold);
          return mounted;
        }(),
        backgroundReady.then((_) => true),
      ]);
      if (!mounted || ready.any((value) => !value)) return;

      // 4) 서버 상태와 배경이 준비된 뒤에만 줌인하고, 완료 즉시 게임 화면으로
      // 교체합니다. 줌 완료 프레임에서는 네트워크 작업을 절대 기다리지 않습니다.
      if (widget.zoomHandoff) {
        await _zoomController.forward(from: 0).orCancel;
      }
      if (!mounted) return;
      handedOffToGame = true;
      _handedOffToGame = true;
      widget.onComplete(completedLayout);
    } on TickerCanceled {
      // 화면이 닫히면 진행 중이던 연출만 취소합니다. 늦은 서버 결과로 이동하지 않습니다.
    } finally {
      // 준비가 실패한 경우만 다시 배치할 수 있도록 연출을 되돌립니다.
      // pushReplacement를 호출한 직후에는 기존 route가 아직 mounted일 수 있으므로,
      // mounted만 보고 reverse하면 성공한 줌인을 다시 되감아 검은 전환을 만들게 됩니다.
      if (!handedOffToGame && mounted) {
        await _zoomController.reverse();
        if (mounted) await _entranceController.reverse();
        if (mounted) {
          setState(() {
            _isCompleting = false;
          });
        }
      }
    }
  }

  Future<void> _precacheGameBackground() async {
    final background = widget.tableBackgroundImage;
    if (background == null) return;
    try {
      await precacheImage(background, context);
    } catch (error) {
      // 게임 화면 자체에도 배경의 대체 색상이 있으므로 이미지 캐시 실패만으로
      // 서버 게임 시작이나 화면 전환을 막지 않습니다.
      debugPrint('게임 배경 이미지를 미리 준비하지 못했습니다: $error');
    }
  }

  Offset _slotCenterPixel(int slotIndex, Size boardSize, Size cardSize) {
    final normalized = _slotPositions[slotIndex];
    return Offset(
      normalized.dx * boardSize.width + cardSize.width / 2,
      normalized.dy * boardSize.height + cardSize.height / 2,
    );
  }

  double _tableDiameter(Size boardSize) => seatingTableDiameter(boardSize);

  /// 테이블 원이 화면 대각선을 완전히 덮을 때까지 확대하는 데 필요한 배율입니다.
  /// boardSize는 안내 문구·세이프 영역을 뺀 콘텐츠 영역이라, 화면 전체를
  /// 확실히 덮도록 여유를 넉넉히 둡니다.
  double _maxZoomScale(Size boardSize) {
    final diameter = _tableDiameter(boardSize);
    if (diameter <= 0) return 1;
    final diagonal = math.sqrt(
      boardSize.width * boardSize.width + boardSize.height * boardSize.height,
    );
    return (diagonal * 1.35) / diameter;
  }

  @override
  Widget build(BuildContext context) {
    final theme = widget.seatTheme;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_cancel());
      },
      child: Scaffold(
        backgroundColor: widget.skin?.baseColor ?? theme.ground,
        body:
            widget.skin?.buildCanvas(context, _buildStage(theme)) ??
            _buildStage(theme),
      ),
    );
  }

  Widget _buildStage(MosiSeatTheme theme) {
    final skin = widget.skin;
    return LayoutBuilder(
      builder: (context, constraints) {
        final viewport = constraints.biggest;
        final safe = MediaQuery.paddingOf(context);
        final boardTop =
            safe.top +
            GameSetupBackButton.rowPadding.vertical +
            GameSetupBackButton.rowHeight +
            12;
        final boardRect =
            skin?.boardRect(viewport, safe) ??
            Rect.fromLTWH(
              safe.left,
              boardTop,
              viewport.width - safe.horizontal,
              math.max(0, viewport.height - boardTop - safe.bottom),
            );
        return AnimatedBuilder(
          animation: _transitionAnimation,
          builder: (context, _) {
            final t = _entranceController.value;
            final uiOpacity = _isCompleting
                ? 1 - _phase(t, 0, 0.3, Curves.easeIn)
                : 1.0;
            // 배경은 상단 안내줄·안전 여백까지 화면 전체에 그립니다.
            // 버튼과 좌석은 기존 안전 영역과 위치를 유지합니다.
            return Stack(
              fit: StackFit.expand,
              children: [
                if (skin == null)
                  Positioned.fromRect(
                    rect: boardRect,
                    child: Transform.scale(
                      scale: _zoomScaleFor(boardRect.size),
                      child: IgnorePointer(
                        ignoring: true,
                        child: CustomPaint(
                          painter: _DotGridPainter(theme.dots),
                        ),
                      ),
                    ),
                  ),
                if (skin == null && theme.teams != null && _playerCount == 4)
                  _buildTeamBackground(boardRect, theme.teams!),
                _buildWorldBackground(viewport, boardRect, t),
                if (skin != null) ...[
                  Positioned.fromRect(
                    rect: boardRect,
                    child: _buildBoard(boardRect.size, t, uiOpacity),
                  ),
                  Positioned.fill(
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: Opacity(
                        opacity: uiOpacity,
                        child: IgnorePointer(
                          ignoring: _isCompleting,
                          child: skin.buildTopBar(context, _topBarData),
                        ),
                      ),
                    ),
                  ),
                ] else
                  SafeArea(
                    child: Column(
                      children: [
                        Opacity(
                          opacity: uiOpacity,
                          child: IgnorePointer(
                            ignoring: _isCompleting,
                            child: _buildTopBar(theme),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Expanded(
                          child: _buildBoard(boardRect.size, t, uiOpacity),
                        ),
                      ],
                    ),
                  ),
              ],
            );
          },
        );
      },
    );
  }

  PlayerLayoutTopBarData get _topBarData {
    final tools = widget.showSeatLayoutTools;
    final locked = _layoutModeController.isAnimating;
    return PlayerLayoutTopBarData(
      hint: _hint,
      playerCount: _playerCount,
      mode: _seatLayoutMode,
      showShuffle: tools && widget.showShuffleButton,
      showModes: tools && widget.showSeatLayoutModeButton,
      onBack: _isCancelling ? null : () => unawaited(_cancel()),
      onShuffle: locked ? null : _shuffle,
      onMode: locked
          ? null
          : (mode) {
              if (mode != _seatLayoutMode) _toggleSeatLayoutMode();
            },
    );
  }

  String get _hint => _selectedSlotIndex != null
      ? GameLocale.select(
          ko: '바꿀 상대 자리를 눌러 주세요.',
          en: 'Tap the seat to swap with.',
          zhHans: '请选择要交换的座位。',
          zhHant: '請選擇要交換的座位。',
        )
      : GameLocale.select(
          ko: '실제로 앉은 자리에 맞게 캐릭터를 옮겨 주세요.',
          en: 'Move each character to the matching real seat.',
          zhHans: '请将角色移到实际座位。',
          zhHant: '請將角色移到實際座位。',
        );

  Widget _buildTopBar(MosiSeatTheme theme) {
    final hint = _hint;
    final tools = widget.showSeatLayoutTools;
    final pillText = Text(
      hint,
      textAlign: TextAlign.center,
      maxLines: 1,
      overflow: tools ? TextOverflow.ellipsis : TextOverflow.visible,
      style: MosiFonts.sans(
        color: MosiColors.white,
        size: 19,
        weight: FontWeight.w400,
      ),
    );
    // 시안: 최대 696 알약 안에 19px 안내 문구.
    final pill = ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 696),
      child: AnimatedContainer(
        key: const Key('seat-layout-hint-pill'),
        duration: MosiMotion.state,
        height: _bannerHeight,
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 24),
        decoration: BoxDecoration(
          color: theme.pill,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: theme.pillLine, width: 2),
        ),
        // 버튼을 숨긴 화면은 좁은 태블릿에서도 문구를 자르지 않고 줄입니다.
        child: tools
            ? pillText
            : FittedBox(fit: BoxFit.scaleDown, child: pillText),
      ),
    );
    final backButton = MosiButton(
      key: const Key('seat-layout-back'),
      label: '대기실'.localized,
      variant: MosiButtonVariant.outline,
      foreground: MosiColors.white,
      height: 44,
      fontSize: 15,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      leading: const Icon(Icons.chevron_left_rounded),
      // 복귀 route를 즉시 역재생하므로 회전 로딩으로 버튼 폭과
      // 내용이 바뀌지 않게 하고, 중복 입력만 막습니다.
      onPressed: _isCancelling ? null : () => unawaited(_cancel()),
    );
    // 이 줄은 SafeArea 안에 있으므로, 가장자리 여백을 줄 때는 안전 영역을 뺀
    // 나머지만 채웁니다. 안전 영역이 더 크면 안전 영역을 그대로 씁니다.
    final margin = widget.edgeMargin;
    final safe = MediaQuery.paddingOf(context);
    final rowPadding = margin == null
        ? GameSetupBackButton.rowPadding
        : GameSetupBackButton.rowPadding.copyWith(
            left: math.max(0.0, margin - safe.left),
            right: math.max(0.0, margin - safe.right),
          );
    if (!tools) {
      // 화면 가운데와 이 줄 가운데의 차이입니다(좌우 안전 영역이 다를 때).
      final leftEdge = safe.left + rowPadding.left;
      final rightEdge = safe.right + rowPadding.right;
      return Padding(
        padding: rowPadding,
        child: SizedBox(
          height: GameSetupBackButton.rowHeight,
          child: CustomMultiChildLayout(
            delegate: _CenteredHintLayout(
              gap: _hintGap,
              centerShift: (rightEdge - leftEdge) / 2,
            ),
            children: [
              LayoutId(id: _TopBarSlot.back, child: backButton),
              LayoutId(id: _TopBarSlot.hint, child: pill),
            ],
          ),
        ),
      );
    }
    return Padding(
      padding: rowPadding,
      child: SizedBox(
        height: GameSetupBackButton.rowHeight,
        child: Stack(
          alignment: Alignment.center,
          children: [
            // 좌우 버튼과 겹치지 않게 비워 둡니다.
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 120),
              child: pill,
            ),
            Align(alignment: Alignment.centerLeft, child: backButton),
            Align(
              alignment: Alignment.centerRight,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (widget.showShuffleButton)
                    MosiButton(
                      key: const Key('seat-layout-shuffle'),
                      label: '섞기'.localized,
                      variant: MosiButtonVariant.outline,
                      foreground: MosiColors.white,
                      height: 44,
                      fontSize: 15,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      leading: const Icon(Icons.shuffle_rounded),
                      onPressed: _layoutModeController.isAnimating
                          ? null
                          : _shuffle,
                    ),
                  if (widget.showShuffleButton &&
                      widget.showSeatLayoutModeButton)
                    const SizedBox(width: 10),
                  if (widget.showSeatLayoutModeButton)
                    MosiButton(
                      key: const Key('seat-layout-mode-toggle'),
                      label:
                          (_seatLayoutMode == SeatLayoutMode.corners
                                  ? (_playerCount == 2 ? '가로배치' : '면 자리')
                                  : (_playerCount == 2 ? '세로배치' : '모서리 자리'))
                              .localized,
                      variant: MosiButtonVariant.outline,
                      foreground: MosiColors.white,
                      height: 44,
                      fontSize: 15,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      leading: Icon(
                        _seatLayoutMode == SeatLayoutMode.corners
                            ? Icons.splitscreen_rounded
                            : Icons.crop_free_rounded,
                      ),
                      onPressed: _layoutModeController.isAnimating
                          ? null
                          : _toggleSeatLayoutMode,
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 설정 완료 버튼의 판 오른쪽·아래 여백입니다.
  Offset get _doneButtonInset {
    final margin = widget.edgeMargin;
    if (margin == null) return const Offset(28, 28);
    final safe = MediaQuery.paddingOf(context);
    return Offset(
      math.max(0.0, margin - safe.right),
      math.max(0.0, margin - safe.bottom),
    );
  }

  double _zoomScaleFor(Size boardSize) {
    final zoomT = Curves.easeInOutCubic.transform(_zoomController.value);
    return 1 + (_maxZoomScale(boardSize) - 1) * zoomT;
  }

  Widget _buildWorldBackground(Size viewport, Rect boardRect, double t) {
    // 원의 시작점과 줌 축을 실제 테이블 중심에 맞춥니다. 배경 이미지의
    // cover 기준만 콘텐츠 판에서 화면 전체로 넓혀 위아래 띠를 없앱니다.
    final center = boardRect.center;
    final farthestX = math.max(center.dx, viewport.width - center.dx);
    final farthestY = math.max(center.dy, viewport.height - center.dy);
    final radius = math.sqrt(farthestX * farthestX + farthestY * farthestY) + 1;
    final worldT = _phase(t, 0.2, 0.6, const Cubic(0.6, 0, 0.3, 1));
    return Transform.scale(
      scale: _zoomScaleFor(boardRect.size),
      alignment: Alignment(
        2 * center.dx / viewport.width - 1,
        2 * center.dy / viewport.height - 1,
      ),
      child: ClipPath(
        clipper: _CircleRevealClipper(center: center, radius: radius * worldT),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: widget.tableColor,
            image: widget.tableBackgroundImage == null
                ? null
                : DecorationImage(
                    image: widget.tableBackgroundImage!,
                    fit: BoxFit.cover,
                  ),
          ),
        ),
      ),
    );
  }

  Widget _buildBoard(Size boardSize, double t, double uiOpacity) {
    final theme = widget.seatTheme;
    final metrics = _metricsFor(boardSize);
    final skin = widget.skin;
    final base = switch (_seatLayoutMode) {
      SeatLayoutMode.corners => seatingCardTopLeftPositions(
        playerCount: _playerCount,
        boardSize: boardSize,
        cardSize: metrics.size,
      ),
      SeatLayoutMode.sides =>
        (widget.slotPositionsBuilder ?? sideSeatingCardTopLeftPositions)(
          playerCount: _playerCount,
          boardSize: boardSize,
          cardSize: metrics.size,
        ),
    };
    // 게임이 직접 정한 면 좌표는 규칙이므로 스킨이 다듬지 않습니다.
    final ownSlots =
        _seatLayoutMode == SeatLayoutMode.sides &&
        widget.slotPositionsBuilder != null;
    final positions = skin == null || ownSlots
        ? base
        : skin.arrangeSlots(
            positions: base,
            mode: _seatLayoutMode,
            boardSize: boardSize,
            cardSize: metrics.size,
          );
    // 서버의 전략 윷 팀 규칙은 짝수 좌석=청군, 홀수 좌석=백군입니다.
    // 일반 4인 원형 자리의 아래 두 위치만 바꿔 각 팀을 좌우에 모읍니다.
    // 면 자리는 짝수·홀수가 이미 마주 앉아 있어 그대로 둡니다.
    _slotPositions =
        theme.teams != null &&
            _playerCount == 4 &&
            _seatLayoutMode == SeatLayoutMode.corners
        ? [positions[0], positions[1], positions[3], positions[2]]
        : positions;
    final chairSize = _chairSizeFor(boardSize);
    // 배경과 같은 테이블 중심·배율로 확대해 하나의 화면으로 이어집니다.
    return Transform.scale(
      scale: _zoomScaleFor(boardSize),
      child: AnimatedBuilder(
        animation: _tour,
        builder: (context, _) => Stack(
          children: [
            // 마주 앉는 면 자리에서는 카드마다 팀 이름이 있어 묶음 제목을 뺍니다.
            if (theme.teams != null &&
                _playerCount == 4 &&
                _seatLayoutMode == SeatLayoutMode.corners)
              ..._buildTeamHeadings(
                boardSize,
                metrics,
                theme.teams!,
                uiOpacity,
              ),
            if (skin == null) _buildFlatTable(boardSize: boardSize, t: t),
            _buildTable(boardSize: boardSize, t: t),
            if (skin == null)
              _buildTabletMarker(boardSize: boardSize, metrics: metrics, t: t),
            // 자리 바꾸기 안내의 어둠입니다. 카드보다 아래에 깔아, 카드와
            // 불빛이 그 위에서 함께 움직이고 떠난 자리에는 빛이 남지 않습니다.
            if (skin == null && _tourShade > 0)
              Positioned(
                key: const Key('seat-layout-tour-shade'),
                left: 0,
                top: 0,
                width: boardSize.width,
                height: boardSize.height,
                child: IgnorePointer(
                  child: ColoredBox(
                    color: const Color(
                      0xFF080402,
                    ).withValues(alpha: .78 * _tourShade),
                  ),
                ),
              ),
            _buildSeatTourArrow(
              boardSize: boardSize,
              cardSize: metrics.size,
              color: skin?.tourColor ?? theme.button,
            ),
            for (var seatIndex = 0; seatIndex < _playerCount; seatIndex++)
              _buildChair(
                seatIndex: seatIndex,
                boardSize: boardSize,
                cardSize: metrics.size,
                chairSize: chairSize,
                t: t,
              ),
            for (var playerIndex = 0; playerIndex < _playerCount; playerIndex++)
              _buildPlayer(
                playerIndex: playerIndex,
                boardSize: boardSize,
                metrics: metrics,
                t: t,
              ),
            if (skin != null)
              Positioned(
                right: skin.doneInset(boardSize).dx,
                bottom: skin.doneInset(boardSize).dy,
                child: IgnorePointer(
                  ignoring: _isCompleting,
                  child: Opacity(
                    opacity: uiOpacity,
                    child: Builder(
                      key: const Key('seat-layout-done'),
                      builder: (context) => skin.buildDoneButton(
                        context,
                        _layoutModeController.isAnimating
                            ? null
                            : _completeSetting,
                      ),
                    ),
                  ),
                ),
              )
            else
              Positioned(
                // 시안: 208x64, radius 12, 오른쪽·아래 28. 가장자리 여백을 받으면
                // 판(SafeArea 안쪽) 기준이 아니라 화면 가장자리 기준으로 맞춥니다.
                right: _doneButtonInset.dx,
                bottom: _doneButtonInset.dy,
                child: IgnorePointer(
                  ignoring: _isCompleting,
                  child: Opacity(
                    opacity: uiOpacity,
                    child: SizedBox(
                      key: const Key('seat-layout-done'),
                      width: 208,
                      child: MosiButton(
                        label: '설정 완료'.localized,
                        background: theme.button,
                        foreground: theme.buttonFg,
                        shadowOffset: 5,
                        height: 64,
                        fontSize: 21,
                        radius: 12,
                        expand: true,
                        onPressed: _layoutModeController.isAnimating
                            ? null
                            : _completeSetting,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// 안내의 어둠 세기입니다. 처음과 끝에서 부드럽게 들고 납니다.
  double get _tourShade {
    final t = _tour.value;
    if (t == 0) return 0;
    return (Curves.easeOut.transform((t / .06).clamp(0.0, 1.0)) -
            Curves.easeIn.transform(((t - .92) / .08).clamp(0.0, 1.0)))
        .clamp(0.0, 1.0);
  }

  /// 자리 안내에서 두 이름 카드를 연결하는 바깥쪽 곡선 화살표입니다.
  /// 카드와 이름을 가리지 않도록 카드 위쪽 여백에 그리며, 방향은 태블릿
  /// 중앙에서 더 멀어지는 쪽을 자동으로 선택합니다.
  Widget _buildSeatTourArrow({
    required Size boardSize,
    required Size cardSize,
    required Color color,
  }) {
    final t = _tour.value;
    final visible = t >= .14 && t <= .86 && _slotPositions.length > _tourSlotB;
    final from = visible
        ? Offset(
            _slotPositions[_tourSlotA].dx * boardSize.width +
                cardSize.width / 2,
            _slotPositions[_tourSlotA].dy * boardSize.height +
                cardSize.height / 2,
          )
        : Offset.zero;
    final to = visible
        ? Offset(
            _slotPositions[_tourSlotB].dx * boardSize.width +
                cardSize.width / 2,
            _slotPositions[_tourSlotB].dy * boardSize.height +
                cardSize.height / 2,
          )
        : Offset.zero;
    return Positioned.fill(
      child: IgnorePointer(
        ignoring: true,
        child: Opacity(
          opacity: visible ? 1 : 0,
          child: CustomPaint(
            key: const Key('seat-layout-tour-arrow'),
            painter: visible
                ? _SeatTourArrowPainter(
                    from: from,
                    to: to,
                    boardSize: boardSize,
                    cardSize: cardSize,
                    color: color,
                  )
                : null,
          ),
        ),
      ),
    );
  }

  Widget _buildTeamBackground(Rect boardRect, MosiSeatTeams teams) {
    return Positioned.fromRect(
      rect: boardRect,
      child: IgnorePointer(
        child: Stack(
          children: [
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      teams.left.zone,
                      teams.left.zone,
                      teams.divider,
                      teams.divider,
                      teams.right.zone,
                      teams.right.zone,
                    ],
                    stops: const [0, 0.4965, 0.4965, 0.5035, 0.5035, 1],
                  ),
                ),
              ),
            ),
            Positioned(
              left: 18,
              top: 48,
              bottom: 100,
              width: 5,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: teams.left.accent,
                  borderRadius: BorderRadius.circular(5),
                ),
              ),
            ),
            Positioned(
              right: 18,
              top: 48,
              bottom: 100,
              width: 5,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: teams.right.accent,
                  borderRadius: BorderRadius.circular(5),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildTeamHeadings(
    Size boardSize,
    _SeatCardMetrics metrics,
    MosiSeatTeams teams,
    double opacity,
  ) {
    final width = math.min(260.0, boardSize.width * 0.38);
    final subtitle = GameLocale.select(
      ko: '같은 진영 · 2명',
      en: 'SAME SIDE · 2 PLAYERS',
      zhHans: '同一阵营 · 2人',
      zhHant: '同一陣營 · 2人',
    );
    Widget heading(int slotIndex, MosiSeatTeamSide side) {
      final center = _slotCenterPixel(slotIndex, boardSize, metrics.size);
      final skin = widget.skin;
      if (skin != null) {
        // 새 디자인은 위쪽 줄이 판 위에 떠 있어 팀 이름을 카드 바로 위에 둡니다.
        return Positioned(
          left: center.dx - width / 2,
          width: width,
          bottom: boardSize.height - center.dy + metrics.size.height * .72,
          child: IgnorePointer(
            child: Opacity(
              opacity: opacity,
              child: Builder(
                builder: (context) => skin.buildTeamHeading(context, side),
              ),
            ),
          ),
        );
      }
      return Positioned(
        left: center.dx - width / 2,
        top: 12,
        width: width,
        child: IgnorePointer(
          child: Opacity(
            opacity: opacity,
            child: Column(
              children: [
                Text(
                  '◆ ${side.name}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: MosiFonts.sans(
                    color: side.accent,
                    size: (boardSize.width / 1280 * 27).clamp(18.0, 27.0),
                    weight: FontWeight.w800,
                  ),
                ),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: MosiFonts.sans(
                    color: const Color(0xFFC1BFDB),
                    size: (boardSize.width / 1280 * 12).clamp(10.0, 12.0),
                    weight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return [heading(0, teams.left), heading(1, teams.right)];
  }

  /// 좌석 묶음 전체를 같은 각도·방향으로 먼저 회전한 뒤, 마지막 구간에서만
  /// 목표 면 좌표에 맞게 바깥쪽으로 정렬합니다. 전환 중 플레이어의 상대 순서와
  /// 간격이 유지돼 각각 목표로 흩어지는 대신 자리판 하나가 도는 것처럼 보입니다.
  ({Offset position, double tilt}) _layoutModeTransitionPose({
    required int slotIndex,
    required Size boardSize,
    required Size cardSize,
  }) {
    final target = _slotPositions[slotIndex];
    final previous = _layoutTransitionFrom;
    if (!_layoutModeController.isAnimating ||
        previous == null ||
        previous.length != _slotPositions.length) {
      return (position: target, tilt: 0);
    }

    final origin = previous[slotIndex];
    final halfCard = Offset(cardSize.width / 2, cardSize.height / 2);
    final tableCenter = boardSize.center(Offset.zero);
    Offset cardCenter(Offset topLeft) =>
        Offset(topLeft.dx * boardSize.width, topLeft.dy * boardSize.height) +
        halfCard;

    final fromVector = cardCenter(origin) - tableCenter;
    final toVector = cardCenter(target) - tableCenter;
    final progress = Curves.easeInOutCubic.transform(
      _layoutModeController.value,
    );
    Offset rotate(Offset vector, double angle) => Offset(
      vector.dx * math.cos(angle) - vector.dy * math.sin(angle),
      vector.dx * math.sin(angle) + vector.dy * math.cos(angle),
    );

    final rotated = rotate(fromVector, _layoutTransitionAngle * progress);
    final fullyRotated = rotate(fromVector, _layoutTransitionAngle);
    final settleProgress = Curves.easeOutCubic.transform(
      ((progress - 0.55) / 0.45).clamp(0.0, 1.0),
    );
    final correction = toVector - fullyRotated;
    final center = tableCenter + rotated + correction * settleProgress;
    final topLeft = center - halfCard;
    return (
      position: Offset(
        topLeft.dx / boardSize.width,
        topLeft.dy / boardSize.height,
      ),
      tilt: math.sin(math.pi * progress) * _layoutTransitionAngle.sign * 0.07,
    );
  }

  Widget _card({
    required PlayerLayoutPlayer player,
    required int seatNumber,
    required MosiSeatTeamSide? teamSide,
    required int teamSeatNumber,
    required _SeatCardMetrics metrics,
    required bool isDragging,
    required bool isSelected,
  }) {
    final skin = widget.skin;
    if (skin == null) {
      return _SeatCard(
        player: player,
        seatNumber: seatNumber,
        teamSide: teamSide,
        teamSeatNumber: teamSeatNumber,
        metrics: metrics,
        theme: widget.seatTheme,
        isDragging: isDragging,
        isSelected: isSelected,
      );
    }
    return Semantics(
      button: true,
      selected: isSelected,
      label: _seatCardLabel(player, seatNumber, teamSide, teamSeatNumber),
      excludeSemantics: true,
      child: MouseRegion(
        cursor: SystemMouseCursors.grab,
        child: Builder(
          key: ValueKey('seat-card-${player.uid}'),
          builder: (context) => skin.buildCard(
            context,
            PlayerLayoutCardData(
              player: player,
              seatNumber: seatNumber,
              size: metrics.size,
              selected: isSelected,
              dragging: isDragging,
              team: teamSide,
              teamSeatNumber: teamSeatNumber,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPlayer({
    required int playerIndex,
    required Size boardSize,
    required _SeatCardMetrics metrics,
    required double t,
  }) {
    final player = widget.initialLayout.players[playerIndex];
    final slotIndex = _playerSlotIndexes[playerIndex];
    final tourShift = _seatTourShift(slotIndex, boardSize);
    final isDragging = _draggingPlayerIndex == playerIndex;
    final teams = widget.seatTheme.teams;
    final teamSide = teams != null && _playerCount == 4
        ? (slotIndex.isEven ? teams.left : teams.right)
        : null;
    final inputLocked = _isCompleting || _layoutModeController.isAnimating;

    final child = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: inputLocked ? null : () => _tapPlayer(playerIndex),
      onPanStart: inputLocked ? null : (_) => _startDragging(playerIndex),
      onPanUpdate: inputLocked
          ? null
          : (details) => _movePlayer(
              playerIndex: playerIndex,
              details: details,
              boardSize: boardSize,
              cardSize: metrics.size,
            ),
      onPanEnd: inputLocked ? null : (_) => _finishDragging(playerIndex),
      onPanCancel: inputLocked ? null : () => _finishDragging(playerIndex),
      child: _card(
        player: player,
        seatNumber: slotIndex + 1,
        teamSide: teamSide,
        teamSeatNumber: slotIndex ~/ 2 + 1,
        metrics: metrics,
        isDragging: isDragging,
        isSelected: _selectedSlotIndex == slotIndex,
      ),
    );

    if (_isCompleting) {
      // 시안: 카드는 제자리에서 작아지며 사라지고, 같은 중심에 의자가 나타납니다.
      final cardT = _phase(t, _seatDelay(slotIndex) - 0.1, 0.5, Curves.easeIn);
      final position = _slotPositions[slotIndex];
      return Positioned(
        key: ValueKey(player.uid),
        left: position.dx * boardSize.width,
        top: position.dy * boardSize.height,
        child: IgnorePointer(
          child: Opacity(
            opacity: 1 - cardT,
            child: Transform.scale(scale: 1 - 0.45 * cardT, child: child),
          ),
        ),
      );
    }

    final position = _draggingPlayerIndex == playerIndex
        ? _draggingPositions[playerIndex] ?? _slotPositions[slotIndex]
        : _slotPositions[slotIndex];

    if (_layoutModeController.isAnimating && !isDragging) {
      final pose = _layoutModeTransitionPose(
        slotIndex: slotIndex,
        boardSize: boardSize,
        cardSize: metrics.size,
      );
      return Positioned(
        key: ValueKey(player.uid),
        left: pose.position.dx * boardSize.width,
        top: pose.position.dy * boardSize.height,
        child: Transform.rotate(angle: pose.tilt, child: child),
      );
    }

    // 안내 중에는 색·크기·그림자를 건드리지 않고 그리기 위치만 옮깁니다.
    final posed = tourShift == Offset.zero
        ? child
        : Transform.translate(offset: tourShift, child: child);

    return AnimatedPositioned(
      key: ValueKey(player.uid),
      duration: _draggingPlayerIndex == playerIndex
          ? Duration.zero
          // 자리를 바꾸면 반짝임 없이 이동만 합니다. 이름이 오래 가려지지
          // 않도록 조금 빠르게 옮깁니다.
          : const Duration(milliseconds: 340),
      curve: const Cubic(0.3, 1.3, 0.5, 1),
      left: position.dx * boardSize.width,
      top: position.dy * boardSize.height,
      child: posed,
    );
  }

  /// 자리 배치 중 보이는 플랫 테이블입니다. 실제 테이블 그림의 보이는 원과
  /// 같은 크기·위치로 그려, 전환 때 그림만 바뀐 것처럼 보이게 합니다.
  Widget _buildFlatTable({required Size boardSize, required double t}) {
    final theme = widget.seatTheme;
    final diameter = _tableDiameter(boardSize);
    final flat = diameter * theme.tableFit;
    final fade = _isCompleting ? _phase(t, 0.25, 0.6, Curves.easeIn) : 0.0;
    return Positioned(
      left: boardSize.width / 2 - flat / 2,
      top: boardSize.height / 2 + diameter * theme.tableDy - flat / 2,
      width: flat,
      height: flat,
      child: IgnorePointer(
        child: Opacity(
          opacity: 1 - fade,
          child: Container(
            decoration: BoxDecoration(
              color: theme.table,
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0xFF1E1E1E), width: 18),
              boxShadow: [
                const BoxShadow(color: MosiColors.ink, spreadRadius: 4),
                BoxShadow(
                  color: theme.deep,
                  offset: const Offset(10, 10),
                  spreadRadius: 4,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // Stack의 다른 자식은 전부 Positioned/AnimatedPositioned라 "위치 없는" 자식이
  // 하나도 없어야 합니다. 가로 제약이 loose이기 때문에, 여기서 Positioned가
  // 아닌 위젯(SizedBox.shrink() 등)을 반환하면 Stack 전체 너비가 0으로
  // 줄어들어 자리 배치 블록·버튼이 통째로 사라집니다. 그래서 안 보일 때도
  // Opacity로 숨기지, 위젯 자체를 빼지 않습니다.
  Widget _buildTable({required Size boardSize, required double t}) {
    final tableT = _isCompleting
        ? _phase(t, 0.25, 0.6, const Cubic(0.3, 1.4, 0.5, 1))
        : 0.0;
    final diameter = _tableDiameter(boardSize);
    final customTable = widget.tableBuilder?.call(context);
    return Positioned(
      left: boardSize.width / 2 - diameter / 2,
      top: boardSize.height / 2 - diameter / 2,
      width: diameter,
      height: diameter,
      child: IgnorePointer(
        child: Opacity(
          opacity: tableT.clamp(0.0, 1.0),
          child: Transform.scale(
            scale: 0.94 + 0.06 * tableT,
            child:
                customTable ??
                (widget.tableImage != null
                    // 테이블 이미지는 이미 원형과 그림자를 포함하므로 그대로 그립니다.
                    ? Image(image: widget.tableImage!, fit: BoxFit.contain)
                    : DecoratedBox(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: widget.tableColor,
                          image: widget.tableBackgroundImage == null
                              ? null
                              : DecorationImage(
                                  image: widget.tableBackgroundImage!,
                                  fit: BoxFit.cover,
                                ),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x40000000),
                              blurRadius: 24,
                              offset: Offset(0, 10),
                            ),
                          ],
                        ),
                      )),
          ),
        ),
      ),
    );
  }

  //=======================태블릿 자리 표시==============================
  /// 시안의 가운데 안내 상자입니다(크림 바탕, 남색 점선).
  ///
  /// 실제 태블릿이 놓이는 자리를 알려 주어, 참가자들이 자기 자리를 태블릿을
  /// 기준으로 맞출 수 있게 합니다. 설정 완료 연출이 시작되면 사라집니다.
  Widget _buildTabletMarker({
    required Size boardSize,
    required _SeatCardMetrics metrics,
    required double t,
  }) {
    // 시안: 앱 기본(300×200)보다 작게 그려 테이블 안에 여유가 보이게 합니다.
    final scale = metrics.size.width / _SeatCardMetrics.large.size.width * 0.58;
    final quarterTurns = widget.tabletMarkerQuarterTurns % 4;
    final markerSize = Size(
      _tabletMarkerSize.width * scale,
      _tabletMarkerSize.height * scale,
    );
    // 90·270도로 돌리면 화면에서 차지하는 가로·세로가 바뀝니다.
    final size = quarterTurns.isOdd ? markerSize.flipped : markerSize;
    final fade = _isCompleting ? _phase(t, 0, 0.35, Curves.easeIn) : 0.0;
    return Positioned(
      left: boardSize.width / 2 - size.width / 2,
      top: boardSize.height / 2 - size.height / 2,
      width: size.width,
      height: size.height,
      child: IgnorePointer(
        child: Opacity(
          opacity: 1 - fade,
          child: Transform.scale(
            scale: 1 - 0.1 * fade,
            child: RotatedBox(
              quarterTurns: quarterTurns,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: MosiColors.cream,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: _DashedRoundedRect(
                  color: MosiColors.navy,
                  radius: 12,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Padding(
                      padding: const EdgeInsets.all(6),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            GameLocale.select(
                              ko: '태블릿',
                              en: 'TABLET',
                              zhHans: '平板',
                              zhHant: '平板',
                            ),
                            style: MosiFonts.sans(
                              color: MosiColors.muted,
                              size: 15,
                              weight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            GameLocale.select(
                              ko: '테이블 중앙',
                              en: 'TABLE CENTER',
                              zhHans: '桌面中央',
                              zhHant: '桌面中央',
                            ),
                            style: MosiFonts.sans(
                              color: MosiColors.muted,
                              size: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildChair({
    required int seatIndex,
    required Size boardSize,
    required Size cardSize,
    required double chairSize,
    required double t,
  }) {
    final seatCenter = _slotCenterPixel(seatIndex, boardSize, cardSize);
    final delay = _seatDelay(seatIndex);
    final chairT = _isCompleting
        ? _phase(t, delay, 0.55, const Cubic(0.3, 1.4, 0.5, 1))
        : 0.0;
    //=======================의자 방향==============================
    // 의자 이미지는 등받이가 위, 앉는 방향이 아래(+Y, 각도 pi/2)입니다. 자리에서
    // 테이블 중심을 바라보는 각도로 돌려, 어느 자리든 책상을 향해 앉습니다.
    final boardCenter = Offset(boardSize.width / 2, boardSize.height / 2);
    var towardTable = boardCenter - seatCenter;
    if (towardTable.distance < 1) towardTable = const Offset(0, 1);
    final rotation = math.atan2(towardTable.dy, towardTable.dx) - math.pi / 2;
    final chairImage = widget.chairImage;
    final customChair = widget.chairBuilder?.call(context, seatIndex);

    return Positioned(
      left: seatCenter.dx - chairSize / 2,
      top: seatCenter.dy - chairSize / 2,
      width: chairSize,
      height: chairSize,
      child: IgnorePointer(
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            Opacity(
              opacity: chairT.clamp(0.0, 1.0),
              child: Transform.scale(
                scale: 0.55 + 0.45 * chairT,
                child:
                    customChair ??
                    (chairImage == null
                        ? DecoratedBox(
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: widget.tableColor,
                                width: 3,
                              ),
                            ),
                            child: SizedBox.expand(
                              child: Icon(
                                Icons.event_seat,
                                color: widget.tableColor,
                                size: 40,
                              ),
                            ),
                          )
                        : Transform.rotate(
                            angle: rotation,
                            child: Image(
                              image: chairImage,
                              fit: BoxFit.contain,
                            ),
                          )),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

enum _TopBarSlot { back, hint }

/// 대기실 버튼을 왼쪽에 두고, 안내 알약을 화면 가운데에 둡니다.
///
/// 알약 양쪽에 대기실 버튼 폭 + [gap]을 똑같이 비워, 언어나 글자 크기로
/// 버튼 폭이 바뀌어도 알약이 버튼과 겹치지 않고 가운데에 남습니다.
class _CenteredHintLayout extends MultiChildLayoutDelegate {
  _CenteredHintLayout({required this.gap, required this.centerShift});

  final double gap;

  /// 이 줄의 가운데에서 화면 가운데까지의 가로 거리입니다.
  final double centerShift;

  @override
  void performLayout(Size size) {
    final back = layoutChild(_TopBarSlot.back, BoxConstraints.loose(size));
    positionChild(_TopBarSlot.back, Offset(0, (size.height - back.height) / 2));
    final center = size.width / 2 + centerShift;
    final half = math.max(
      0.0,
      math.min(
        center - back.width - gap,
        size.width - center - back.width - gap,
      ),
    );
    final hint = layoutChild(
      _TopBarSlot.hint,
      BoxConstraints(maxWidth: half * 2, maxHeight: size.height),
    );
    positionChild(
      _TopBarSlot.hint,
      Offset(center - hint.width / 2, (size.height - hint.height) / 2),
    );
  }

  @override
  bool shouldRelayout(_CenteredHintLayout oldDelegate) =>
      oldDelegate.gap != gap || oldDelegate.centerShift != centerShift;
}

class _DotGridPainter extends CustomPainter {
  const _DotGridPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    for (var y = 17.0; y < size.height; y += 34) {
      for (var x = 17.0; x < size.width; x += 34) {
        canvas.drawCircle(Offset(x, y), 2, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DotGridPainter oldDelegate) =>
      oldDelegate.color != color;
}

class _CircleRevealClipper extends CustomClipper<Path> {
  const _CircleRevealClipper({required this.center, required this.radius});

  final Offset center;
  final double radius;

  @override
  Path getClip(Size size) =>
      Path()..addOval(Rect.fromCircle(center: center, radius: radius));

  @override
  bool shouldReclip(covariant _CircleRevealClipper oldClipper) =>
      oldClipper.center != center || oldClipper.radius != radius;
}

class _SeatCardMetrics {
  const _SeatCardMetrics({
    required this.size,
    required this.avatar,
    required this.radius,
    required this.nicknameSize,
    required this.padding,
    required this.gap,
  });

  /// 4·6인 (Figma tablet-screen-8-seating-4 / -6)
  static const large = _SeatCardMetrics(
    size: Size(220, 92),
    avatar: 56,
    radius: 16,
    nicknameSize: 32,
    padding: 16,
    gap: 12,
  );

  /// 7~9인 (Figma tablet-screen-8-seating-9)
  static const medium = _SeatCardMetrics(
    size: Size(176, 76),
    avatar: 44,
    radius: 14,
    nicknameSize: 24,
    padding: 16,
    gap: 12,
  );

  /// 10~12인 (Figma tablet-screen-8-seating-12)
  static const small = _SeatCardMetrics(
    size: Size(128, 64),
    avatar: 36,
    radius: 12,
    nicknameSize: 18,
    padding: 14,
    gap: 12,
  );

  final Size size;
  final double avatar;
  final double radius;
  final double nicknameSize;
  final double padding;
  final double gap;

  double get avatarRadius => avatar * 0.25;

  /// 스킨이 정한 카드 크기만 바꿉니다. 안쪽 모양은 스킨이 그립니다.
  _SeatCardMetrics resized(Size value) => _SeatCardMetrics(
    size: value,
    avatar: avatar,
    radius: radius,
    nicknameSize: nicknameSize,
    padding: padding,
    gap: gap,
  );

  _SeatCardMetrics scaled(double scale) => _SeatCardMetrics(
    size: Size(size.width * scale, size.height * scale),
    avatar: avatar * scale,
    radius: radius * scale,
    nicknameSize: nicknameSize * scale,
    padding: padding * scale,
    gap: gap * scale,
  );
}

//=======================플레이어 카드==============================
/// 자리 하나를 나타내는 카드입니다(시안 SeatSync).
///
/// 흰 바탕 + 굵은 검은 테두리 + 오프셋 그림자, 왼쪽에 포커페이스 얼굴, 오른쪽에
/// 닉네임. 눌러 고른 카드는 강조색으로 칠하고 살짝 흔들립니다.
class _SeatCard extends StatefulWidget {
  const _SeatCard({
    required this.player,
    required this.seatNumber,
    required this.teamSide,
    required this.teamSeatNumber,
    required this.metrics,
    required this.theme,
    required this.isDragging,
    required this.isSelected,
  });

  final PlayerLayoutPlayer player;
  final int seatNumber;
  final MosiSeatTeamSide? teamSide;
  final int teamSeatNumber;
  final _SeatCardMetrics metrics;
  final MosiSeatTheme theme;
  final bool isDragging;
  final bool isSelected;

  @override
  State<_SeatCard> createState() => _SeatCardState();
}

class _SeatCardState extends State<_SeatCard> with TickerProviderStateMixin {
  late final AnimationController _wiggle = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 500),
  );

  @override
  void initState() {
    super.initState();
    if (widget.isSelected) _wiggle.repeat();
  }

  @override
  void didUpdateWidget(covariant _SeatCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isSelected && !_wiggle.isAnimating) {
      _wiggle.repeat();
    } else if (!widget.isSelected && _wiggle.isAnimating) {
      _wiggle
        ..stop()
        ..value = 0;
    }
  }

  @override
  void dispose() {
    _wiggle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final metrics = widget.metrics;
    final theme = widget.theme;
    final teamSide = widget.teamSide;
    final highlighted = widget.isSelected || widget.isDragging;
    return Semantics(
      button: true,
      selected: widget.isSelected,
      label: _seatCardLabel(
        widget.player,
        widget.seatNumber,
        teamSide,
        widget.teamSeatNumber,
      ),
      excludeSemantics: true,
      child: MouseRegion(
        cursor: SystemMouseCursors.grab,
        child: AnimatedBuilder(
          animation: _wiggle,
          builder: (context, child) => Transform.rotate(
            angle: widget.isSelected
                ? 2.5 * math.pi / 180 * math.sin(_wiggle.value * 2 * math.pi)
                : 0,
            child: child,
          ),
          child: AnimatedScale(
            scale: widget.isDragging ? 1.06 : 1,
            duration: MosiMotion.press,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  key: ValueKey('seat-card-${widget.player.uid}'),
                  width: metrics.size.width,
                  height: metrics.size.height,
                  padding: EdgeInsets.symmetric(horizontal: metrics.padding),
                  decoration: BoxDecoration(
                    color: highlighted ? theme.selected : MosiColors.white,
                    borderRadius: BorderRadius.circular(metrics.radius),
                    border: Border.all(color: MosiColors.ink, width: 3),
                    boxShadow: [
                      if (highlighted)
                        BoxShadow(color: theme.ring, spreadRadius: 5),
                      BoxShadow(color: theme.deep, offset: const Offset(6, 6)),
                    ],
                  ),
                  child: Row(
                    children: [
                      MosiFace(
                        characterId: widget.player.characterId,
                        size: metrics.avatar,
                      ),
                      SizedBox(width: metrics.gap),
                      Expanded(
                        child: FittedBox(
                          alignment: Alignment.centerLeft,
                          fit: BoxFit.scaleDown,
                          child: Text(
                            _seatCardNickname(widget.player.nickname),
                            maxLines: 1,
                            textScaler: TextScaler.noScaling,
                            style: MosiFonts.sans(
                              color: MosiColors.navy,
                              size: metrics.nicknameSize,
                              weight: FontWeight.w700,
                              letterSpacing: -0.5,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (teamSide != null) ...[
                  Positioned(
                    left: 4,
                    right: 4,
                    bottom: 3,
                    height: 5,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: teamSide.badge,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  ),
                  Positioned(
                    top: -10,
                    left: 18,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: teamSide.badge,
                        border: Border.all(color: MosiColors.ink, width: 2),
                        borderRadius: BorderRadius.circular(6),
                        boxShadow: const [
                          BoxShadow(
                            color: MosiColors.ink,
                            offset: Offset(3, 3),
                          ),
                        ],
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        child: Text(
                          '${teamSide.mark} · ${widget.teamSeatNumber}',
                          style: MosiFonts.sans(
                            color: teamSide.badgeFg,
                            size: 11,
                            weight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

//=======================점선 테두리==============================
/// 태블릿 자리 표시의 점선 사각형입니다(디자인: 2px, 8/6 점선).
class _DashedRoundedRect extends StatelessWidget {
  const _DashedRoundedRect({
    required this.color,
    required this.radius,
    required this.child,
  });

  final Color color;
  final double radius;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _DashedRoundedRectPainter(color: color, radius: radius),
      child: child,
    );
  }
}

class _DashedRoundedRectPainter extends CustomPainter {
  const _DashedRoundedRectPainter({required this.color, required this.radius});

  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius)),
      );

    const dash = 8.0;
    const gap = 6.0;
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final end = math.min(distance + dash, metric.length);
        canvas.drawPath(metric.extractPath(distance, end), paint);
        distance = end + gap;
      }
    }
  }

  @override
  bool shouldRepaint(_DashedRoundedRectPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.radius != radius;
}

class _SeatTourArrowPainter extends CustomPainter {
  const _SeatTourArrowPainter({
    required this.from,
    required this.to,
    required this.boardSize,
    required this.cardSize,
    required this.color,
  });

  final Offset from;
  final Offset to;
  final Size boardSize;
  final Size cardSize;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final delta = to - from;
    if (delta.distance < 1) return;
    final unit = delta / delta.distance;
    final normal = Offset(-unit.dy, unit.dx);
    final halfCard = math.max(cardSize.width, cardSize.height) * .58;
    final start = from + unit * halfCard;
    final end = to - unit * halfCard;
    final midpoint = (start + end) / 2;
    final bend = math.max(cardSize.height * 1.15, 80.0);
    final inside = midpoint + normal * bend;
    final outside = midpoint - normal * bend;
    final center = boardSize.center(Offset.zero);
    final control = (outside - center).distance >= (inside - center).distance
        ? outside
        : inside;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(
      Path()
        ..moveTo(start.dx, start.dy)
        ..quadraticBezierTo(control.dx, control.dy, end.dx, end.dy),
      paint,
    );
    final tangent = (end - control) / (end - control).distance;
    final side = Offset(-tangent.dy, tangent.dx);
    final left = end - tangent * 18 + side * 10;
    final right = end - tangent * 18 - side * 10;
    canvas.drawPath(
      Path()
        ..moveTo(left.dx, left.dy)
        ..lineTo(end.dx, end.dy)
        ..lineTo(right.dx, right.dy),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _SeatTourArrowPainter oldDelegate) =>
      oldDelegate.from != from ||
      oldDelegate.to != to ||
      oldDelegate.boardSize != boardSize ||
      oldDelegate.cardSize != cardSize ||
      oldDelegate.color != color;
}
