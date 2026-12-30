/// 마피아 휴대폰 조율판.
///
/// 서버 상태와 지금 시각으로 보여 줄 장면([MafiaPhoneStage])을 고르고 화면을 연결합니다.
/// 역할·밤·낮·끝 화면은 `widgets/`에 있습니다.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:game_kit/core/time/server_clock.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:game_kit/mosi_ui/mosi_text.dart';
import 'package:game_kit/phone/widgets/show_canvas.dart';
import 'package:game_kit/phone/widgets/show_frame.dart';
import 'package:game_kit/session/server_moment_builder.dart';
import 'package:game_kit/sound/sound_effects.dart';
import 'package:game_mafia/game_copy.dart';
import 'package:game_mafia/game_sounds.dart';
import 'package:game_mafia/game_theme.dart';
import 'package:game_mafia/phone/providers/game_stage.dart';
import 'package:game_mafia/phone/widgets/day_view.dart';
import 'package:game_mafia/phone/widgets/night_view.dart';
import 'package:game_mafia/phone/widgets/board_parts.dart';
import 'package:game_mafia/phone/widgets/quiz_view.dart';
import 'package:game_mafia/phone/widgets/result_view.dart';
import 'package:game_mafia/phone/widgets/role_scene.dart';
import 'package:game_mafia/shared/models/game_state.dart';
import 'package:game_mafia/shared/services/commands.dart';

class MafiaPhoneGame extends StatelessWidget {
  const MafiaPhoneGame({
    super.key,
    required this.commands,
    required this.roomCode,
    required this.onExitRoom,
  });

  final MafiaCommands commands;
  final String roomCode;
  final Future<bool> Function() onExitRoom;

  @override
  Widget build(BuildContext context) => ShowPhoneFrame(
    commands: commands,
    roomCode: roomCode,
    onExitRoom: onExitRoom,
    background: MafiaColors.night,
    indicator: MafiaColors.gold,
    builder: (_, scope) => MafiaPhoneBoard(
      view: MafiaView.fromPublic(scope.session.publicState),
      secret: MafiaSecret.fromPrivate(scope.session.privateState),
      uid: scope.uid,
      busy: scope.busy,
      onConfirmRole: () => scope.send(MafiaCommands.confirmRole),
      onTarget: (target, {required confirm}) => scope.send(
        MafiaCommands.chooseTarget,
        {'target': target, 'confirm': confirm},
      ),
      onVoteNow: () => scope.send(MafiaCommands.requestVote),
      onVote: (target) =>
          scope.send(MafiaCommands.castVote, {'target': ?target}),
      onExit: scope.exit,
    ),
  );
}

/// 서버와 상관없이 값만으로 그리는 휴대폰 화면입니다. 미리보기와 테스트도 이것을 씁니다.
class MafiaPhoneBoard extends StatefulWidget {
  const MafiaPhoneBoard({
    super.key,
    required this.view,
    required this.secret,
    required this.uid,
    required this.busy,
    required this.onConfirmRole,
    required this.onTarget,
    required this.onVoteNow,
    required this.onVote,
    required this.onExit,
  });

  final MafiaView view;
  final MafiaSecret secret;
  final String uid;
  final bool busy;
  final Future<bool> Function() onConfirmRole;
  final Future<bool> Function(String target, {required bool confirm}) onTarget;
  final Future<bool> Function() onVoteNow;

  /// null이면 기권입니다.
  final Future<bool> Function(String? target) onVote;
  final void Function(Offset origin, String? characterId) onExit;

  @override
  State<MafiaPhoneBoard> createState() => _MafiaPhoneBoardState();
}

class _MafiaPhoneBoardState extends State<MafiaPhoneBoard> {
  /// 확정한 뒤 결과를 보여 주는 시간입니다. 조사한 사람은 답을 읽을 수 있게 조금 더 깁니다.
  static const _afterCheck = Duration(milliseconds: 3000);
  static const _afterLock = Duration(milliseconds: 1500);
  static const _peek = Duration(seconds: 4);

  /// 마감 직전에 고른 사람에게 자동으로 투표하는 여유입니다.
  static const _lastCall = Duration(milliseconds: 1000);

  final _quiz = MafiaQuizBag();
  final _memo = <String, MafiaMark>{};

  /// 서버 확인 전에 먼저 보여 주는 내 선택입니다. 밤에도 투표에도 씁니다.
  String? _target;

  /// 보내는 중에 고른 사람이 바뀌면 마지막 것만 한 번 더 보냅니다.
  bool _sending = false;
  bool _again = false;

  /// 투표를 보냈습니다. 실패하면 되돌립니다.
  bool _voted = false;
  int? _lockedUntil;
  Timer? _lateVote, _closePeek;
  bool _peeking = false;
  late int _key = _stageKey;

  int get _stageKey =>
      Object.hash(widget.view.startedAt, widget.view.phase, widget.view.round);

  @override
  void initState() {
    super.initState();
    if (widget.secret.locked) _lockedUntil = ServerClock.nowMillis();
    _armLateVote();
  }

