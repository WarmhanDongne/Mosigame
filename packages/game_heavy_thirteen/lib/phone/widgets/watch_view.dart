import 'package:flutter/material.dart';
import 'package:game_heavy_thirteen/game_copy.dart';
import 'package:game_heavy_thirteen/game_theme.dart';
import 'package:game_heavy_thirteen/phone/providers/game_stage.dart';
import 'package:game_heavy_thirteen/shared/models/game_state.dart';
import 'package:game_heavy_thirteen/shared/widgets/piece_view.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:game_kit/mosi_ui/mosi_text.dart';
import 'package:game_kit/phone/widgets/show_header.dart';
import 'package:game_kit/phone/widgets/show_canvas.dart';

/// 기다리거나 태블릿을 보는 동안의 화면입니다. 얼굴 하나와 한두 줄만 보여 줍니다.
class HeavyWatchView extends StatelessWidget {
  const HeavyWatchView({
    super.key,
    required this.stage,
    required this.view,
    required this.uid,
    required this.mine,
  });

  final HeavyPhoneStage stage;
  final HeavyView view;
  final String uid;

  /// 내가 이번 라운드에 낸 돌과 칩입니다.
  final HeavyPick? mine;

  @override
  Widget build(BuildContext context) {
    final placement = view.lastPlacement;
    final alive = view.players.where((player) => player.alive).length;
    String name(String? uid) => view.player(uid)?.nickname ?? '';
    final (who, title, detail, pick, ring) = switch (stage) {
      HeavyPhoneStage.intro => (
        uid,
        HeavyCopy.iAm(name(uid)),
        HeavyCopy.sinksAt13,
        null,
        HeavyColors.cream,
      ),
      HeavyPhoneStage.picked => (
        uid,
        HeavyCopy.picked,
        HeavyCopy.waiting(view.pickedUids.length, alive),
        mine,
        HeavyColors.cream,
      ),
      HeavyPhoneStage.reveal => (
        uid,
        view.orderOf(uid) > 0
            ? HeavyCopy.myOrder(view.orderOf(uid))
            : HeavyCopy.allOpen,
        view.orderOf(uid) > 0 ? HeavyCopy.orderHint : HeavyCopy.watchTablet,
        view.picks[uid],
        HeavyColors.cream,
      ),
      HeavyPhoneStage.sunk => (
        placement!.uid,
        placement.uid == uid
            ? HeavyCopy.iSank
            : HeavyCopy.sankBy(name(placement.uid)),
        HeavyCopy.takes(placement.penalty),
        null,
        HeavyColors.hot,
      ),
      HeavyPhoneStage.placed => (
        placement!.uid,
        placement.uid == uid
            ? HeavyCopy.iPlaced
            : HeavyCopy.turnOf(name(placement.uid)),
        _status,
        null,
        HeavyColors.cream,
      ),
      HeavyPhoneStage.result => (
        _rank == 1 ? uid : view.ranking.firstOrNull ?? uid,
        view.winnerUid == null
            ? HeavyCopy.gameOver
            : _rank == 1
            ? HeavyCopy.iWon
            : _rank > 0
            ? HeavyCopy.rankOf(_rank)
            : HeavyCopy.gameOver,
        view.winnerUid == uid ? HeavyCopy.fewest : '',
        null,
        HeavyColors.gold,
      ),
      _ => (
        view.turnUid ?? uid,
        HeavyCopy.turnOf(name(view.turnUid)),
        _status,
        view.picks[view.turnUid],
        HeavyColors.cream,
      ),
    };
    final slams =
        stage == HeavyPhoneStage.sunk || stage == HeavyPhoneStage.result;
    return Column(
      children: [
        Spacer(flex: stage == HeavyPhoneStage.result ? 1 : 2),
        ShowPhoneAppear(
          slam: slams,
          child: SizedBox(
            width: 230,
            height: 176,
            child: Stack(
              alignment: Alignment.topCenter,
              clipBehavior: Clip.none,
              children: [
                ShowPhoneFace(
                  characterId: view.player(who)?.characterId,
                  size: 162,
                  ring: ring,
                ),
                if (pick != null)
                  Positioned(
                    right: 0,
                    bottom: -6,
                    child: HeavyChipView(
                      pick.chip,
                      size: 86,
                      rim: 5,
                      child: HeavyStoneView(pick.stone, size: 70),
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 22),
        MosiText(
          title,
          textAlign: TextAlign.center,
          style: MosiFonts.sans(
            size: 32,
            weight: FontWeight.w900,
            color: HeavyColors.cream,
            height: 1.25,
          ),
        ),
        if (detail.isNotEmpty) ...[
          const SizedBox(height: 8),
          MosiBalancedText(
            detail,
            textAlign: TextAlign.center,
            maxLines: 3,
            style: MosiFonts.sans(
              size: 17,
              weight: FontWeight.w500,
              color: HeavyColors.cream,
              height: 1.5,
            ),
          ),
        ],
        if (stage == HeavyPhoneStage.picked) ...[
          const SizedBox(height: 20),
          const ShowPhoneDots(color: HeavyColors.cream),
        ],
        if (stage == HeavyPhoneStage.result) ...[
          const SizedBox(height: 20),
          for (final (index, uid) in view.ranking.indexed)
            _RankRow(
              rank: index + 1,
              characterId: view.player(uid)?.characterId,
              name: name(uid),
              penalty: view.penaltyOf(uid),
              me: uid == this.uid,
            ),
        ],
        const Spacer(flex: 3),
      ],
    );
  }

  int get _rank => view.ranking.indexOf(uid) + 1;

  String get _status => view.placedUids.contains(uid)
      ? HeavyCopy.placedThisRound
      : view.passedUids.contains(uid)
      ? HeavyCopy.placeAtTheEnd
      : HeavyCopy.waitMyTurn;
}

class _RankRow extends StatelessWidget {
  const _RankRow({
    required this.rank,
    required this.characterId,
    required this.name,
    required this.penalty,
    required this.me,
  });

  final int rank;
  final String? characterId;
  final String name;
  final int penalty;
  final bool me;

  @override
  Widget build(BuildContext context) {
    TextStyle style(FontWeight weight) =>
        MosiFonts.sans(size: 16, weight: weight, color: HeavyColors.cream);
    return Container(
      height: 40,
      margin: const EdgeInsets.only(bottom: 5),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: me ? .2 : .07),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 24,
            child: MosiText('$rank', style: style(FontWeight.w900)),
          ),
          ClipOval(
            child: ColoredBox(
              color: ShowPhoneHeaderStyle.faceFill,
              child: MosiFace(characterId: characterId, size: 32),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: MosiText(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: style(FontWeight.w700),
            ),
          ),
          MosiText(HeavyCopy.penalty(penalty), style: style(FontWeight.w700)),
        ],
      ),
    );
  }
}
