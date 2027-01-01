import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:game_kit/sound/sound_effects.dart';
import 'package:game_kit/sound/app_sounds.dart';
import 'package:flutter/material.dart';
import 'package:game_kit/mosi_ui/mosi_pressable.dart';
import 'package:game_kit/mosi_ui/mosi_text.dart';
import 'package:project00/platform/home/collection/lobby_progress.dart';
import 'package:project00/platform/home/newgui/common/lobby_canvas.dart';
import 'package:project00/platform/home/newgui/common/lobby_collection_strings.dart';
import 'package:project00/platform/home/newgui/common/lobby_controls.dart';
import 'package:project00/platform/home/newgui/common/lobby_game_cover.dart';
import 'package:project00/platform/home/newgui/common/lobby_models.dart';
import 'package:project00/platform/home/newgui/common/lobby_strings.dart';
import 'package:project00/platform/theme/lobby_collection_tokens.dart';
import 'package:project00/platform/theme/lobby_prototype_style.dart';
import 'package:project00/platform/theme/lobby_motion_tokens.dart';

/// 고른 게임을 누가 결제할지 정하고 그 사람 휴대폰으로 요청을 보내는 화면입니다.
///
/// 고른 표지가 왼쪽 위로 날아간 뒤([raised]) 오른쪽 판에서 사람을 고릅니다.
/// 태블릿에서는 결제 정보를 받지 않습니다.
class TabletLobbyPayLayer extends StatefulWidget {
  const TabletLobbyPayLayer({
    super.key,
    required this.game,
    required this.raised,
    required this.players,
    required this.onRequest,
    required this.onClose,
    this.random,
  });

  final LobbyGameView game;

  /// 표지가 왼쪽 위로 올라간 뒤인지입니다.
  final bool raised;

  /// 방에 있는 사람입니다. 연결이 끊긴 사람은 고를 수 없습니다.
  final List<LobbyPlayerView> players;

  /// 고른 사람에게 요청을 보내고 진행 상태를 돌려줍니다. 구독을 끊으면 요청을
  /// 거둡니다.
  final Stream<LobbyPayRequestStatus> Function(LobbyPlayerView payer) onRequest;
  final VoidCallback onClose;

  /// 테스트에서 뽑기 결과를 고정할 때 씁니다.
  final math.Random? random;

  /// 닫힐 때 표지가 제자리로 돌아오는 시간입니다.
  static const Duration closeDuration = Duration(milliseconds: 650);
  static const Duration _fade = LobbyMotion.move;
  static const Cubic _curve = Cubic(.65, 0, .35, 1);

  @override
  State<TabletLobbyPayLayer> createState() => _TabletLobbyPayLayerState();
}

class _TabletLobbyPayLayerState extends State<TabletLobbyPayLayer> {
  late final math.Random _random = widget.random ?? math.Random();
  StreamSubscription<LobbyPayRequestStatus>? _request;
  Timer? _draw;

  /// 요청을 받을 사람과, 뽑는 동안 불이 들어온 사람입니다.
  String? _payerId;
  String? _hotId;
  bool _drawn = false;
  String _notice = '';
  LobbyPayRequestStatus? _status;

  @override
  void didUpdateWidget(TabletLobbyPayLayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    // 고른 사람이 나가거나 연결이 끊기면 다시 고르게 합니다.
    final id = _payerId;
    if (id != null &&
        _status != LobbyPayRequestStatus.done &&
        !_available.any((player) => player.id == id)) {
      unawaited(_request?.cancel());
      _request = null;
      _status = null;
      _payerId = null;
      _drawn = false;
    }
  }

  @override
  void dispose() {
    _draw?.cancel();
    unawaited(_request?.cancel());
    super.dispose();
  }

  List<LobbyPlayerView> get _people =>
      widget.players.where((player) => !player.left).toList(growable: false);

  List<LobbyPlayerView> get _available =>
      _people.where((player) => !player.offline).toList(growable: false);

  LobbyPlayerView? get _payer {
    for (final player in _people) {
      if (player.id == _payerId) return player;
    }
    return null;
  }

  bool get _drawing => _draw != null;

  void _pick(LobbyPlayerView player) {
    if (_drawing || player.offline) return;
    setState(() {
      _payerId = player.id;
      _drawn = false;
      _notice = '';
    });
  }

