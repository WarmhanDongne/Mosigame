import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:game_kit/mosi_ui/mosi_motion.dart';
import 'package:game_kit/mosi_ui/mosi_text.dart';
import 'package:project00/platform/home/newgui/common/lobby_canvas.dart';
import 'package:project00/platform/home/newgui/common/lobby_game_cover.dart';
import 'package:project00/platform/home/newgui/common/lobby_models.dart';
import 'package:project00/platform/home/newgui/common/lobby_strings.dart';
import 'package:project00/platform/home/newgui/common/phone_home_strings.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_game_rules.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_stage_parts.dart';
import 'package:project00/platform/theme/lobby_phone_tokens.dart';
import 'package:project00/platform/theme/lobby_prototype_style.dart';

/// 방에 들어온 휴대폰이 지금 하는 일입니다.
enum PhoneRoomPhase {
  /// 태블릿이 게임을 고르는 동안입니다. 표지가 화면 위를 가득 채웁니다.
  wait,

  /// 태블릿이 자리를 맞추는 동안입니다. 표지가 탁자 위 태블릿으로 줄고 친구들이
  /// 둘러앉습니다.
  seat,

  /// 자리를 다 맞춰 게임 화면을 여는 중입니다.
  starting;

  bool get seated => this != wait;
}

/// 방에 들어온 휴대폰의 화면입니다. 기다림에서 자리 배치까지 같은 요소가 자리를
/// 옮기며 이어집니다.
class PhoneRoomStage extends StatefulWidget {
  const PhoneRoomStage({
    super.key,
    required this.players,
    required this.roomCode,
    required this.phase,
    required this.onLeave,
    this.game,
    this.emptyTitle,
    this.onRetry,
    this.retryLabel,
    this.guideOpen = false,
    this.onOpenGuide,
    this.onCloseGuide,
    this.found = false,
    this.onFindMe,
    this.landscape = false,
  });

  /// 함께하는 사람들입니다. 나는 늘 맨 앞에 그립니다.
  final List<LobbyPlayerView> players;
  final String roomCode;
  final PhoneRoomPhase phase;

  /// 나가기 버튼을 눌렀습니다. 버튼 위치를 함께 넘깁니다.
  final ValueChanged<Rect?> onLeave;

  /// 태블릿이 보고 있거나 고른 게임입니다. 없으면 고르는 중 안내를 보여 줍니다.
  final LobbyGameView? game;

  /// 게임 정보를 못 읽었을 때의 안내와 다시 시도입니다.
  final String? emptyTitle;
  final VoidCallback? onRetry;
  final String? retryLabel;

  /// 게임 설명을 펼쳤는지입니다.
  final bool guideOpen;
  final VoidCallback? onOpenGuide;
  final VoidCallback? onCloseGuide;

  /// 내 자리를 확인하는 중인지와 그 버튼입니다.
  final bool found;
  final VoidCallback? onFindMe;

  /// 가로 전용 게임에서 휴대폰을 눕힌 배치입니다.
  final bool landscape;

  @override
  State<PhoneRoomStage> createState() => _PhoneRoomStageState();
}

class _PhoneRoomStageState extends State<PhoneRoomStage> {
  /// 자리 배치 화면은 기다리던 모습에서 시작해 바로 탁자로 옮겨 갑니다.
  late bool _arrived = !widget.phase.seated || widget.landscape;

