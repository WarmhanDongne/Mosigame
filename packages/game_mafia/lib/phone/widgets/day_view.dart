// [day_view.dart] 는 낮의 휴대폰 화면을 모은 파일이다.
//
// - 아침([MafiaMorningView])과 신문([MafiaNewsView])
// - 회의 메모판([MafiaMeetView]) · 투표([MafiaVoteView]) · 개표([MafiaCountView])
// - 역할 공개([MafiaVerdictView])
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:game_kit/characters/character_mood.dart';
import 'package:game_kit/characters/character_mood_view.dart';
import 'package:game_kit/mosi_ui/mosi_pressable.dart';
import 'package:game_kit/mosi_ui/mosi_text.dart';
import 'package:game_kit/phone/widgets/show_canvas.dart';
import 'package:game_kit/session/game_play_values.dart';
import 'package:game_mafia/game_copy.dart';
import 'package:game_mafia/game_theme.dart';
import 'package:game_mafia/phone/widgets/night_props.dart';
import 'package:game_mafia/phone/widgets/board_parts.dart';
import 'package:game_mafia/shared/models/game_state.dart';
import 'package:game_mafia/shared/widgets/role_art.dart';

/// 벽에 압정으로 붙인 큰 사진입니다(304×388).
class _BigCard extends StatelessWidget {
  const _BigCard({required this.picture, required this.caption});
  final Widget picture;
  final String caption;

  static const size = Size(304, 388);

  @override
  Widget build(BuildContext context) => SizedBox.fromSize(
    size: size,
    child: Stack(
      clipBehavior: Clip.none,
      children: [
        const Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: MafiaColors.paper,
              boxShadow: [
                BoxShadow(
                  color: MafiaColors.paperShadowDeep,
                  offset: Offset(0, 18),
                  blurRadius: 34,
                ),
              ],
            ),
          ),
        ),
        Positioned(left: 0, right: 0, top: 0, height: 312, child: picture),
        Positioned(
          left: 14,
          right: 14,
          bottom: 12,
          height: 52,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: MosiText(
              caption,
              style: MafiaStyle.text(32, MafiaColors.ink, spacing: -.8),
            ),
          ),
        ),
        const Positioned(left: 139, top: -11, child: MafiaPin(size: 26)),
      ],
    ),
  );
}

/// 큰 사진과 그 아래 쪽지를 놓는 자리입니다.
class _CardAndNote extends StatelessWidget {
  const _CardAndNote({required this.card, required this.note});
  final Widget card;
  final Widget note;

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      Positioned(left: 43, top: 128, child: card),
      Positioned(left: 24, right: 24, top: 546, child: note),
    ],
  );
}

/// 날이 밝고 신문이 오기를 기다립니다.
class MafiaMorningView extends StatelessWidget {
  const MafiaMorningView({super.key});

  @override
  Widget build(BuildContext context) => _CardAndNote(
    card: ShowPhoneAppear(
      child: _BigCard(
        picture: Image.asset(
          MafiaImages.sunrise,
          fit: BoxFit.cover,
          excludeFromSemantics: true,
        ),
        caption: MafiaCopy.morningCard,
      ),
    ),
    note: MafiaNote(
      title: MafiaCopy.morning,
      body: MafiaCopy.paperComing,
      big: true,
    ),
  );
}

/// 밤사이 소식을 전하는 신문입니다.
class MafiaNewsView extends StatelessWidget {
  const MafiaNewsView({
    super.key,
    required this.view,
    required this.uid,
    required this.savedByMe,
  });

  final MafiaView view;
  final String uid;

  /// 살아 있는 의사인 내가 지킨 덕분인지입니다.
  final bool savedByMe;

  static const _ink = Color(0xFF1D1712);