  /// 불이 한 사람씩 옮겨 가다가 점점 느려지며 멈춥니다.
  void _startDraw() {
    final people = _available;
    if (_drawing || people.isEmpty) return;
    final winner = _random.nextInt(people.length);
    if (people.length == 1 || MediaQuery.disableAnimationsOf(context)) {
      SoundEffects.play(context, AppSounds.picked);
      setState(() {
        _payerId = people[winner].id;
        _drawn = true;
        _notice = '';
      });
      return;
    }
    const steps = LobbyCollectionSpec.drawIntervals;
    // 마지막 걸음이 뽑힌 사람에게 닿도록 시작 자리를 거꾸로 맞춥니다.
    final start = winner - (steps.length - 1);
    void hop(int step) {
      if (!mounted) return;
      final current = _available;
      if (current.isEmpty) {
        setState(() {
          _draw = null;
          _hotId = null;
        });
        return;
      }
      final player = current[(start + step) % current.length];
      final last = step == steps.length - 1;
      SoundEffects.play(context, last ? AppSounds.picked : AppSounds.spin);
      setState(() {
        _hotId = last ? null : player.id;
        if (last) {
          _draw = null;
          _payerId = player.id;
          _drawn = true;
        }
      });
      if (!last) {
        _draw = Timer(Duration(milliseconds: steps[step]), () => hop(step + 1));
      }
    }

    setState(() {
      _payerId = null;
      _drawn = false;
      _notice = '';
      _draw = Timer(Duration.zero, () => hop(0));
    });
  }

  void _send() {
    final payer = _payer;
    if (payer == null || _drawing) return;
    SoundEffects.play(context, AppSounds.send);
    setState(() {
      _status = LobbyPayRequestStatus.sent;
      _notice = '';
    });
    unawaited(_request?.cancel());
    _request = widget
        .onRequest(payer)
        .listen(
          (status) => _onStatus(payer, status),
          onError: (Object _) => _onStatus(payer, LobbyPayRequestStatus.failed),
        );
  }

  void _onStatus(LobbyPlayerView payer, LobbyPayRequestStatus status) {
    if (!mounted) return;
    if (status.waiting || status == LobbyPayRequestStatus.done) {
      if (status == LobbyPayRequestStatus.done && _status != status) {
        SoundEffects.play(context, AppSounds.buy);
      }
      setState(() => _status = status);
      return;
    }
    SoundEffects.play(context, AppSounds.declined);
    _backToPicking(
      status == LobbyPayRequestStatus.declined
          ? LobbyPayerText.declined(payer.name)
          : LobbyPayerText.requestLater,
    );
  }