  @override
  void initState() {
    super.initState();
    if (_arrived) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _arrived = true);
    });
  }

  PhoneRoomPhase get _phase => _arrived ? widget.phase : PhoneRoomPhase.wait;
  bool get _guide => widget.guideOpen && widget.game != null && !_phase.seated;

  /// 나를 맨 앞에 둔 순서입니다.
  List<LobbyPlayerView> get _players => <LobbyPlayerView>[
    for (final player in widget.players)
      if (player.isMe) player,
    for (final player in widget.players)
      if (!player.isMe) player,
  ];

  @override
  Widget build(BuildContext context) {
    final stage = PhoneStage.of(context);
    final game = widget.game;
    return ColoredBox(
      color: PhoneLobbySpec.night,
      child: Stack(
        children: <Widget>[
          _table(stage),
          if (game != null) _cover(stage, game),
          if (!widget.landscape) _title(stage, game),
          _floor(stage),
          ..._people(stage),
          if (widget.phase.seated) _seatWords(stage),
          _seatButton(stage),
          if (_guide) ..._rules(stage, game!),
          _bar(stage),
        ],
      ),
    );
  }

  TextStyle _text(
    PhoneStage stage,
    double size, {
    FontWeight weight = FontWeight.w900,
    double spacing = 0,
    double? line,
    Color? color,
  }) => LobbyProtoStyle.text(
    stage.px(size),
    weight: weight,
    letterSpacing: stage.px(spacing),
    height: line == null ? null : line / size,
    color: color ?? LobbyProtoStyle.surface,
    locale: Localizations.maybeLocaleOf(context),
  ).copyWith(leadingDistribution: TextLeadingDistribution.even);

  // --- 표지와 탁자 --------------------------------------------------------------

  /// 기다릴 때 표지가 차지하는 높이입니다. 긴 휴대폰에서는 조금 더 내려옵니다.
  double _coverHeight(PhoneStage stage) =>
      stage.top(540) + stage.extra.clamp(0, double.infinity) * .6;

  /// 탁자의 한가운데입니다. 낮은 휴대폰에서도 맨 위 사람이 안내 글을 가리지 않습니다.
  Offset _center(PhoneStage stage) => widget.landscape
      ? Offset(stage.width * .7, stage.height / 2 + 22)
      : Offset(
          stage.width / 2,
          math.max(
            (stage.top(450) + stage.bottom(450)) / 2,
            stage.top(_wordsEnd) + _ring.height + 46,
          ),
        );

  /// 자리 배치 안내 글이 끝나는 높이입니다.
  static const double _wordsEnd = 226;

  /// 둘러앉는 타원의 반지름입니다.
  Size get _ring =>
      widget.landscape ? const Size(150, 116) : const Size(144, 172);

  Widget _table(PhoneStage stage) {
    final m = stage.m;
    final center = _center(stage);
    final size = widget.landscape ? const Size(292, 224) : const Size(280, 316);
    return Positioned(
      left: m.px(center.dx - size.width / 2),
      top: m.px(center.dy - size.height / 2),
      width: m.px(size.width),
      height: m.px(size.height),
      child: AnimatedScale(
        scale: _phase.seated ? 1 : 0,
        duration: MosiMotion.of(context, PhoneLobbySpec.cover),
        curve: Curves.easeOutBack,
        child: DecoratedBox(
          decoration: ShapeDecoration(
            color: LobbyProtoStyle.primary,
            shape: OvalBorder(
              side: BorderSide(color: PhoneLobbySpec.tableRim, width: m.px(12)),
            ),
          ),
        ),
      ),
    );
  }

  Widget _cover(PhoneStage stage, LobbyGameView game) {
    final m = stage.m;
    final seated = _phase.seated;
    final center = _center(stage);
    final Rect rect;
    if (seated) {
      rect = widget.landscape
          ? Rect.fromCenter(center: center, width: 132, height: 92)
          : Rect.fromCenter(center: center, width: 164, height: 116);
    } else {
      rect = Rect.fromLTWH(
        0,
        _guide ? -130 : 0,
        stage.width,
        _coverHeight(stage),
      );
    }
    final duration = MosiMotion.of(context, PhoneLobbySpec.cover);
    return AnimatedPositioned(
      duration: duration,
      curve: PhoneLobbySpec.curve,
      left: m.px(rect.left),
      top: m.px(rect.top),
      width: m.px(rect.width),
      height: m.px(rect.height),
      child: AnimatedContainer(
        duration: duration,
        curve: PhoneLobbySpec.curve,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(m.px(seated ? 14 : 0)),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: LobbyProtoStyle.darkSurface.withValues(
                alpha: seated ? 1 : 0,
              ),
              offset: Offset(0, m.px(seated ? 12 : 0)),
              spreadRadius: m.px(seated ? 6 : 0),
            ),
            BoxShadow(
              color: LobbyProtoStyle.ink.withValues(alpha: seated ? 1 : 0),
              spreadRadius: m.px(seated ? 9 : 0),
            ),
          ],
        ),
        child: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            // 그림을 바탕보다 조금 짧게 두어 아래 끝에 가는 줄이 비치지 않게 합니다.
            Positioned.fill(
              bottom: m.px(seated ? 0 : 3),
              child: AnimatedSwitcher(
                duration: MosiMotion.of(context, PhoneLobbySpec.fly),
                child: SizedBox.expand(
                  key: ValueKey<String>('phone-room-cover-${game.id}'),
                  child: LobbyCoverArtwork(game: game),
                ),
              ),
            ),
            // 글자가 읽히게 위는 살짝, 아래는 바탕색까지 어둡게 합니다.
            AnimatedOpacity(
              opacity: seated ? 0 : 1,
              duration: MosiMotion.of(context, PhoneLobbySpec.fade),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: const <double>[0, .24, .39, .72, .91],
                    colors: <Color>[
                      PhoneLobbySpec.night.withValues(alpha: .5),
                      PhoneLobbySpec.night.withValues(alpha: 0),
                      PhoneLobbySpec.night.withValues(alpha: 0),
                      PhoneLobbySpec.night.withValues(alpha: .85),
                      PhoneLobbySpec.night,
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 게임 이름과 설명 보기입니다. 아직 안 골랐으면 물음을 보여 줍니다.
  Widget _title(PhoneStage stage, LobbyGameView? game) {
    final m = stage.m;
    final bottom = _coverHeight(stage) - (_guide ? 146 : 0);
    return AnimatedPositioned(
      duration: MosiMotion.of(context, PhoneLobbySpec.fly),
      curve: PhoneLobbySpec.curve,
      left: m.px(24),
      right: m.px(24),
      top: m.px(bottom - (game == null ? 202 : 162)),
      child: PhoneShown(
        shown: !_phase.seated,
        child: Semantics(
          liveRegion: true,
          child: game == null
              ? _asking(stage)
              : Column(
                  key: ValueKey<String>('phone-room-game-${game.id}'),
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    PhoneRise(
                      key: ValueKey<String>('phone-room-name-${game.id}'),
                      child: MosiFitText(
                        game.name,
                        alignment: Alignment.centerLeft,
                        style: _text(stage, 54, spacing: -2.4, line: 64),
                      ),
                    ),
                    SizedBox(height: m.px(12)),
                    PhoneShown(
                      shown: !_guide,
                      child: PhonePill(
                        key: const ValueKey('phone-room-guide'),
                        label: PhoneRoomText.seeGuide,
                        trailing: Icons.keyboard_arrow_up_rounded,
                        onPressed: widget.onOpenGuide,
                        expand: false,
                        height: 48,
                        fontSize: PhoneLobbySpec.buttonTextMedium,
                        background: LobbyProtoStyle.surface,
                        foreground: LobbyProtoStyle.primaryDeep,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _asking(PhoneStage stage) => Column(
    key: const ValueKey('phone-room-asking'),
    crossAxisAlignment: CrossAxisAlignment.start,
    children: <Widget>[
      FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: MosiText(
          widget.emptyTitle ?? PhoneRoomText.askGame,
          softWrap: false,
          style: _text(
            stage,
            widget.emptyTitle == null ? 46 : 30,
            spacing: -1.8,
            line: widget.emptyTitle == null ? 56 : 40,
          ),
        ),
      ),
      SizedBox(height: stage.px(10)),
      if (widget.onRetry case final retry?)
        PhonePill(
          key: const ValueKey('phone-room-retry'),
          label: widget.retryLabel ?? '',
          onPressed: retry,
          expand: false,
          height: 48,
          fontSize: PhoneLobbySpec.buttonTextMedium,
          background: LobbyProtoStyle.surface,
          foreground: LobbyProtoStyle.primaryDeep,
        )
      else
        Row(
          children: <Widget>[
            Flexible(
              child: MosiText(
                PhoneLobbyText.waitTitle,
                style: _text(
                  stage,
                  17,
                  weight: FontWeight.w700,
                  color: PhoneLobbySpec.nightSoft,
                ),
              ),
            ),
            SizedBox(width: stage.px(8)),
            MosiLoadingDots(size: stage.px(5), color: PhoneLobbySpec.nightSoft),
          ],
        ),
    ],
  );

  // --- 사람들 ------------------------------------------------------------------

  /// 친구들이 서 있는 바닥입니다.
  Widget _floor(PhoneStage stage) => AnimatedPositioned(
    duration: MosiMotion.of(context, PhoneLobbySpec.fly),
    curve: PhoneLobbySpec.curve,
    left: 0,
    right: 0,
    bottom: 0,
    height: stage.px(
      _phase.seated || _guide || widget.landscape ? 0 : stage.fromBottom(72),
    ),
    child: ColoredBox(color: LobbyProtoStyle.primary),
  );

  List<Widget> _people(PhoneStage stage) {
    final m = stage.m;
    final players = _players;
    final crowd = players.length > 4;
    final seatOrder = _seatOrder(players);
    return <Widget>[
      // 뒷줄부터 그려 앞사람이 위에 옵니다.
      for (var i = players.length - 1; i >= 0; i--)
        () {
          final player = players[i];
          final (rect, tag) = _phase.seated
              ? _seatRect(stage, seatOrder[i], players.length, me: i == 0)
              : _standRect(stage, i, players.length);
          return AnimatedPositioned(
            key: ValueKey<String>('phone-room-player-${player.id}'),
            duration: MosiMotion.of(context, PhoneLobbySpec.fly),
            curve: PhoneLobbySpec.curve,
            left: m.px(rect.left),
            top: m.px(rect.top),
            width: m.px(rect.width),
            height: m.px(rect.height + _Person.tagDrop),
            child: PhoneShown(
              shown: !_guide,
              child: _Person(
                player: player,
                tagWidth: tag,
                tagSize: crowd && !player.isMe
                    ? PhoneLobbySpec.tagTextCrowd
                    : PhoneLobbySpec.tagText,
                // 이미 있던 사람은 자리 배치로 넘어갈 때 다시 떨어지지 않습니다.
                drop: !widget.phase.seated,
                found: widget.found && player.isMe && _phase.seated,
                figureHeight: rect.height,
              ),
            ),
          );
        }(),
    ];
  }

  /// 서 있을 때의 자리입니다. 넷까지는 한 줄, 그보다 많으면 앞줄과 뒷줄입니다.
  (Rect, double) _standRect(PhoneStage stage, int index, int count) {
    final base = stage.bottom(544);
    if (count <= 4) {
      const step = 90.0;
      final x = stage.width / 2 + (index - (count - 1) / 2) * step;
      return (Rect.fromLTWH(x - 42, base + 118, 84, 118), step - 2);
    }
    final front = (count / 2).ceil(), back = count - front;
    final behind = index >= front;
    final column = behind ? index - front : index;
    final columns = behind ? back : front;
    final step = math.min(92.0, (stage.width - 20) / front);
    final width = math.min(74.0, step - 8);
    final x = stage.width / 2 + (column - (columns - 1) / 2) * step;
    return (
      Rect.fromLTWH(
        x - width / 2,
        base + (behind ? 36 : 154),
        width,
        width * 1.135,
      ),
      step - 3,
    );
  }

  /// 나를 아래에 두고 시계 방향으로 도는 순서입니다(나는 0).
  List<int> _seatOrder(List<LobbyPlayerView> players) {
    if (players.isEmpty || players.any((player) => player.seat < 0)) {
      return <int>[for (var i = 0; i < players.length; i++) i];
    }
    final sorted = <LobbyPlayerView>[...players]
      ..sort((a, b) => a.seat - b.seat);
    final mine = sorted.indexOf(players.first);
    return <int>[
      for (final player in players)
        (sorted.indexOf(player) - mine) % players.length,
    ];
  }

  (Rect, double) _seatRect(
    PhoneStage stage,
    int order,
    int count, {
    required bool me,
  }) {
    final center = _center(stage), ring = _ring;
    final angle = math.pi / 2 + order * 2 * math.pi / count;
    final width = widget.landscape
        ? (count > 6 ? 50.0 : 58.0)
        : me
        ? 84.0
        : count > 8
        ? 54.0
        : count > 6
        ? 66.0
        : 80.0;
    final height = width * 1.1;
    return (
      Rect.fromLTWH(
        center.dx + ring.width * math.cos(angle) - width / 2,
        center.dy + ring.height * math.sin(angle) - height / 2,
        width,
        height,
      ),
      // 옆자리와 이름표가 겹치지 않는 만큼만 넓힙니다.
      count > 6 ? 76 : 92,
    );
  }

  // --- 자리 배치의 글과 버튼 -------------------------------------------------------

  Widget _seatWords(PhoneStage stage) {
    final m = stage.m;
    final starting = widget.phase == PhoneRoomPhase.starting;
    return Positioned(
      left: m.px(widget.landscape ? 48 : 24),
      top: m.px(widget.landscape ? 104 : stage.top(112)),
      width: m.px(widget.landscape ? stage.width * .38 : stage.width - 48),
      child: PhoneRise(
        child: Semantics(
          liveRegion: true,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.topLeft,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                MosiText(
                  starting
                      ? PhoneLobbyText.startTitle
                      : PhoneLobbyText.seatTitle,
                  style: _text(
                    stage,
                    widget.landscape ? 30 : 34,
                    spacing: -1.3,
                    line: widget.landscape ? 40 : 44,
                  ),
                ),
                SizedBox(height: m.px(5)),
                MosiText(
                  starting ? PhoneLobbyText.soon : PhoneLobbyText.seatTip,
                  style: _text(
                    stage,
                    16,
                    weight: FontWeight.w500,
                    color: PhoneLobbySpec.nightSoft,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _seatButton(PhoneStage stage) {
    final m = stage.m;
    final shown = _phase.seated;
    final Widget child;
    if (widget.phase == PhoneRoomPhase.starting) {
      child = SizedBox(
        height: m.px(62),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Flexible(
              child: MosiFitText(
                PhoneLobbyText.opening,
                style: _text(stage, 18, weight: FontWeight.w700),
              ),
            ),
            SizedBox(width: m.px(10)),
            MosiLoadingDots(size: m.px(6), color: LobbyProtoStyle.surface),
          ],
        ),
      );
    } else {
      child = PhonePill(
        key: const ValueKey('phone-find-seat'),
        label: widget.found ? PhoneLobbyText.found : PhoneLobbyText.findMe,
        onPressed: widget.onFindMe,
        fontSize: PhoneLobbySpec.buttonTextLarge,
        background: widget.found ? PhoneLobbySpec.me : LobbyProtoStyle.surface,
        foreground: widget.found
            ? LobbyProtoStyle.ink
            : LobbyProtoStyle.primaryDeep,
      );
    }
    return AnimatedPositioned(
      duration: MosiMotion.of(context, PhoneLobbySpec.fly),
      curve: PhoneLobbySpec.curve,
      left: m.px(widget.landscape ? 48 : 20),
      width: m.px(widget.landscape ? stage.width * .38 : stage.width - 40),
      bottom: m.px(stage.fromBottom(shown ? 24 : -80)),
      child: PhoneShown(shown: shown, child: child),
    );
  }

  // --- 게임 설명 ----------------------------------------------------------------

  List<Widget> _rules(PhoneStage stage, LobbyGameView game) => <Widget>[
    Positioned(
      key: const ValueKey('phone-room-rules'),
      left: stage.px(24),
      right: stage.px(24),
      top: stage.px(_coverHeight(stage) - 146 - 92),
      bottom: stage.px(stage.fromBottom(90)),
      child: SingleChildScrollView(
        child: PhoneRise(
          key: ValueKey<String>('phone-room-rules-${game.id}'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              MosiText(
                '${PhoneLobbyText.players(game.players)} · '
                '${PhoneLobbyText.minutes(game.playTime)}',
                style: _text(
                  stage,
                  16,
                  weight: FontWeight.w700,
                  color: PhoneLobbySpec.nightSoft,
                ),
              ),
              PhoneGameRules(
                game: game,
                color: LobbyProtoStyle.surface,
                accent: PhoneLobbySpec.me,
              ),
            ],
          ),
        ),
      ),
    ),
    Positioned(
      left: stage.px(20),
      right: stage.px(20),
      bottom: stage.px(stage.fromBottom(22)),
      child: PhoneRise(
        index: 1,
        child: PhonePill(
          key: const ValueKey('phone-room-guide-close'),
          label: PhoneLobbyText.close,
          onPressed: widget.onCloseGuide,
          height: 58,
          background: LobbyProtoStyle.surface,
          foreground: LobbyProtoStyle.primaryDeep,
        ),
      ),
    ),
  ];

  // --- 위쪽 줄 ------------------------------------------------------------------

  Widget _bar(PhoneStage stage) {
    final m = stage.m;
    final safe = MediaQuery.viewPaddingOf(context);
    final side = m.px(widget.landscape ? 44 : 20);
    return Positioned(
      left: math.max(side, widget.landscape ? safe.left : 0),
      right: math.max(side, widget.landscape ? safe.right : 0),
      top: m.px(widget.landscape ? 20 : stage.top(52)),
      height: m.px(46),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: <Widget>[
          if (widget.roomCode.isEmpty)
            const SizedBox.shrink()
          else
            Semantics(
              label: PhoneRoomText.code(widget.roomCode),
              excludeSemantics: true,
              child: Container(
                key: const ValueKey('phone-room-code'),
                height: m.px(46),
                alignment: Alignment.center,
                padding: EdgeInsets.symmetric(horizontal: m.px(20)),
                decoration: BoxDecoration(
                  color: LobbyProtoStyle.surface,
                  borderRadius: BorderRadius.circular(m.px(23)),
                ),
                child: MosiText(
                  widget.roomCode,
                  style: _text(
                    stage,
                    19,
                    spacing: 1.1,
                    color: LobbyProtoStyle.primary,
                  ),
                ),
              ),
            ),
          Builder(
            builder: (buttonContext) => PhonePill(
              key: const ValueKey('phone-room-leave'),
              label: PhoneLobbyText.leave,
              icon: Icons.logout_rounded,
              onPressed: () => widget.onLeave(mosiOriginOf(buttonContext)),
              expand: false,
              height: 46,
              fontSize: PhoneLobbySpec.buttonTextSmall,
              padding: 16,
              background: LobbyProtoStyle.inkA(.72),
            ),
          ),
        ],
      ),
    );
  }
}

/// 이름표를 단 사람 하나입니다. 들어올 때 위에서 떨어지고, 누르면 웃습니다.
class _Person extends StatefulWidget {
  const _Person({
    required this.player,
    required this.tagWidth,
    required this.tagSize,
    required this.drop,
    required this.found,
    required this.figureHeight,
  });

  final LobbyPlayerView player;
  final double tagWidth;
  final double tagSize;
  final bool drop;

  /// 여기가 내 자리라고 노란 원으로 알립니다.
  final bool found;
  final double figureHeight;

  /// 이름표가 캐릭터 발 아래로 내려오는 길이입니다. 여럿이라 캐릭터가 작아져도
  /// 이름표가 발끝만 살짝 덮습니다.
  static const double tagDrop = 18;

  @override
  State<_Person> createState() => _PersonState();
}

class _PersonState extends State<_Person> with TickerProviderStateMixin {
  late final AnimationController _drop = AnimationController(
    vsync: this,
    duration: PhoneLobbySpec.drop,
    value: widget.drop ? 0 : 1,
  );
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: PhoneLobbySpec.seatPulse,
  );
  int _cheer = 0;

  static const double _ring = 112;
  static const double _fall = 130;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _drop.value = 1;
    } else if (!_drop.isCompleted && !_drop.isAnimating) {
      unawaited(_drop.forward());
    }
    _syncPulse();
  }

  @override
  void didUpdateWidget(_Person oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.found == widget.found) return;
    if (widget.found) _cheer++;
    _syncPulse();
  }

  void _syncPulse() {
    if (widget.found && !MediaQuery.disableAnimationsOf(context)) {
      if (!_pulse.isAnimating) _pulse.repeat(reverse: true);
    } else {
      _pulse
        ..stop()
        ..value = 0;
    }
  }

  @override
  void dispose() {
    _drop.dispose();
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    final player = widget.player;
    return AnimatedBuilder(
      animation: _drop,
      builder: (context, child) {
        final t = _drop.value;
        final down = Curves.easeIn.transform((t / .55).clamp(0, 1));
        final squash = t > .55 && t < 1
            ? math.sin((t - .55) / .45 * math.pi)
            : 0.0;
        return Opacity(
          opacity: (t / .4).clamp(0, 1),
          child: Transform.translate(
            offset: Offset(0, -m.px(_fall) * (1 - down)),
            child: Transform.scale(
              scaleX: 1 + squash * .1,
              scaleY: 1 - squash * .12,
              alignment: Alignment.bottomCenter,
              child: child,
            ),
          ),
        );
      },
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.topCenter,
        children: <Widget>[
          Positioned(
            top: m.px(widget.figureHeight / 2 - _ring / 2),
            child: IgnorePointer(
              child: AnimatedScale(
                scale: widget.found ? 1 : 0,
                duration: MosiMotion.of(context, MosiMotion.emphasis),
                curve: Curves.easeOutBack,
                child: ScaleTransition(
                  scale: Tween<double>(begin: 1, end: 1.1).animate(_pulse),
                  child: Container(
                    width: m.px(_ring),
                    height: m.px(_ring),
                    decoration: const BoxDecoration(
                      color: PhoneLobbySpec.me,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ),
            ),
          ),
          Positioned.fill(
            bottom: m.px(_Person.tagDrop),
            child: AnimatedOpacity(
              opacity: player.offline ? .4 : 1,
              duration: MosiMotion.of(context, MosiMotion.state),
              child: PhoneLiveFigure(
                characterId: player.characterId,
                label: player.offline
                    ? '${player.name}, ${TabletLobbyText.offline}'
                    : player.name,
                cheer: _cheer,
              ),
            ),
          ),
          Positioned(
            bottom: 0,
            // 이름표는 캐릭터보다 넓을 수 있어 칸 밖까지 씁니다.
            child: ExcludeSemantics(
              child: UnconstrainedBox(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    PhoneNameTag(
                      name: player.name,
                      maxWidth: widget.tagWidth,
                      me: player.isMe,
                      fontSize: widget.tagSize,
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (player.offline)
            Positioned(
              top: 0,
              right: 0,
              child: Container(
                width: m.px(14),
                height: m.px(14),
                decoration: BoxDecoration(
                  color: LobbyProtoStyle.away,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: LobbyProtoStyle.surface,
                    width: m.px(2),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
