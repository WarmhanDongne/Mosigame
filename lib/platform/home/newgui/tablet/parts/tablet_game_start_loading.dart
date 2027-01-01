import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:game_kit/characters/character_mood_view.dart';
import 'package:game_kit/models/game_room_context.dart';
import 'package:game_kit/mosi_ui/mosi_motion.dart';
import 'package:game_kit/mosi_ui/mosi_text.dart';
import 'package:project00/platform/home/newgui/common/game_start_gate.dart';
import 'package:project00/platform/home/newgui/common/game_start_parts.dart';
import 'package:project00/platform/home/newgui/common/lobby_controls.dart';
import 'package:project00/platform/home/newgui/common/lobby_canvas.dart';
import 'package:project00/platform/home/newgui/common/lobby_models.dart';
import 'package:project00/platform/home/newgui/common/lobby_strings.dart';
import 'package:project00/platform/theme/game_start_tokens.dart';
import 'package:project00/platform/theme/lobby_prototype_style.dart';
import 'package:project00/platform/theme/lobby_seat_tokens.dart';

/// 설정 완료부터 게임이 열릴 때까지의 태블릿 화면입니다. 모든 게임이 함께 씁니다.
///
/// 캐릭터는 자리 배치에서 정한 곳에 서 있고, 휴대폰이 연결된 사람부터 초록 고리가
/// 찹니다. 이름은 각자 앉은 쪽에서 읽도록 가운데를 향해 돌립니다.
class TabletGameStartLoading extends StatelessWidget {
  const TabletGameStartLoading({
    super.key,
    required this.game,
    required this.seats,
    required this.stage,
    this.people,
    this.onRetry,
    this.onLobby,
  });

  final LobbyGameView game;

  /// 화면 크기와 안전 영역을 받아 자리를 돌려줍니다.
  final List<GameStartSeat> Function(Size viewport, EdgeInsets safe) seats;
  final GameStartStage stage;
  final GameRoomContext? people;
  final VoidCallback? onRetry;
  final VoidCallback? onLobby;

  @override
  Widget build(BuildContext context) {
    final safe = MediaQuery.paddingOf(context);
    return Material(
      color: LobbyProtoStyle.ink,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = constraints.biggest;
          final metrics = LobbyMetrics(
            size: size,
            design: LobbyProtoStyle.tabletCanvas,
          );
          Widget content(BuildContext context, [Widget? _]) =>
              _content(metrics, safe, _online());
          final people = this.people;
          return LobbyMetricsScope(
            metrics: metrics,
            child: people == null
                ? content(context)
                : ListenableBuilder(listenable: people, builder: content),
          );
        },
      ),
    );
  }

  /// 휴대폰이 연결된 사람들입니다. 방을 모르면 모두 연결된 것으로 봅니다.
  Set<String>? _online() {
    final people = this.people;
    if (people == null) return null;
    return {
      for (final player in people.players)
        if (player.isConnected) player.uid,
    };
  }

  Widget _content(LobbyMetrics m, EdgeInsets safe, Set<String>? online) {
    final seats = this.seats(m.size, safe);
    final failed = stage == GameStartStage.failed;
    bool on(GameStartSeat seat) => online?.contains(seat.player.uid) ?? true;
    final late = seats.where((seat) => !on(seat)).firstOrNull;
    final message = stage == GameStartStage.ready
        ? GameStartText.go
        : late != null
        ? GameStartText.waitingFor(late.player.nickname)
        : GameStartText.preparing;
    // 위쪽 가운데에 앉은 사람이 있으면 이름을 왼쪽 위로 비켜 줍니다.
    final topTaken =
        !failed &&
        seats.any(
          (seat) =>
              seat.center.dy < m.size.height * .3 &&
              (seat.center.dx - m.size.width / 2).abs() < m.px(240),
        );
    final scale = m.scale * LobbySeatSpec.cardScale(seats.length) * .92;
    return Stack(
      fit: StackFit.expand,
      children: [
        GameStartBackdrop(game: game, shade: GameStartSpec.tabletShade),
        Positioned(
          left: m.px(40),
          right: m.px(40),
          top: math.max(m.px(28), safe.top),
          child: Align(
            alignment: topTaken ? Alignment.topLeft : Alignment.topCenter,
            child: GameStartTitle(game.name, size: m.px(52)),
          ),
        ),
        if (!failed)
          for (final seat in seats)
            Positioned(
              left: seat.center.dx,
              top: seat.center.dy,
              child: FractionalTranslation(
                translation: const Offset(-.5, -.5),
                child: Transform.rotate(
                  // 위쪽(이름)이 화면 가운데를 향합니다.
                  angle:
                      (m.size.center(Offset.zero) - seat.center).direction +
                      math.pi / 2,
                  child: _Seat(seat: seat, online: on(seat), scale: scale),
                ),
              ),
            ),
        if (!failed)
          Positioned(
            left: 0,
            right: 0,
            bottom: math.max(m.px(34), safe.bottom),
            child: Center(
              child: SizedBox(
                width: m.px(500),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Semantics(
                      liveRegion: true,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: MosiText(
                          message,
                          maxLines: 1,
                          style: LobbyProtoStyle.text(
                            m.px(22),
                            weight: FontWeight.w700,
                            color: GameStartSpec.text,
                          ).copyWith(shadows: gameStartTextShadow(m.scale)),
                        ),
                      ),
                    ),
                    SizedBox(height: m.px(12)),
                    GameStartBar(stage: stage, scale: m.scale),
                  ],
                ),
              ),
            ),
          )
        else
          Center(
            child: _Failed(m: m, onRetry: onRetry, onLobby: onLobby),
          ),
      ],
    );
  }
}

