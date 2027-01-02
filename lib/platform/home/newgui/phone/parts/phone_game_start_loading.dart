import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:game_kit/models/game_room_context.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart' show MosiBalancedText;
import 'package:game_kit/mosi_ui/mosi_motion.dart';
import 'package:project00/platform/home/newgui/common/game_start_gate.dart';
import 'package:project00/platform/home/newgui/common/game_start_parts.dart';
import 'package:project00/platform/home/newgui/common/lobby_canvas.dart';
import 'package:project00/platform/home/newgui/common/lobby_models.dart';
import 'package:project00/platform/home/newgui/common/lobby_strings.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_stage_parts.dart';
import 'package:project00/platform/theme/game_start_tokens.dart';
import 'package:project00/platform/theme/lobby_phone_tokens.dart';
import 'package:project00/platform/theme/lobby_prototype_style.dart';

/// 태블릿에서 게임이 열리는 동안 휴대폰에 보이는 화면입니다. 모든 게임이 함께 씁니다.
///
/// 휴대폰을 가로로 쓰는 게임에서는 캐릭터를 왼쪽에, 글자를 오른쪽에 둡니다.
class PhoneGameStartLoading extends StatelessWidget {
  const PhoneGameStartLoading({
    super.key,
    required this.game,
    required this.room,
    required this.uid,
    required this.stage,
  });

  final LobbyGameView game;
  final GameRoomContext room;

  /// 내 uid입니다.
  final String? uid;
  final GameStartStage stage;

