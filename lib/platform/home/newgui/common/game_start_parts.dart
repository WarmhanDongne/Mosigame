import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:game_kit/mosi_ui/mosi_motion.dart';
import 'package:game_kit/mosi_ui/mosi_text.dart';
import 'package:project00/platform/home/newgui/common/game_start_gate.dart';
import 'package:project00/platform/home/newgui/common/lobby_cover_art.dart';
import 'package:project00/platform/home/newgui/common/lobby_game_cover.dart';
import 'package:project00/platform/home/newgui/common/lobby_models.dart';
import 'package:project00/platform/theme/game_start_tokens.dart';
import 'package:project00/platform/theme/lobby_prototype_style.dart';

/// 화면을 가득 채우는 게임 그림과, 글자가 읽히게 하는 어둠입니다.
class GameStartBackdrop extends StatelessWidget {
  const GameStartBackdrop({super.key, required this.game, required this.shade});

  final LobbyGameView game;
  final Gradient shade;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      LobbyCoverArt.startOf(
            game.id,
          )?.image(fit: BoxFit.cover, gaplessPlayback: true) ??
          LobbyCoverArtwork(game: game),
      DecoratedBox(decoration: BoxDecoration(gradient: shade)),
    ],
  );
}

/// 게임 이름입니다.
class GameStartTitle extends StatelessWidget {
  const GameStartTitle(this.name, {super.key, required this.size});

  final String name;
  final double size;

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    child: MosiText(
      name,
      maxLines: 1,
      style: LobbyProtoStyle.title(
        size,
        color: GameStartSpec.text,
        locale: Localizations.maybeLocaleOf(context),
      ).copyWith(shadows: gameStartTextShadow(size / 56)),
    ),
  );
}

List<Shadow> gameStartTextShadow(double scale) => [
  Shadow(
    color: LobbyProtoStyle.inkA(.5),
    blurRadius: 14 * scale,
    offset: Offset(0, 3 * scale),
  ),
];

/// 단계가 바뀔 때마다 그 단계의 끝까지 천천히 차는 막대입니다.
class GameStartBar extends StatelessWidget {
  const GameStartBar({super.key, required this.stage, required this.scale});

  final GameStartStage stage;
  final double scale;

  @override
  Widget build(BuildContext context) {
    final done = stage == GameStartStage.ready;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: .06, end: stage.target),
      duration: MosiMotion.of(
        context,
        done ? GameStartSpec.ready : GameStartSpec.creep,
      ),
      curve: Curves.easeOutCubic,
      builder: (_, value, _) => Semantics(
        value: '${(value * 100).round()}%',
        child: ClipRRect(
          borderRadius: BorderRadius.circular(GameStartSpec.barHeight * scale),
          child: ColoredBox(
            color: GameStartSpec.track,
            child: SizedBox(
              width: double.infinity,
              height: GameStartSpec.barHeight * scale,
              child: FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: value,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: GameStartSpec.text,
                    borderRadius: BorderRadius.circular(
                      GameStartSpec.barHeight * scale,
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
}

/// 캐릭터를 위아래로 살짝 움직입니다.
class GameStartBob extends StatefulWidget {
  const GameStartBob({super.key, required this.height, required this.child});

  final double height;
  final Widget child;

  @override
  State<GameStartBob> createState() => _GameStartBobState();
}

class _GameStartBobState extends State<GameStartBob>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: GameStartSpec.bob,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    child: widget.child,
    builder: (_, child) => Transform.translate(
      offset: Offset(
        0,
        -widget.height * (1 - math.cos(_controller.value * math.pi * 2)) / 2,
      ),
      child: child,
    ),
  );
}