  void _backToPicking([String notice = '']) {
    unawaited(_request?.cancel());
    _request = null;
    setState(() {
      _status = null;
      _payerId = null;
      _drawn = false;
      _notice = notice;
    });
  }

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    final raised = widget.raised;
    final coverSize = raised ? 230.0 : 240.0;
    return Stack(
      children: <Widget>[
        AnimatedOpacity(
          opacity: raised ? 1 : 0,
          duration: const Duration(milliseconds: 500),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
            child: DecoratedBox(
              decoration: BoxDecoration(gradient: LobbyProtoStyle.veil),
              child: const SizedBox.expand(),
            ),
          ),
        ),
        AnimatedPositioned(
          duration: TabletLobbyPayLayer.closeDuration,
          curve: TabletLobbyPayLayer._curve,
          left: raised ? m.px(48) : m.centeredLeft(477, 240),
          top: raised ? m.px(40) : m.centeredTop(297, 240),
          width: m.px(coverSize),
          height: m.px(coverSize),
          child: LobbyGameCover(
            game: widget.game,
            size: coverSize,
            radius: raised ? 26 : 28,
            titleSize: raised ? 30 : 32,
          ),
        ),
        Positioned(
          left: m.px(48),
          top: m.px(300),
          width: m.px(330),
          child: _reveal(const Offset(0, .05), _Order(game: widget.game)),
        ),
        Positioned(
          left: m.px(430),
          right: m.px(48),
          top: m.px(40),
          bottom: m.px(40),
          child: _reveal(
            const Offset(.05, 0),
            Container(
              padding: EdgeInsets.fromLTRB(
                m.px(32),
                m.px(30),
                m.px(32),
                m.px(28),
              ),
              decoration: BoxDecoration(
                color: LobbyProtoStyle.surfaceA(.94),
                borderRadius: BorderRadius.circular(m.px(32)),
                border: Border.all(color: LobbyProtoStyle.border),
                boxShadow: LobbyProtoStyle.floatShadow(m.scale),
              ),
              child: _panel(m),
            ),
          ),
        ),
      ],
    );
  }

  Widget _reveal(Offset from, Widget child) => AnimatedSlide(
    offset: widget.raised ? Offset.zero : from,
    duration: TabletLobbyPayLayer._fade,
    child: AnimatedOpacity(
      opacity: widget.raised ? 1 : 0,
      duration: TabletLobbyPayLayer._fade,
      child: child,
    ),
  );

  Widget _panel(LobbyMetrics m) {
    final payer = _payer;
    final status = _status;
    if (status == LobbyPayRequestStatus.done) {
      return _Done(payerName: payer?.name, onClose: widget.onClose);
    }
    if (status != null && payer != null) {
      return _Sent(
        game: widget.game,
        payer: payer,
        status: status,
        onCancel: widget.onClose,
        onChange: _backToPicking,
      );
    }
    return _picking(m, payer);
  }

  Widget _picking(LobbyMetrics m, LobbyPlayerView? payer) {
    final locale = Localizations.maybeLocaleOf(context);
    final people = _people;
    final String message;
    if (people.isEmpty) {
      message = LobbyPayerText.empty;
    } else if (_notice.isNotEmpty) {
      message = _notice;
    } else if (_drawing) {
      message = LobbyPayerText.spinning;
    } else if (payer != null && _drawn) {
      message = LobbyPayerText.picked(payer.name);
    } else {
      message = payer == null ? LobbyPayerText.choose : '';
    }
    final highlight = payer != null && _drawn;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        MosiText(
          LobbyPayerText.question,
          style: LobbyProtoStyle.text(
            m.px(32),
            weight: FontWeight.w900,
            letterSpacing: m.px(-.7),
            locale: locale,
          ),
        ),
        SizedBox(height: m.px(6)),
        MosiText(
          LobbyPayerText.subtitle,
          style: LobbyProtoStyle.text(
            m.px(17),
            color: LobbyProtoStyle.textMuted,
            locale: locale,
          ),
        ),
        Expanded(
          child: Center(
            child: SingleChildScrollView(
              padding: EdgeInsets.symmetric(vertical: m.px(16)),
              child: Wrap(
                alignment: WrapAlignment.center,
                spacing: m.px(12),
                runSpacing: m.px(26),
                children: <Widget>[
                  for (final player in people)
                    _PayerChoice(
                      key: ValueKey<String>('lobby-payer-${player.id}'),
                      player: player,
                      // 아홉 명부터는 판 안에 들어가도록 줄입니다.
                      scale: people.length > 8 ? .7 : 1,
                      selected: _drawing
                          ? player.id == _hotId
                          : player.id == _payerId,
                      onPressed: () => _pick(player),
                    ),
                ],
              ),
            ),
          ),
        ),
        ConstrainedBox(
          constraints: BoxConstraints(minHeight: m.px(30)),
          child: Semantics(
            liveRegion: true,
            child: MosiText(
              message,
              textAlign: TextAlign.center,
              style: LobbyProtoStyle.text(
                m.px(19),
                weight: FontWeight.w700,
                color: highlight
                    ? LobbyProtoStyle.primary
                    : LobbyProtoStyle.textBody,
                locale: locale,
              ),
            ),
          ),
        ),
        SizedBox(height: m.px(14)),
        Row(
          children: <Widget>[
            Expanded(
              flex: 8,
              child: LobbyGhostButton(
                key: const ValueKey('lobby-pay-cancel'),
                label: LobbyPayerText.cancel,
                onPressed: widget.onClose,
                height: 64,
                radius: 20,
                fontSize: 18,
                fontWeight: FontWeight.w500,
                foreground: LobbyProtoStyle.ink,
                expand: true,
              ),
            ),
            SizedBox(width: m.px(10)),
            Expanded(
              flex: 12,
              child: LobbyGhostButton(
                key: const ValueKey('lobby-pay-random'),
                label: _drawn ? LobbyPayerText.again : LobbyPayerText.random,
                onPressed: _drawing || _available.isEmpty ? null : _startDraw,
                height: 64,
                radius: 20,
                fontSize: 19,
                fontWeight: FontWeight.w900,
                horizontalPadding: 8,
                expand: true,
                icon: Icon(
                  Icons.casino_outlined,
                  size: m.px(24),
                  color: LobbyProtoStyle.primary,
                ),
              ),
            ),
            SizedBox(width: m.px(10)),
            Expanded(
              flex: 17,
              child: LobbyPrimaryButton(
                key: const ValueKey('lobby-pay-send'),
                label: LobbyPayerText.send,
                semanticLabel: payer == null
                    ? null
                    : LobbyPayerText.sendTo(payer.name),
                onPressed: payer == null || _drawing ? null : _send,
                height: 64,
                radius: 20,
                fontSize: 19,
                fontWeight: FontWeight.w900,
                horizontalPadding: 8,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// 왼쪽 주문 내용입니다. 아직 가격을 모르면 금액 칸을 그리지 않습니다.
class _Order extends StatelessWidget {
  const _Order({required this.game});

  final LobbyGameView game;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    final locale = Localizations.maybeLocaleOf(context);
    final price = game.price;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        MosiText(
          TabletLobbyText.payTitle,
          style: LobbyProtoStyle.text(
            m.px(15),
            color: LobbyProtoStyle.textSubtle,
            locale: locale,
          ),
        ),
        SizedBox(height: m.px(2)),
        MosiText(
          game.name,
          style: LobbyProtoStyle.title(m.px(40), locale: locale),
        ),
        if (price != null) ...<Widget>[
          SizedBox(height: m.px(22)),
          LobbyGlassPanel(
            radius: 24,
            padding: EdgeInsets.symmetric(
              horizontal: m.px(22),
              vertical: m.px(20),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                MosiText(
                  TabletLobbyText.payTotal,
                  style: LobbyProtoStyle.text(
                    m.px(16),
                    weight: FontWeight.w700,
                    locale: locale,
                  ),
                ),
                MosiText(
                  price,
                  style: LobbyProtoStyle.text(
                    m.px(28),
                    weight: FontWeight.w900,
                    color: LobbyProtoStyle.primary,
                    locale: locale,
                  ),
                ),
              ],
            ),
          ),
        ],
        SizedBox(height: m.px(14)),
        MosiText(
          TabletLobbyText.payOwn,
          style: LobbyProtoStyle.text(
            m.px(14),
            height: 1.55,
            color: LobbyProtoStyle.textMuted,
            locale: locale,
          ),
        ),
      ],
    );
  }
}

class _PayerChoice extends StatelessWidget {
  const _PayerChoice({
    super.key,
    required this.player,
    required this.selected,
    required this.onPressed,
    this.scale = 1,
  });

  final LobbyPlayerView player;
  final bool selected;
  final VoidCallback onPressed;
  final double scale;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    final locale = Localizations.maybeLocaleOf(context);
    return MosiPressable(
      onPressed: player.offline ? null : onPressed,
      semanticLabel: player.offline
          ? '${player.name}, ${LobbyPayerText.offline}'
          : player.name,
      haptic: true,
      builder: (context, pressed) => Semantics(
        selected: selected,
        child: SizedBox(
          width: m.px(LobbyCollectionSpec.payerWidth * scale),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              AnimatedScale(
                scale: selected ? 1.04 : 1,
                duration: MosiPressable.pressDuration,
                child: LobbyAvatar(
                  player: player,
                  diameter: LobbyCollectionSpec.payerFace * scale,
                  ringWidth: selected ? 6 : 3,
                  ringColor: selected
                      ? LobbyProtoStyle.primary
                      : LobbyProtoStyle.primaryA(.14),
                ),
              ),
              SizedBox(height: m.px(18 * scale)),
              MosiFitText(
                player.name,
                style: LobbyProtoStyle.text(
                  m.px(LobbyCollectionSpec.payerFont * scale),
                  weight: selected ? FontWeight.w900 : FontWeight.w500,
                  locale: locale,
                ),
              ),
              SizedBox(
                height: m.px(20),
                child: player.offline
                    ? MosiFitText(
                        LobbyPayerText.offline,
                        style: LobbyProtoStyle.text(
                          m.px(14),
                          color: LobbyProtoStyle.textSubtle,
                          locale: locale,
                        ),
                      )
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 요청을 보내고 기다리는 화면입니다.
class _Sent extends StatelessWidget {
  const _Sent({
    required this.game,
    required this.payer,
    required this.status,
    required this.onCancel,
    required this.onChange,
  });

  final LobbyGameView game;
  final LobbyPlayerView payer;
  final LobbyPayRequestStatus status;
  final VoidCallback onCancel;
  final VoidCallback onChange;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    final locale = Localizations.maybeLocaleOf(context);
    final paying = status == LobbyPayRequestStatus.paying;
    final steps = <(String, bool)>[
      (LobbyPayerText.stepSent, true),
      (LobbyPayerText.stepPaying, paying),
      (LobbyPayerText.stepDone, false),
    ];
    return Column(
      children: <Widget>[
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  LobbyGameCover(
                    game: game,
                    size: 130,
                    radius: 22,
                    showTitle: false,
                  ),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: m.px(26)),
                    child: Icon(
                      Icons.arrow_forward_rounded,
                      size: m.px(44),
                      color: LobbyProtoStyle.primary,
                    ),
                  ),
                  LobbyAvatar(
                    player: payer,
                    diameter: LobbyCollectionSpec.payerFace,
                    ringWidth: 5,
                    ringColor: LobbyProtoStyle.primary,
                  ),
                ],
              ),
              SizedBox(height: m.px(34)),
              Semantics(
                liveRegion: true,
                child: MosiText(
                  LobbyPayerText.sentTo(payer.name),
                  textAlign: TextAlign.center,
                  style: LobbyProtoStyle.text(
                    m.px(32),
                    weight: FontWeight.w900,
                    letterSpacing: m.px(-.7),
                    locale: locale,
                  ),
                ),
              ),
              SizedBox(height: m.px(8)),
              MosiText(
                LobbyPayerText.sentSub,
                style: LobbyProtoStyle.text(
                  m.px(17),
                  color: LobbyProtoStyle.textMuted,
                  locale: locale,
                ),
              ),
              SizedBox(height: m.px(28)),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: m.px(22),
                children: <Widget>[
                  for (final (label, on) in steps)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Container(
                          width: m.px(10),
                          height: m.px(10),
                          decoration: BoxDecoration(
                            color: on
                                ? LobbyProtoStyle.primary
                                : LobbyProtoStyle.inkA(.2),
                            shape: BoxShape.circle,
                          ),
                        ),
                        SizedBox(width: m.px(8)),
                        MosiText(
                          label,
                          style: LobbyProtoStyle.text(
                            m.px(16),
                            weight: FontWeight.w700,
                            color: on
                                ? LobbyProtoStyle.primaryDeep
                                : LobbyProtoStyle.textSubtle,
                            locale: locale,
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ],
          ),
        ),
        Row(
          children: <Widget>[
            Expanded(
              flex: 10,
              child: LobbyGhostButton(
                key: const ValueKey('lobby-pay-cancel'),
                label: LobbyPayerText.cancel,
                onPressed: onCancel,
                height: 64,
                radius: 20,
                fontSize: 18,
                fontWeight: FontWeight.w500,
                foreground: LobbyProtoStyle.ink,
                expand: true,
              ),
            ),
            SizedBox(width: m.px(10)),
            Expanded(
              flex: 16,
              child: LobbyGhostButton(
                key: const ValueKey('lobby-pay-change'),
                label: LobbyPayerText.change,
                onPressed: onChange,
                height: 64,
                radius: 20,
                fontSize: 19,
                fontWeight: FontWeight.w900,
                expand: true,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _Done extends StatelessWidget {
  const _Done({required this.payerName, required this.onClose});

  final String? payerName;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    final locale = Localizations.maybeLocaleOf(context);
    final name = payerName;
    return Column(
      children: <Widget>[
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Container(
                width: m.px(96),
                height: m.px(96),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: LobbyProtoStyle.primary,
                  shape: BoxShape.circle,
                  boxShadow: LobbyProtoStyle.primaryShadow(m.scale, alpha: .35),
                ),
                child: Icon(
                  Icons.check_rounded,
                  size: m.px(46),
                  color: LobbyProtoStyle.surface,
                ),
              ),
              SizedBox(height: m.px(24)),
              MosiText(
                TabletLobbyText.payDone,
                style: LobbyProtoStyle.text(
                  m.px(30),
                  weight: FontWeight.w900,
                  letterSpacing: m.px(-.5),
                  locale: locale,
                ),
              ),
              SizedBox(height: m.px(10)),
              MosiText(
                TabletLobbyText.payDoneSub,
                textAlign: TextAlign.center,
                style: LobbyProtoStyle.text(
                  m.px(17),
                  height: 1.6,
                  color: LobbyProtoStyle.textBody,
                  locale: locale,
                ),
              ),
              if (name != null) ...<Widget>[
                SizedBox(height: m.px(8)),
                MosiText(
                  LobbyPayerText.paidBy(name),
                  style: LobbyProtoStyle.text(
                    m.px(15),
                    color: LobbyProtoStyle.textSubtle,
                    locale: locale,
                  ),
                ),
              ],
            ],
          ),
        ),
        LobbyGhostButton(
          key: const ValueKey('lobby-pay-done'),
          label: TabletLobbyText.payOk,
          onPressed: onClose,
          height: 64,
          radius: 20,
          fontSize: 18,
          fontWeight: FontWeight.w500,
          foreground: LobbyProtoStyle.ink,
          expand: true,
        ),
      ],
    );
  }
}
