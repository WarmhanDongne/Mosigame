import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_eleven/phone/noir_view.dart';
import 'package:game_eleven/shared/models/game_state.dart';
import 'package:game_eleven/shared/noir/noir_tokens.dart';
import 'package:game_eleven/shared/services/public_state_mapper.dart';
import 'package:game_eleven/tablet/providers/game_stage.dart';
import 'package:game_eleven/tablet/widgets/noir_board.dart';

import '../../packages/game_eleven/test/phone/screen_fixtures.dart';
import '../../packages/game_eleven/test/tablet/screen_fixtures.dart';
import 'eleven_fonts.dart';
import 'layout_sweep.dart';

/// 두 사람의 이름을 가장 긴 닉네임으로 바꿉니다.
ElevenGameState _longNames(ElevenGameState game) {
  final p = game.public;
  return game.copyWith(
    public: ElevenPublicSnapshot(
      status: p.status,
      phase: p.phase,
      round: p.round,
      revision: p.revision,
      players: {
        for (final (i, player) in p.players.values.indexed)
          player.uid: ElevenPlayerView(
            uid: player.uid,
            nickname: sweepNames[i],
            characterId: player.characterId,
            seatIndex: player.seatIndex,
            eliminated: player.eliminated,
          ),
      },
      scores: p.scores,
      firstUid: p.firstUid,
      secondUid: p.secondUid,
      turnUid: p.turnUid,
      turnDeadlineAt: p.turnDeadlineAt,
      currentRound: p.currentRound,
      draw: p.draw,
      winnerUid: p.winnerUid,
      finishReason: p.finishReason,
      finishDetail: p.finishDetail,
      earlyEnd: p.earlyEnd,
      lastRoundResult: p.lastRoundResult,
      startedAt: p.startedAt,
      interruption: p.interruption,
    ),
  );
}

void main() {
  setUpLayoutSweep();
  setUpAll(loadElevenFonts);
  sweepLayouts(
    '일레븐 휴대폰',
    devices: sweepPhonesLandscape,
    scenes: () => {
      for (final item in phoneCases)
        item.id: LayoutScene(
          () => ColoredBox(
            color: ElevenNoirColors.table,
            child: ElevenPhoneNoirView(
              game: _longNames(item.game),
              uid: item.uid,
              screen: item.screen,
              stage: item.stage,
              selected: item.selected,
              submitting: false,
              onSelect: (_) {},
              onSubmit: () {},
              onExit: () {},
              rules: (_) => const SizedBox(),
            ),
          ),
        ),
    },
  );
  sweepLayouts(
    '일레븐 태블릿',
    devices: sweepTablets,
    scenes: () => {
      for (final screen in ElevenTabletScreen.values)
        if (screen.id != null)
          screen.name: LayoutScene(
            () => ElevenTabletBoardView(
              game: _longNames(tabletFixture(screen)),
              screen: screen,
              animate: false,
              onPick: (_) {},
              rules: (_) => const SizedBox(),
              settings: (_) => const SizedBox(),
              onRestart: () {},
              onHome: () {},
            ),
          ),
    },
  );
}