  @override
  Widget build(BuildContext context) {
    final safe = MediaQuery.viewPaddingOf(context);
    return Material(
      color: PhoneLobbySpec.night,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth > constraints.maxHeight;
          final m = LobbyMetrics(
            size: constraints.biggest,
            design: wide
                ? GameStartSpec.phoneWide
                : LobbyProtoStyle.phoneCanvas,
          );
          return LobbyMetricsScope(
            metrics: m,
            child: ListenableBuilder(
              listenable: room,
              builder: (context, _) =>
                  wide ? _wide(context, m, safe) : _tall(context, m, safe),
            ),
          );
        },
      ),
    );
  }

  List<GameRoomPlayer> get _players => [
    for (final player in room.players)
      if (player.isPlayer && player.isActive) player,
  ];

  bool _online(GameRoomPlayer player) =>
      player.uid == uid || player.isConnected;

  Widget _character(LobbyMetrics m, double size) {
    final me = _players.where((player) => player.uid == uid).firstOrNull;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ExcludeSemantics(
          child: GameStartBob(
            height: size * .05,
            child: SizedBox.square(
              dimension: size,
              child: PhoneFigure(
                characterId: me?.characterId,
                laugh: stage == GameStartStage.ready,
              ),
            ),
          ),
        ),
        if (me != null)
          PhoneNameTag(
            name: me.nickname,
            maxWidth: size / m.scale,
            me: true,
            fontSize: PhoneLobbySpec.tagTextMine,
          ),
      ],
    );
  }

  (String, String) get _message {
    if (stage == GameStartStage.ready) {
      return (GameStartText.phoneReady, GameStartText.soon);
    }
    final players = _players;
    final late = players.where((player) => !_online(player)).firstOrNull;
    return (
      GameStartText.phonePreparing,
      late != null
          ? GameStartText.waitingFor(late.nickname)
          : GameStartText.count(players.where(_online).length, players.length),
    );
  }

  Widget _texts(LobbyMetrics m, {required TextAlign align}) {
    final (title, detail) = _message;
    return Semantics(
      liveRegion: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: align == TextAlign.center
            ? CrossAxisAlignment.center
            : CrossAxisAlignment.start,
        children: [
          MosiBalancedText(
            title,
            textAlign: align,
            style: LobbyProtoStyle.text(
              m.px(28),
              weight: FontWeight.w900,
              color: GameStartSpec.text,
              height: 1.36,
              letterSpacing: -.6,
            ),
          ),
          SizedBox(height: m.px(6)),
          MosiBalancedText(
            detail,
            textAlign: align,
            style: LobbyProtoStyle.text(
              m.px(16),
              color: GameStartSpec.textSoft,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  /// 함께하는 친구들입니다. 아직 연결되지 않은 사람은 흐립니다.
  Widget _friends(BuildContext context, LobbyMetrics m, {required bool start}) {
    final players = [
      for (final player in _players)
        if (player.uid != uid) player,
    ];
    final many = players.length > 5;
    final width = many ? 42.0 : 52.0, step = many ? 50.0 : 66.0;
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: start ? Alignment.centerLeft : Alignment.center,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final player in players)
            SizedBox(
              width: m.px(step),
              child: AnimatedOpacity(
                opacity: _online(player) ? 1 : .4,
                duration: MosiMotion.of(context, GameStartSpec.state),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ExcludeSemantics(
                      child: SizedBox(
                        width: m.px(width),
                        height: m.px(width * 1.1),
                        child: PhoneFigure(
                          characterId: player.characterId,
                          laugh: stage == GameStartStage.ready,
                        ),
                      ),
                    ),
                    PhoneNameTag(name: player.nickname, maxWidth: step - 3),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _tall(BuildContext context, LobbyMetrics m, EdgeInsets safe) => Stack(
    fit: StackFit.expand,
    children: [
      _Arrive(
        child: GameStartBackdrop(game: game, shade: GameStartSpec.phoneShade),
      ),
      Padding(
        padding: EdgeInsets.fromLTRB(
          m.px(24),
          math.max(m.px(66), safe.top + m.px(16)),
          m.px(24),
          math.max(m.px(60), safe.bottom + m.px(24)),
        ),
        child: Column(
          children: [
            GameStartTitle(game.name, size: m.px(44)),
            const Spacer(),
            _character(m, m.px(236)),
            SizedBox(height: m.px(8)),
            _texts(m, align: TextAlign.center),
            SizedBox(height: m.px(32)),
            _friends(context, m, start: false),
            SizedBox(height: m.px(28)),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: m.px(16)),
              child: GameStartBar(stage: stage, scale: m.scale),
            ),
          ],
        ),
      ),
    ],
  );

  Widget _wide(BuildContext context, LobbyMetrics m, EdgeInsets safe) => Stack(
    fit: StackFit.expand,
    children: [
      _Arrive(
        child: GameStartBackdrop(game: game, shade: GameStartSpec.wideShade),
      ),
      Padding(
        padding: EdgeInsets.fromLTRB(
          math.max(m.px(48), safe.left),
          m.px(36),
          math.max(m.px(48), safe.right),
          m.px(40),
        ),
        child: Row(
          children: [
            SizedBox(
              width: m.px(270),
              child: Center(child: _character(m, m.px(236))),
            ),
            SizedBox(width: m.px(40)),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: GameStartTitle(game.name, size: m.px(34)),
                  ),
                  SizedBox(height: m.px(12)),
                  _texts(m, align: TextAlign.start),
                  SizedBox(height: m.px(20)),
                  _friends(context, m, start: true),
                  const Spacer(),
                  GameStartBar(stage: stage, scale: m.scale),
                ],
              ),
            ),
          ],
        ),
      ),
    ],
  );
}

/// 자리 배치의 탁자 위 태블릿에 있던 표지가 화면을 가득 채우며 나타납니다.
class _Arrive extends StatelessWidget {
  const _Arrive({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final m = LobbyMetrics.of(context);
      final full = Offset.zero & box.biggest;
      final from = Rect.fromCenter(
        center: full.center,
        width: m.px(164),
        height: m.px(116),
      );
      return TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: MosiMotion.of(context, PhoneLobbySpec.cover),
        curve: PhoneLobbySpec.curve,
        child: child,
        builder: (context, t, child) => Stack(
          children: [
            Positioned.fromRect(
              rect: Rect.lerp(from, full, t)!,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(m.px(14) * (1 - t)),
                child: child,
              ),
            ),
          ],
        ),
      );
    },
  );
}