  @override
  Widget build(BuildContext context) {
    final victim = view.player(view.dawnUid), dead = victim != null;
    final mine = dead && victim.uid == uid;
    final face = victim ?? view.player(uid);
    return Stack(
      children: [
        Positioned(
          left: 28,
          top: 165,
          width: 334,
          height: 452,
          child: _Dropped(
            child: Container(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 18),
              decoration: const BoxDecoration(
                color: MafiaColors.paper,
                boxShadow: [
                  BoxShadow(
                    color: MafiaColors.paperShadowDeep,
                    offset: Offset(0, 18),
                    blurRadius: 34,
                  ),
                ],
              ),
              child: Column(
                children: [
                  MosiText(
                    MafiaCopy.newspaper,
                    style: MafiaStyle.text(36, _ink, height: 1.25),
                  ),
                  const SizedBox(height: 4),
                  const _Rule(3),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        MosiText(
                          MafiaCopy.day(view.round),
                          style: MafiaStyle.text(14, _ink),
                        ),
                        const Spacer(),
                        MosiText(
                          MafiaCopy.extra,
                          style: MafiaStyle.text(14, _ink),
                        ),
                      ],
                    ),
                  ),
                  const _Rule(1),
                  const SizedBox(height: 12),
                  Expanded(
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        ColoredBox(
                          color: dead
                              ? const Color(0xFFCFC8BA)
                              : const Color(0xFFBFE3CC),
                        ),
                        Center(
                          child: Container(
                            width: 168,
                            height: 168,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: Color(0x8CFFFFFF),
                            ),
                          ),
                        ),
                        if (face != null)
                          Center(
                            child: CharacterMoodView(
                              characterId: face.characterId,
                              size: 158,
                              mood: dead
                                  ? CharacterMood.sad
                                  : CharacterMood.laugh,
                              filter: dead ? mafiaGray : null,
                            ),
                          ),
                        if (dead)
                          Positioned(
                            right: 12,
                            bottom: 14,
                            child: MafiaSlap(
                              delay: const Duration(milliseconds: 500),
                              child: MafiaStamp(
                                MafiaCopy.outStamp,
                                color: MafiaColors.stamp,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Semantics(
                    liveRegion: true,
                    child: Column(
                      children: [
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: MosiText(
                            mine
                                ? MafiaCopy.iDied
                                : dead
                                ? MafiaCopy.out(victim.nickname)
                                : MafiaCopy.allSafe,
                            style: MafiaStyle.text(30, _ink, spacing: -.8),
                          ),
                        ),
                        const SizedBox(height: 4),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: MosiText(
                            mine
                                ? MafiaCopy.secretForever
                                : dead
                                ? MafiaCopy.killedAtNight
                                : view.dawn == MafiaDawnKind.split
                                ? MafiaCopy.noAgreement
                                : savedByMe
                                ? MafiaCopy.iSaved
                                : MafiaCopy.doctorSaved,
                            style: MafiaStyle.text(
                              16,
                              _ink,
                              weight: FontWeight.w500,
                              height: 1.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Row(
                    children: [
                      Expanded(child: _Columns()),
                      SizedBox(width: 14),
                      Expanded(child: _Columns()),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Rule extends StatelessWidget {
  const _Rule(this.height);
  final double height;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    height: height,
    child: const ColoredBox(color: MafiaNewsView._ink),
  );
}

/// 신문 기사처럼 보이는 줄입니다.
class _Columns extends StatelessWidget {
  const _Columns();

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      for (final width in const [1.0, 1.0, .7])
        FractionallySizedBox(
          widthFactor: width,
          child: Container(
            height: 4,
            margin: const EdgeInsets.only(bottom: 6),
            color: const Color(0xFFD9D0BE),
          ),
        ),
    ],
  );
}

/// 빙글 돌며 날아와 놓입니다.
class _Dropped extends StatelessWidget {
  const _Dropped({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 620),
    curve: Curves.easeOutCubic,
    builder: (_, t, child) => Opacity(
      opacity: math.min(1, t * 2),
      child: Transform.rotate(
        angle: (1 - t) * -math.pi * 1.5,
        child: Transform.scale(scale: .2 + .8 * t, child: child),
      ),
    ),
    child: child,
  );
}

/// 회의하는 동안 의심과 믿음을 적어 두는 메모판입니다. 메모는 내 휴대폰에만 남습니다.
class MafiaMeetView extends StatelessWidget {
  const MafiaMeetView({
    super.key,
    required this.view,
    required this.uid,
    required this.memo,
    required this.busy,
    required this.height,
    required this.onMemo,
    required this.onVoteNow,
  });

  final MafiaView view;
  final String uid;
  final Map<String, MafiaMark> memo;
  final bool busy;
  final double height;
  final void Function(String uid, MafiaMark? mark) onMemo;
  final VoidCallback onVoteNow;

  static MafiaMark? _next(MafiaMark? mark) => switch (mark) {
    null => MafiaMark.doubt,
    MafiaMark.doubt => MafiaMark.trust,
    _ => null,
  };

  @override
  Widget build(BuildContext context) {
    final alive = view.player(uid)?.alive ?? false;
    final others = [
      for (final player in view.players)
        if (player.uid != uid) player,
    ];
    final asked = view.readyUids.contains(uid);
    return _Board(
      title: MafiaCopy.whoIsIt,
      body: alive ? MafiaCopy.memoHint : MafiaCopy.deadHint,
      people: others,
      players: view.players,
      room: height - 284,
      markOf: (player) => player.alive ? memo[player.uid] : MafiaMark.out,
      onTap: (player) => player.alive
          ? () => onMemo(player.uid, _next(memo[player.uid]))
          : null,
      footer: alive
          ? MafiaButton(
              label: asked
                  ? MafiaCopy.voteAsked
                  : MafiaCopy.voteNow(
                      view.readyUids.length,
                      view.alive.length ~/ 2 + 1,
                    ),
              onPressed: asked || busy ? null : onVoteNow,
            )
          : const SizedBox.shrink(),
    );
  }
}

/// 한 사람에게 투표합니다.
class MafiaVoteView extends StatelessWidget {
  const MafiaVoteView({
    super.key,
    required this.view,
    required this.uid,
    required this.target,
    required this.busy,
    required this.height,
    required this.onTarget,
    required this.onVote,
  });

  final MafiaView view;
  final String uid;
  final String? target;
  final bool busy;
  final double height;
  final ValueChanged<String> onTarget;

  /// null이면 기권입니다.
  final ValueChanged<String?> onVote;

  @override
  Widget build(BuildContext context) {
    final target = this.target;
    return _Board(
      title: MafiaCopy.whoLooksMafia,
      body: MafiaCopy.mostVotesLeave,
      people: [
        for (final player in view.alive)
          if (player.uid != uid) player,
      ],
      players: view.players,
      room: height - 324,
      markOf: (player) => player.uid == target ? MafiaMark.chosen : null,
      onTap: (player) =>
          () => onTarget(player.uid),
      footer: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          MafiaButton(
            label: target == null
                ? MafiaCopy.chooseOne
                : MafiaCopy.voteFor(view.player(target)?.nickname ?? ''),
            onPressed: target == null || busy ? null : () => onVote(target),
          ),
          MosiPressable(
            onPressed: busy ? null : () => onVote(null),
            semanticLabel: MafiaCopy.abstain,
            builder: (_, _) => SizedBox(
              height: 48,
              child: Center(
                child: MosiText(
                  MafiaCopy.abstain,
                  style:
                      MafiaStyle.text(
                        17,
                        Colors.white,
                        weight: FontWeight.w700,
                      ).copyWith(
                        decoration: TextDecoration.underline,
                        decorationColor: Colors.white,
                      ),
                ),
              ),
            ),
          ),
        ],
      ),
      footerBottom: 6,
    );
  }
}

class _Board extends StatelessWidget {
  const _Board({
    required this.title,
    required this.body,
    required this.people,
    required this.players,
    required this.room,
    required this.markOf,
    required this.onTap,
    required this.footer,
    this.footerBottom = 26,
  });

  final String title;
  final String body;
  final List<GamePlayPlayer> people;
  final List<GamePlayPlayer> players;
  final double room;
  final MafiaMark? Function(GamePlayPlayer player) markOf;
  final VoidCallback? Function(GamePlayPlayer player) onTap;
  final Widget footer;
  final double footerBottom;

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      Positioned(
        left: 24,
        right: 24,
        top: 89,
        child: MafiaNote(title: title, body: body),
      ),
      Positioned(
        left: 18,
        top: 168,
        child: MafiaPhotoGrid(
          count: people.length,
          room: room,
          builder: (_, index) {
            final player = people[index];
            return MosiPressable(
              onPressed: onTap(player),
              semanticLabel: player.nickname,
              builder: (_, pressed) => Transform.scale(
                scale: pressed ? .97 : 1,
                child: MafiaPhoto(
                  characterId: player.characterId,
                  name: player.nickname,
                  index: players.indexOf(player),
                  gray: !player.alive,
                  mark: markOf(player),
                ),
              ),
            );
          },
        ),
      ),
      Positioned(left: 20, right: 20, bottom: footerBottom, child: footer),
    ],
  );
}

/// 투표를 기다리거나 표를 하나씩 공개하는 명단입니다.
class MafiaCountView extends StatelessWidget {
  const MafiaCountView({
    super.key,
    required this.view,
    required this.uid,
    required this.votes,
    required this.voted,
    required this.height,
  });

  final MafiaView view;
  final String uid;

  /// 지금까지 공개된 표입니다. 아직 투표 중이면 null입니다.
  final Map<String, int>? votes;

  /// 투표를 마친 사람입니다. 내가 방금 보낸 표도 들어 있습니다.
  final Set<String> voted;
  final double height;

  @override
  Widget build(BuildContext context) {
    final votes = this.votes, opening = votes != null;
    final people = [
      for (final player in view.players)
        if (player.alive || player.uid == view.verdict?.uid) player,
    ];
    final most = votes?.values.fold(0, math.max) ?? 0;
    final row = math.min(66.0, (height - 270) / people.length);
    return Stack(
      children: [
        Positioned(
          left: 24,
          right: 24,
          top: 89,
          child: MafiaNote(
            title: opening
                ? MafiaCopy.openVotes
                : voted.contains(uid)
                ? MafiaCopy.voted
                : MafiaCopy.votingNow,
            body: opening
                ? MafiaCopy.watchTablet
                : MafiaCopy.waitingFor(voted.length, view.alive.length),
          ),
        ),
        Positioned(
          left: 20,
          right: 20,
          top: 172,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: const BoxDecoration(
              color: MafiaColors.paper,
              boxShadow: [
                BoxShadow(
                  color: MafiaColors.paperShadow,
                  offset: Offset(0, 14),
                  blurRadius: 26,
                ),
              ],
            ),
            child: Column(
              children: [
                for (final (i, player) in people.indexed)
                  Container(
                    height: row,
                    decoration: BoxDecoration(
                      border: i == 0
                          ? null
                          : Border(
                              top: BorderSide(
                                color: MafiaColors.ink.withValues(alpha: .2),
                              ),
                            ),
                    ),
                    child: _row(player, votes?[player.uid] ?? 0, most),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _row(GamePlayPlayer player, int count, int most) {
    final top = count > 0 && count == most;
    final color = top ? MafiaColors.mafiaWin : MafiaColors.ink;
    return Row(
      children: [
        Container(
          width: 44,
          height: 44,
          color: MafiaColors
              .tints[view.players.indexOf(player) % MafiaColors.tints.length],
          child: CharacterMoodView(characterId: player.characterId, size: 44),
        ),
        const SizedBox(width: 12),
        SizedBox(
          width: 126,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: MosiText(
              player.nickname,
              maxLines: 1,
              style: MafiaStyle.text(19, color),
            ),
          ),
        ),
        Expanded(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Row(
              children: [
                for (var i = 0; i < count; i++)
                  Padding(
                    padding: const EdgeInsets.only(right: 4),
                    child: MafiaSlap(
                      key: ValueKey(i),
                      child: const MafiaPin(size: 21),
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),
        MosiText(
          votes != null
              ? '$count'
              : voted.contains(player.uid)
              ? MafiaCopy.done
              : '',
          style: MafiaStyle.text(
            votes != null ? 22 : 17,
            votes != null ? color : MafiaColors.green,
          ),
        ),
      ],
    );
  }
}

/// 최다 득표자의 사진이 뒤집히며 역할을 밝힙니다.
class MafiaVerdictView extends StatelessWidget {
  const MafiaVerdictView({
    super.key,
    required this.view,
    required this.uid,
    required this.opened,
  });

  final MafiaView view;
  final String uid;

  /// 역할을 밝혔는지입니다. 아니면 뒤집기 전 사진입니다.
  final bool opened;

  @override
  Widget build(BuildContext context) {
    final verdict = view.verdict, player = view.player(verdict?.uid);
    final role = verdict?.role;
    if (player == null || role == null) return const MafiaNobodyView();
    final front = _BigCard(
      caption: player.nickname,
      picture: ColoredBox(
        color: MafiaColors
            .tints[view.players.indexOf(player) % MafiaColors.tints.length],
        child: Center(
          child: CharacterMoodView(
            characterId: player.characterId,
            size: 280,
            mood: CharacterMood.cry,
          ),
        ),
      ),
    );
    final back = _BigCard(
      caption: player.nickname,
      picture: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: MafiaColors.card(role),
          ),
        ),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              left: 32,
              top: 62,
              child: MafiaRoleFace(
                characterId: player.characterId,
                role: role,
                size: 240,
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 6,
              child: Center(
                child: MafiaSlap(
                  delay: const Duration(milliseconds: 620),
                  child: MafiaStamp(
                    MafiaCopy.role(role),
                    size: 44,
                    color: role.isMafia ? MafiaColors.stamp : MafiaColors.blue,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
    return Stack(
      children: [
        if (opened)
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0, -.24),
                  radius: .9,
                  colors: role.isMafia
                      ? const [Color(0x9EC4161F), Color(0x00C4161F)]
                      : const [Color(0x80FFF6D8), Color(0x00FFF6D8)],
                ),
              ),
            ),
          ),
        Positioned.fill(
          child: _CardAndNote(
            card: _Flip(opened: opened, front: front, back: back),
            note: MafiaNote(
              big: true,
              title: !opened
                  ? MafiaCopy.mostVotes(player.nickname)
                  : player.uid == uid
                  ? MafiaCopy.iLeave
                  : MafiaCopy.isRole(player.nickname, role),
              body: !opened
                  ? MafiaCopy.openRole
                  : role.isMafia
                  ? MafiaCopy.caught
                  : MafiaCopy.notMafia,
            ),
          ),
        ),
      ],
    );
  }
}

class _Flip extends StatelessWidget {
  const _Flip({required this.opened, required this.front, required this.back});
  final bool opened;
  final Widget front;
  final Widget back;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(end: opened ? 1 : 0),
    duration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 560),
    curve: Curves.easeInOut,
    builder: (_, t, _) {
      final turned = t > .5;
      return Transform(
        alignment: Alignment.center,
        transform: Matrix4.identity()
          ..setEntry(3, 2, .0012)
          ..rotateY((turned ? t - 1 : t) * math.pi),
        child: turned ? back : front,
      );
    },
  );
}

/// 아무도 나가지 않습니다.
class MafiaNobodyView extends StatelessWidget {
  const MafiaNobodyView({super.key, this.noVotes = false});
  final bool noVotes;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: ShowPhoneAppear(
        child: MafiaNote(
          title: MafiaCopy.nobodyLeaves,
          body: noVotes ? MafiaCopy.noVotesShort : MafiaCopy.sameVotes,
          big: true,
        ),
      ),
    ),
  );
}
