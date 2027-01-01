import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:game_kit/characters/character_mood.dart';
import 'package:game_kit/characters/character_mood_view.dart';
import 'package:game_kit/models/game_room_context.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:game_kit/mosi_ui/mosi_text.dart';
import 'package:project00/platform/home/newgui/common/game_start_gate.dart';
import 'package:project00/platform/home/newgui/common/game_start_parts.dart';
import 'package:project00/platform/home/newgui/common/lobby_canvas.dart';
import 'package:project00/platform/home/newgui/common/lobby_models.dart';
import 'package:project00/platform/home/newgui/common/lobby_strings.dart';
import 'package:project00/platform/theme/game_start_tokens.dart';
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
      color: LobbyProtoStyle.ink,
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
              builder: (_, _) => wide ? _wide(m, safe) : _tall(m, safe),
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

  Widget _character(double size) {
    final me = _players.where((player) => player.uid == uid).firstOrNull;
    return ExcludeSemantics(
      child: GameStartBob(
        height: size * .05,
        child: CharacterMoodView(
          characterId: me?.characterId,
          size: size,
          mood: stage == GameStartStage.ready
              ? CharacterMood.laugh
              : CharacterMood.happy,
        ),
      ),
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

  /// 함께하는 사람들의 얼굴입니다. 아직 연결되지 않은 사람은 흐립니다.
  Widget _faces(LobbyMetrics m, WrapAlignment alignment) {
    final players = _players;
    final many = players.length > 4;
    final cell = m.px(many ? 50 : 60), face = m.px(many ? 44 : 52);
    // 긴 닉네임은 칸을 조금 넓히고, 그래도 길면 작게 씁니다.
    final widest = m.px(many ? 76 : 96);
    return Wrap(
      alignment: alignment,
      spacing: m.px(many ? 8 : 16),
      runSpacing: m.px(8),
      children: [
        for (final player in players)
          ConstrainedBox(
            constraints: BoxConstraints(minWidth: cell, maxWidth: widest),
            child: AnimatedOpacity(
              opacity: _online(player) ? 1 : .45,
              duration: GameStartSpec.state,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: face,
                    height: face,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: LobbyProtoStyle.primarySoft,
                    ),
                    child: MosiFace(
                      characterId: player.characterId,
                      size: face * .88,
                    ),
                  ),
                  SizedBox(height: m.px(5)),
                  MosiFitText(
                    player.nickname,
                    style: LobbyProtoStyle.text(
                      m.px(14),
                      weight: FontWeight.w700,
                      color: GameStartSpec.text,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _tall(LobbyMetrics m, EdgeInsets safe) => Stack(
    fit: StackFit.expand,
    children: [
      GameStartBackdrop(game: game, shade: GameStartSpec.phoneShade),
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
            _character(m.px(220)),
            SizedBox(height: m.px(8)),
            _texts(m, align: TextAlign.center),
            SizedBox(height: m.px(32)),
            _faces(m, WrapAlignment.center),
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

  Widget _wide(LobbyMetrics m, EdgeInsets safe) => Stack(
    fit: StackFit.expand,
    children: [
      GameStartBackdrop(game: game, shade: GameStartSpec.wideShade),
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
              child: Center(child: _character(m.px(220))),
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
                  _faces(m, WrapAlignment.start),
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
