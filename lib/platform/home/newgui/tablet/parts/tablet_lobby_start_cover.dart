import 'package:flutter/material.dart';
import 'package:project00/platform/home/newgui/common/lobby_canvas.dart';
import 'package:project00/platform/home/newgui/common/lobby_game_cover.dart';
import 'package:project00/platform/home/newgui/common/lobby_models.dart';
import 'package:project00/platform/home/newgui/common/lobby_sphere.dart';
import 'package:project00/platform/theme/lobby_cover_tokens.dart';
import 'package:project00/platform/theme/lobby_prototype_style.dart';

/// 자리 설정을 마치면 가운데 표지가 그 자리에서 커져 화면을 다 덮습니다.
///
/// 게임이 시작되면 같은 그림([LobbyCoverArtwork])이 걷히며 게임이 드러납니다.
class LobbyStartCover extends StatelessWidget {
  const LobbyStartCover({
    super.key,
    required this.game,
    required this.progress,
    this.waiting,
  });

  final LobbyGameView game;

  /// 0이면 가운데 표지, 1이면 전체 화면입니다.
  final Animation<double> progress;

  /// 다 커진 뒤 게임이 열릴 때까지 위에 얹는 기다리는 모습입니다.
  final Widget? waiting;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    final top = MediaQuery.paddingOf(context).top;
    return AbsorbPointer(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final full = Offset.zero & constraints.biggest;
          final tile = Rect.fromCenter(
            center: Offset(full.width / 2, top + (full.height - top) / 2),
            width: m.px(LobbySphereGeometry.tile),
            height: m.px(LobbySphereGeometry.tile),
          );
          return AnimatedBuilder(
            animation: progress,
            child: LobbyCoverArtwork(game: game),
            builder: (context, artwork) {
              final t = LobbyCoverSpec.growCurve.transform(progress.value);
              final heading =
                  1 - LobbyCoverSpec.headingOut.transform(progress.value);
              final corner = BorderRadius.circular(
                m.px(LobbyCoverSpec.radius) * (1 - t),
              );
              return Stack(
                children: <Widget>[
                  Positioned.fromRect(
                    rect: Rect.lerp(tile, full, t)!,
                    child: ClipRRect(
                      borderRadius: corner,
                      child: Stack(
                        fit: StackFit.expand,
                        children: <Widget>[
                          artwork!,
                          Opacity(
                            opacity: heading,
                            child: LobbyCoverHeading(title: game.title),
                          ),
                          if (t < 1)
                            DecoratedBox(
                              decoration: BoxDecoration(
                                borderRadius: corner,
                                border: Border.all(
                                  color: LobbyProtoStyle.surface,
                                  width: m.px(LobbyCoverSpec.ring) * (1 - t),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  if (waiting case final waiting?)
                    Positioned.fill(
                      child: Opacity(
                        opacity: LobbyCoverSpec.waitingIn.transform(
                          progress.value,
                        ),
                        child: waiting,
                      ),
                    ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}
