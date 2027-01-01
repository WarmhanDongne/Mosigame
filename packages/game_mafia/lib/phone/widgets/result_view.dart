import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:game_kit/characters/character_mood_view.dart';
import 'package:game_kit/game_flow/game_flow_copy.dart';
import 'package:game_kit/mosi_ui/mosi_text.dart';
import 'package:game_kit/phone/widgets/show_canvas.dart';
import 'package:game_kit/session/game_play_values.dart';
import 'package:game_mafia/game_copy.dart';
import 'package:game_mafia/game_theme.dart';
import 'package:game_mafia/phone/widgets/night_props.dart';
import 'package:game_mafia/shared/models/game_state.dart';
import 'package:game_mafia/shared/widgets/role_art.dart';

/// 끝난 뒤 두 편의 신분을 한 사람씩 밝힙니다. 태블릿과 같은 때에 바뀝니다.
class MafiaResultView extends StatelessWidget {
  const MafiaResultView({
    super.key,
    required this.view,
    required this.uid,
    required this.opened,
    required this.height,
  });

  final MafiaView view;
  final String uid;

  /// 지금까지 공개한 사람 수입니다. 모두 공개한 뒤에는 사람 수보다 큽니다.
  final int opened;
  final double height;

  @override
  Widget build(BuildContext context) {
    final mafiaWon = view.mafiaWon, order = view.revealOrder;
    final waiting = MosiText(
      GameFlowCopy.resultButtonsOnTablet,
      textAlign: TextAlign.center,
      style: MafiaStyle.text(
        17,
        MafiaColors.cream,
        weight: FontWeight.w700,
        height: 1.42,
      ),
    );
    if (mafiaWon == null) {
      return Stack(
        children: [
          Center(
            child: MosiText(
              MafiaCopy.gameOver,
              style: MafiaStyle.brush(64, Colors.white),
            ),
          ),
          Positioned(left: 20, right: 20, bottom: 30, child: waiting),
        ],
      );
    }
    final over = opened > order.length;
    final shown = order.take(opened).toSet();
    final winners = _side(mafia: mafiaWon), losers = _side(mafia: !mafiaWon);
    // 넓은 편은 두 줄로 놓습니다. 작은 화면에서는 두 장을 함께 줄입니다.
    double tall(List<GamePlayPlayer> side) => side.length > 4 ? 352 : 220;
    final need = tall(winners) + tall(losers) - 4;
    final scale = math.min(1.0, (height - 174 - 90) / need);
    return Stack(
      children: [
        Positioned(
          left: 0,
          right: 0,
          top: 92,
          height: 74,
          child: Center(
            child: Semantics(
              liveRegion: true,
              child: over
                  ? MafiaSlap(
                      child: MosiText(
                        view.winnerUids.contains(uid)
                            ? MafiaCopy.iWon
                            : MafiaCopy.iLost,
                        style: MafiaStyle.brush(64, Colors.white),
                      ),
                    )
                  : MosiText(
                      MafiaCopy.opening,
                      style: MafiaStyle.brush(58, Colors.white),
                    ),
            ),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          top: 174,
          height: need * scale,
          child: FittedBox(
            child: SizedBox(
              width: 390,
              height: need,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  _team(
                    winners,
                    mafia: mafiaWon,
                    top: 0,
                    over: over,
                    shown: shown,
                  ),
                  _team(
                    losers,
                    mafia: !mafiaWon,
                    top: tall(winners) - 4,
                    over: over,
                    shown: shown,
                  ),
                ],
              ),
            ),
          ),
        ),
        if (over)
          Positioned(
            left: 20,
            right: 20,
            bottom: 26,
            child: ShowPhoneAppear(child: waiting),
          ),
      ],
    );
  }

  List<GamePlayPlayer> _side({required bool mafia}) => [
    for (final player in view.players)
      if ((view.revealed[player.uid]?.isMafia ?? false) == mafia) player,
  ];

  Widget _team(
    List<GamePlayPlayer> people, {
    required bool mafia,
    required double top,
    required bool over,
    required Set<String> shown,
  }) {
    final won = view.mafiaWon == mafia;
    // 결과가 나오기 전에는 두 장이 같은 종이입니다.
    final bright = !over || won;
    final ink = bright ? MafiaColors.ink : const Color(0xFFF7E4DC);
    final small = people.length == 4;
    return Positioned(
      left: 20,
      right: 20,
      top: top,
      height: people.length > 4 ? 352 : 220,
      child: Transform.rotate(
        angle: top == 0 ? -.0175 : .021,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 400),
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
          decoration: BoxDecoration(
            color: bright ? MafiaColors.paper : const Color(0xFF2A1216),
            boxShadow: const [
              BoxShadow(
                color: MafiaColors.paperShadow,
                offset: Offset(0, 12),
                blurRadius: 24,
              ),
            ],
          ),
          child: Column(
            children: [
              SizedBox(
                height: 38,
                child: Row(
                  children: [
                    MosiText(
                      MafiaCopy.side(mafia: mafia),
                      style: MafiaStyle.text(20, ink),
                    ),
                    const Spacer(),
                    if (over)
                      MafiaSlap(
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              width: 3,
                              color: won
                                  ? MafiaColors.stamp
                                  : MafiaColors.faded,
                            ),
                          ),
                          child: MosiText(
                            MafiaCopy.result(won: won),
                            style: MafiaStyle.text(
                              18,
                              won ? MafiaColors.stamp : MafiaColors.faded,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 4),
              Expanded(
                child: Container(
                  width: double.infinity,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    gradient: mafia
                        ? const RadialGradient(
                            center: Alignment(0, -.2),
                            radius: 1,
                            colors: [Color(0xFFA3131C), Color(0xFF3A0508)],
                          )
                        : const LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Color(0xFFBFE0F5), Color(0xFFF4E3B8)],
                          ),
                  ),
                  child: Wrap(
                    alignment: WrapAlignment.center,
                    children: [
                      for (final player in people)
                        SizedBox(
                          width: small ? 76 : 98,
                          child: _Person(
                            player: player,
                            role: view.revealed[player.uid]!,
                            size: small ? 70 : 82,
                            shown: shown.contains(player.uid),
                            gray: !bright,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 신분이 밝혀지기 전에는 뒤집힌 카드, 밝혀지면 모자를 쓴 캐릭터입니다.
class _Person extends StatelessWidget {
  const _Person({
    required this.player,
    required this.role,
    required this.size,
    required this.shown,
    required this.gray,
  });

  final GamePlayPlayer player;
  final MafiaRole role;
  final double size;
  final bool shown;
  final bool gray;

  @override
  Widget build(BuildContext context) {
    final color = role.isMafia ? Colors.white : MafiaColors.ink;
    return SizedBox(
      height: 132,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          SizedBox(
            height: 88,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 260),
              transitionBuilder: (child, value) => ScaleTransition(
                scale: CurvedAnimation(
                  parent: value,
                  curve: Curves.easeOutBack,
                ),
                child: child,
              ),
              child: shown
                  ? Align(
                      key: const ValueKey(true),
                      alignment: Alignment.bottomCenter,
                      child: MafiaRoleFace(
                        characterId: player.characterId,
                        role: role,
                        size: size,
                        gray: gray,
                      ),
                    )
                  : Stack(
                      key: const ValueKey(false),
                      alignment: Alignment.center,
                      children: [
                        Image.asset(MafiaImages.cardBack, height: 84),
                        CharacterMoodView(
                          characterId: player.characterId,
                          size: 40,
                        ),
                      ],
                    ),
            ),
          ),
          SizedBox(
            height: 21,
            // 긴 닉네임이 옆 사람과 붙지 않게 양옆을 비웁니다.
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 5),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: MosiText(
                  player.nickname,
                  style: MafiaStyle.text(16, color, height: 1.25),
                ),
              ),
            ),
          ),
          SizedBox(
            height: 19,
            child: shown
                ? MosiText(
                    MafiaCopy.role(role),
                    style: MafiaStyle.text(
                      14,
                      color,
                      weight: FontWeight.w500,
                      height: 1.25,
                    ),
                  )
                : null,
          ),
        ],
      ),
    );
  }
}