class _Seat extends StatelessWidget {
  const _Seat({required this.seat, required this.online, required this.scale});

  final GameStartSeat seat;
  final bool online;
  final double scale;

  @override
  Widget build(BuildContext context) {
    double px(double value) => value * scale;
    return Semantics(
      label: seat.player.nickname,
      excludeSemantics: true,
      child: SizedBox.square(
        dimension: px(GameStartSpec.seat),
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: online ? 1 : .12),
              duration: MosiMotion.of(context, GameStartSpec.state),
              builder: (_, value, child) => CustomPaint(
                size: Size.square(px(GameStartSpec.seat)),
                painter: _RingPainter(value, px(GameStartSpec.seatRing)),
              ),
            ),
            AnimatedOpacity(
              opacity: online ? 1 : .6,
              duration: GameStartSpec.state,
              child: Container(
                width: px(GameStartSpec.seatFill),
                height: px(GameStartSpec.seatFill),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: GameStartSpec.text,
                ),
                child: OverflowBox(
                  maxWidth: px(GameStartSpec.seatCharacter),
                  maxHeight: px(GameStartSpec.seatCharacter),
                  child: CharacterMoodView(
                    characterId: seat.player.characterId,
                    size: px(GameStartSpec.seatCharacter * .82),
                  ),
                ),
              ),
            ),
            Positioned(
              top: px(GameStartSpec.seat / 2 - GameStartSpec.seatNameTop),
              child: Container(
                height: px(GameStartSpec.seatName),
                padding: EdgeInsets.symmetric(horizontal: px(14)),
                alignment: Alignment.center,
                decoration: ShapeDecoration(
                  color: GameStartSpec.text,
                  shape: const StadiumBorder(),
                ),
                child: MosiText(
                  seat.player.nickname,
                  maxLines: 1,
                  style: LobbyProtoStyle.text(px(18), weight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter(this.value, this.width);

  final double value;
  final double width;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(width / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round
      ..color = GameStartSpec.ring;
    canvas.drawOval(rect, paint);
    canvas.drawArc(
      rect,
      -math.pi / 2,
      math.pi * 2 * value,
      false,
      paint
        ..color = Color.lerp(
          GameStartSpec.text,
          GameStartSpec.readyRing,
          value,
        )!,
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.value != value || old.width != width;
}

class _Failed extends StatelessWidget {
  const _Failed({
    required this.m,
    required this.onRetry,
    required this.onLobby,
  });

  final LobbyMetrics m;
  final VoidCallback? onRetry;
  final VoidCallback? onLobby;

  @override
  Widget build(BuildContext context) => Container(
    width: m.px(500),
    padding: m.insets(left: 34, right: 34, top: 36, bottom: 30),
    decoration: BoxDecoration(
      color: LobbyProtoStyle.surface,
      borderRadius: BorderRadius.circular(m.px(32)),
      boxShadow: LobbyProtoStyle.modalShadow(m.scale),
    ),
    child: Semantics(
      liveRegion: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          MosiText(
            GameStartText.failedTitle,
            textAlign: TextAlign.center,
            style: LobbyProtoStyle.text(
              m.px(28),
              weight: FontWeight.w900,
              letterSpacing: -.6,
            ),
          ),
          SizedBox(height: m.px(10)),
          MosiText(
            GameStartText.failedBody,
            textAlign: TextAlign.center,
            style: LobbyProtoStyle.text(
              m.px(17),
              color: LobbyProtoStyle.textMuted,
              height: 1.6,
            ),
          ),
          SizedBox(height: m.px(26)),
          Row(
            children: [
              Expanded(
                flex: 10,
                child: LobbyGhostButton(
                  label: GameStartText.lobby,
                  height: 60,
                  radius: 18,
                  fontSize: 17,
                  expand: true,
                  onPressed: onLobby,
                ),
              ),
              SizedBox(width: m.px(10)),
              Expanded(
                flex: 16,
                child: LobbyPrimaryButton(
                  label: GameStartText.retry,
                  height: 60,
                  radius: 18,
                  fontSize: 17,
                  horizontalPadding: 12,
                  onPressed: onRetry,
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}