  @override
  void didUpdateWidget(MafiaPhoneBoard old) {
    super.didUpdateWidget(old);
    if (old.view.startedAt != widget.view.startedAt) _memo.clear();
    if (_key != _stageKey) {
      _key = _stageKey;
      _target = _lockedUntil = null;
      _voted = false;
      if (widget.view.phase == MafiaPhase.role ||
          widget.view.phase == MafiaPhase.finished) {
        _hide();
      }
    }
    if (widget.secret.locked && widget.view.phase == MafiaPhase.night) {
      _lockedUntil ??=
          ServerClock.nowMillis() +
          (widget.secret.role == MafiaRole.police ? _afterCheck : _afterLock)
              .inMilliseconds;
    }
    if (old.view.deadlineAt != widget.view.deadlineAt) _armLateVote();
  }

  @override
  void dispose() {
    _lateVote?.cancel();
    _closePeek?.cancel();
    super.dispose();
  }

  /// 고르기만 하고 투표를 누르지 않은 사람도 마감 직전에 그 사람에게 투표합니다.
  void _armLateVote() {
    _lateVote?.cancel();
    if (widget.view.phase != MafiaPhase.vote) return;
    final left = ServerClock.remainingUntil(widget.view.deadlineAt) - _lastCall;
    _lateVote = Timer(left.isNegative ? Duration.zero : left, () {
      final target = _target;
      if (mounted && target != null && !_voted) unawaited(_vote(target));
    });
  }

  /// 밤에는 누를 때마다 서버에 알려, 확정하지 못해도 고른 사람이 남게 합니다.
  Future<void> _choose(String target) async {
    setState(() => _target = target);
    if (_sending) {
      _again = true;
      return;
    }
    _sending = true;
    do {
      _again = false;
      final wanted = _target;
      if (wanted == null) break;
      final ok = await widget.onTarget(wanted, confirm: false);
      if (!mounted) return;
      // 실패하면 서버가 아는 선택으로 되돌립니다.
      if (!ok && !_again) setState(() => _target = widget.secret.target);
    } while (_again);
    _sending = false;
  }

  Future<void> _vote(String? target) async {
    if (_voted) return;
    setState(() => _voted = true);
    final ok = await widget.onVote(target);
    if (!ok && mounted) setState(() => _voted = false);
  }

  void _showPeek() {
    _closePeek?.cancel();
    setState(() => _peeking = true);
    if (widget.view.phase != MafiaPhase.night) {
      SoundEffects.play(context, MafiaSounds.flip);
    }
    _closePeek = Timer(_peek, () {
      if (mounted) setState(_hide);
    });
  }

  void _hide() {
    _closePeek?.cancel();
    _peeking = false;
  }

  @override
  Widget build(BuildContext context) => ServerMomentBuilder(
    moments: mafiaPhoneMoments(widget.view, lockedUntil: _lockedUntil),
    builder: (context, now) {
      final view = widget.view, secret = widget.secret;
      var stage = resolveMafiaPhoneStage(
        view: view,
        secret: secret,
        uid: widget.uid,
        now: now,
        lockedUntil: _lockedUntil,
      );
      if (stage == MafiaPhoneStage.vote && _voted) {
        stage = MafiaPhoneStage.count;
      }
      final me = view.player(widget.uid), role = secret.role;
      final own =
          stage == MafiaPhoneStage.role || stage == MafiaPhoneStage.result;
      final peeked = _peeking && !own ? role : null;
      final timed = switch (stage) {
        MafiaPhoneStage.pick ||
        MafiaPhoneStage.quiz ||
        MafiaPhoneStage.meet ||
        MafiaPhoneStage.vote => true,
        _ => false,
      };
      return Stack(
        fit: StackFit.expand,
        children: [
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 350),
            child: KeyedSubtree(
              key: ValueKey(peeked ?? _groundOf(stage, role)),
              child: SizedBox.expand(
                child: _ground(peeked ?? _groundOf(stage, role)),
              ),
            ),
          ),
          ShowPhoneCanvas(
            builder: (context, size) => Stack(
              fit: StackFit.expand,
              children: [
                // 신분을 보는 동안에도 풀던 퀴즈와 메모는 그대로 둡니다.
                Visibility(
                  visible: peeked == null,
                  maintainState: true,
                  child: AnimatedSwitcher(
                    duration: MosiMotion.swap,
                    child: KeyedSubtree(
                      key: ValueKey(_bodyKey(stage)),
                      child: SizedBox.expand(
                        child: _body(stage, view, secret, size.height, now),
                      ),
                    ),
                  ),
                ),
                if (peeked != null) _peekScene(peeked),
                Positioned(
                  left: 14,
                  right: 18,
                  top: 13,
                  child: MafiaIdBar(
                    characterId: me?.characterId,
                    nickname: me?.nickname ?? '',
                    onPeek: own || role == null
                        ? null
                        : peeked != null
                        ? () => setState(_hide)
                        : _showPeek,
                    deadlineAt: view.deadlineAt,
                    totalSeconds: view.deadline.limit.inSeconds,
                    showTimer: timed && peeked == null,
                    // 밤에는 진동으로 역할을 들킬 수 있어 알리지 않습니다.
                    warnsTimeUp: stage == MafiaPhoneStage.vote,
                    onExit: view.finished
                        ? null
                        : (origin) => widget.onExit(origin, me?.characterId),
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    },
  );

  Widget _peekScene(MafiaRole role) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: () => setState(_hide),
    child: _roleScene(
      role,
      MosiText(
        MafiaCopy.tapToClose,
        textAlign: TextAlign.center,
        style: MafiaStyle.text(16, Colors.white, weight: FontWeight.w500),
      ),
    ),
  );

  Widget _roleScene(MafiaRole role, Widget footer) {
    final me = widget.view.player(widget.uid);
    return MafiaRoleScene(
      role: role,
      characterId: me?.characterId ?? '',
      nickname: me?.nickname ?? '',
      mates: [
        for (final uid in widget.secret.mates.keys)
          widget.view.player(uid)?.nickname ?? '',
      ],
      footer: footer,
    );
  }

  /// 배경은 방이 바뀔 때만 다시 나타납니다.
  Object _groundOf(MafiaPhoneStage stage, MafiaRole? role) => switch (stage) {
    MafiaPhoneStage.role || MafiaPhoneStage.pick => role ?? 'cover',
    MafiaPhoneStage.quiz => MafiaRole.citizen,
    MafiaPhoneStage.cover => 'cover',
    _ => 'day',
  };

  Widget _ground(Object ground) => switch (ground) {
    final MafiaRole room => MafiaGround(room: room),
    'cover' => const MafiaGround(cover: true),
    _ => const MafiaGround(),
  };

  Object _bodyKey(MafiaPhoneStage stage) => switch (stage) {
    MafiaPhoneStage.suspect || MafiaPhoneStage.verdict => 'verdict',
    _ => (stage, widget.view.round),
  };

  Widget _body(
    MafiaPhoneStage stage,
    MafiaView view,
    MafiaSecret secret,
    double height,
    int now,
  ) {
    final uid = widget.uid, alive = view.player(uid)?.alive ?? false;
    switch (stage) {
      case MafiaPhoneStage.role:
        final role = secret.role;
        if (role == null) {
          return const Center(
            child: CircularProgressIndicator(color: MafiaColors.gold),
          );
        }
        final ready = view.readyUids.contains(uid);
        return _roleScene(
          role,
          MafiaButton(
            room: role,
            label: ready
                ? MafiaCopy.waitingFor(
                    view.readyUids.length,
                    view.players.length,
                  )
                : MafiaCopy.confirm,
            onPressed: ready || widget.busy ? null : widget.onConfirmRole,
          ),
        );
      case MafiaPhoneStage.cover:
        return MafiaCoverView(
          alive: alive,
          begins: view.phase == MafiaPhase.night && now < view.deadlineAt,
        );
      case MafiaPhoneStage.pick:
        return MafiaNightView(
          view: view,
          secret: secret,
          uid: uid,
          target: secret.locked ? secret.target : _target ?? secret.target,
          busy: widget.busy,
          height: height,
          onTarget: _choose,
          onConfirm: () {
            final target = _target ?? secret.target;
            if (target != null) {
              unawaited(widget.onTarget(target, confirm: true));
            }
          },
        );
      case MafiaPhoneStage.quiz:
        return MafiaQuizView(bag: _quiz);
      case MafiaPhoneStage.morning:
        return const MafiaMorningView();
      case MafiaPhoneStage.news:
        return MafiaNewsView(
          view: view,
          uid: uid,
          savedByMe: alive && secret.role == MafiaRole.doctor,
        );
      case MafiaPhoneStage.meet:
        return MafiaMeetView(
          view: view,
          uid: uid,
          memo: _memo,
          busy: widget.busy,
          height: height,
          onMemo: (uid, mark) => setState(
            () => mark == null ? _memo.remove(uid) : _memo[uid] = mark,
          ),
          onVoteNow: widget.onVoteNow,
        );
      case MafiaPhoneStage.vote:
        return MafiaVoteView(
          view: view,
          uid: uid,
          target: _target,
          busy: widget.busy,
          height: height,
          onTarget: (target) => setState(() => _target = target),
          onVote: _vote,
        );
      case MafiaPhoneStage.count:
        final opening = view.phase == MafiaPhase.verdict;
        return MafiaCountView(
          view: view,
          uid: uid,
          votes: opening
              ? view.verdict!.countUpTo(openedBallots(view, now))
              : null,
          voted: {...view.votedUids, if (_voted) uid},
          height: height,
        );
      case MafiaPhoneStage.suspect || MafiaPhoneStage.verdict:
        return MafiaVerdictView(
          view: view,
          uid: uid,
          opened: stage == MafiaPhoneStage.verdict,
        );
      case MafiaPhoneStage.nobody:
        return MafiaNobodyView(noVotes: view.verdict?.ballots == 0);
      case MafiaPhoneStage.result:
        final since = now - view.stageStartedAt;
        return MafiaResultView(
          view: view,
          uid: uid,
          opened: [
            for (var i = 0; i <= view.players.length; i++)
              if (since >= view.revealAt(i)) i,
          ].length,
          height: height,
        );
    }
  }
}
