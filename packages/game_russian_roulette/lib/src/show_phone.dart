// [show_phone.dart] 는 러시안 룰렛 휴대폰의 새 화면을 그리는 파일이다.
//
// - [Package] : 러시안 룰렛
// - [Widget] : 행동 고르기, 기다리기, 총구 위치·결과 안내
//
// 서버 상태([RussianRouletteView])만 받아 그립니다. 규칙과 명령은 phone.dart가 맡습니다.
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:game_kit/sound/app_sounds.dart';
import 'package:game_kit/core/time/server_clock.dart';
import 'package:game_kit/mosi_ui/mosi_pressable.dart';
import 'package:game_kit/phone/widgets/show_phone_header.dart';
import 'package:game_russian_roulette/src/show_tokens.dart';
import 'package:game_russian_roulette/src/theme.dart';
import 'package:game_russian_roulette/src/timing.dart';
import 'package:game_russian_roulette/src/view.dart';
import 'package:game_russian_roulette/src/widgets.dart';

String rouletteShowActionName(RouletteAction action) => switch (action) {
  RouletteAction.spin => rouletteText('돌리기', 'Spin', '转动', '轉動'),
  RouletteAction.shield => rouletteText('방패', 'Shield', '护盾', '護盾'),
  RouletteAction.none => rouletteText('안 하기', 'Nothing', '不行动', '不行動'),
};

String _actionHint(RouletteAction action) => switch (action) {
  RouletteAction.spin => rouletteText(
    '총구를 다음 사람에게 넘겨요',
    'Pass the gun to the next player',
    '把枪口转给下一位',
    '把槍口轉給下一位',
  ),
  RouletteAction.shield => rouletteText(
    '이번 한 발을 막아요',
    'Block this shot',
    '挡住这一枪',
    '擋住這一槍',
  ),
  RouletteAction.none => rouletteText(
    '총구를 그대로 둬요',
    'Leave the gun as it is',
    '让枪口保持不动',
    '讓槍口保持不動',
  ),
};

IconData rouletteShowActionIcon(RouletteAction action) => switch (action) {
  RouletteAction.spin => Icons.refresh_rounded,
  RouletteAction.shield => Icons.shield_outlined,
  RouletteAction.none => Icons.do_not_disturb_on_outlined,
};

/// 지금 상태에서 화면이 무엇을 말할지 정한 결과입니다.
class RoulettePhoneCue {
  const RoulettePhoneCue({
    required this.key,
    required this.title,
    required this.sub,
    this.characterId,
    this.action,
    this.background = RouletteShowColors.phoneBase,
    this.ring = RouletteShowColors.cream,
    this.ringWidth = 6,
    this.out = false,
    this.beat = false,
    this.dots = false,
  });

  final String key;
  final String title;
  final String sub;
  final String? characterId;
  final RouletteAction? action;
  final Color background;
  final Color ring;
  final double ringWidth;

  /// 탈락해 회색으로 누운 얼굴입니다.
  final bool out;

  /// 심장처럼 뛰는 얼굴입니다.
  final bool beat;
  final bool dots;
}

/// 서버 단계와 지난 시간으로 휴대폰 안내를 정합니다.
RoulettePhoneCue roulettePhoneCue(
  RussianRouletteView game,
  String meUid, {
  required int elapsedMs,
  required bool intro,
  RouletteAction? action,
}) {
  final me = game.players[meUid];
  String name(String? uid) => game.players[uid]?.nickname ?? '';
  String? art(String? uid) => game.players[uid]?.characterId;
  if (game.finished) {
    final won = game.winnerUid == meUid;
    return RoulettePhoneCue(
      key: 'end',
      characterId: art(game.winnerUid),
      ring: RouletteShowColors.shieldGold,
      title: won
          ? rouletteText(
              '마지막까지 살았어요!',
              'You survived to the end!',
              '你活到了最后！',
              '你活到了最後！',
            )
          : rouletteText('아쉽게 졌어요', 'You lost', '很遗憾，你输了', '很遺憾，你輸了'),
      sub: won
          ? rouletteText(
              '최후의 1인이에요',
              'You are the last one standing',
              '你是最后一人',
              '你是最後一人',
            )
          : rouletteText(
              '최후의 1인은 ${name(game.winnerUid)}',
              '${name(game.winnerUid)} is the last one standing',
              '最后一人是${name(game.winnerUid)}',
              '最後一人是${name(game.winnerUid)}',
            ),
    );
  }
  if (intro) {
    return RoulettePhoneCue(
      key: 'intro',
      characterId: me?.characterId,
      background: RouletteShowColors.phoneIntro,
      beat: true,
      title: rouletteText(
        '나는 ${me?.nickname ?? ''}예요',
        'I am ${me?.nickname ?? ''}',
        '我是${me?.nickname ?? ''}',
        '我是${me?.nickname ?? ''}',
      ),
      sub: rouletteText(
        '숨죽이고 태블릿을 봐 주세요',
        'Hold your breath and watch the tablet',
        '屏住呼吸，看平板',
        '屏住呼吸，看平板',
      ),
    );
  }
  final outcome = game.phase == 'outcome';
  final blocked = game.shotBlocked == true;
  final hitUid = blocked
      ? game.targetUid
      : game.eliminatedUid ?? game.targetUid;
  if (outcome && hitUid == meUid) {
    return blocked
        ? RoulettePhoneCue(
            key: 'saved',
            characterId: me?.characterId,
            background: RouletteShowColors.phoneSaved,
            ring: RouletteShowColors.shieldGold,
            ringWidth: 10,
            title: rouletteText('막았어요!', 'Blocked!', '挡住了！', '擋住了！'),
            sub: rouletteText(
              '방패는 다음 턴에 쉬어요',
              'Your shield rests next turn',
              '护盾下回合休息',
              '護盾下回合休息',
            ),
          )
        : RoulettePhoneCue(
            key: 'out',
            characterId: me?.characterId,
            background: RouletteShowColors.phoneOut,
            out: true,
            title: rouletteText('탈락', 'Out', '淘汰', '淘汰'),
            sub: rouletteText(
              '남은 사람들을 지켜봐요',
              'Watch the others',
              '看看剩下的人',
              '看看剩下的人',
            ),
          );
  }
  if (me == null || !me.alive) {
    return RoulettePhoneCue(
      key: 'watch',
      characterId: me?.characterId,
      background: RouletteShowColors.phoneOut,
      out: true,
      title: rouletteText('관전 중', 'Watching', '观战中', '觀戰中'),
      sub: game.phase == 'selecting'
          ? rouletteText(
              '모두 고르고 있어요',
              'Everyone is choosing',
              '大家正在选择',
              '大家正在選擇',
            )
          : rouletteText('태블릿을 봐 주세요', 'Watch the tablet', '请看平板', '請看平板'),
    );
  }
  if (outcome) {
    return blocked
        ? RoulettePhoneCue(
            key: 'other-saved',
            characterId: art(hitUid),
            title: rouletteText(
              '${name(hitUid)}, 막았어요',
              '${name(hitUid)} blocked it',
              '${name(hitUid)} 挡住了',
              '${name(hitUid)} 擋住了',
            ),
            sub: rouletteText(
              '이번 턴엔 아무도 탈락하지 않았어요',
              'Nobody is out this turn',
              '这回合没有人淘汰',
              '這回合沒有人淘汰',
            ),
          )
        : RoulettePhoneCue(
            key: 'other-out',
            characterId: art(hitUid),
            out: true,
            title: rouletteText('살았어요!', 'You survived!', '你活下来了！', '你活下來了！'),
            sub: rouletteText(
              '${name(hitUid)} 탈락, ${game.aliveCount}명 남았어요',
              '${name(hitUid)} is out, ${game.aliveCount} left',
              '${name(hitUid)} 淘汰，剩${game.aliveCount}人',
              '${name(hitUid)} 淘汰，剩${game.aliveCount}人',
            ),
          );
  }
  final mine = action ?? game.actions[meUid] ?? RouletteAction.none;
  if (game.phase == 'selecting' || game.phase == 'revealing') {
    final waiting = game.phase == 'selecting';
    return RoulettePhoneCue(
      key: waiting ? 'wait' : 'reveal',
      action: mine,
      dots: waiting,
      title: rouletteShowActionName(mine),
      sub: waiting
          ? rouletteText(
              '다른 사람을 기다려요 ${game.choiceCount} / ${game.aliveCount}',
              'Waiting for others ${game.choiceCount} / ${game.aliveCount}',
              '等待其他人 ${game.choiceCount} / ${game.aliveCount}',
              '等待其他人 ${game.choiceCount} / ${game.aliveCount}',
            )
          : rouletteText(
              '태블릿에서 모두의 선택을 공개해요',
              'Everyone’s choices are shown on the tablet',
              '平板上正在公开大家的选择',
              '平板上正在公開大家的選擇',
            ),
    );
  }
  final firing = game.phase == 'firing';
  final at = firing ? game.targetUid : rouletteGunAt(game, elapsedMs);
  final onMe = at == meUid;
  if (firing && onMe) {
    return RoulettePhoneCue(
      key: 'aimed',
      characterId: me.characterId,
      background: RouletteShowColors.red,
      ring: RouletteShowColors.targetRing,
      ringWidth: 8,
      beat: true,
      title: rouletteText(
        '나를 겨눴어요!',
        'It’s pointing at you!',
        '枪口对准了你！',
        '槍口對準了你！',
      ),
      sub: mine == RouletteAction.shield
          ? rouletteText(
              '방패를 들고 있어요',
              'You have your shield up',
              '你举着护盾',
              '你舉著護盾',
            )
          : rouletteText('방패가 없어요', 'You have no shield', '你没有护盾', '你沒有護盾'),
    );
  }
  return RoulettePhoneCue(
    key: 'gun-$at-$firing',
    characterId: art(at),
    background: onMe
        ? RouletteShowColors.phoneAim
        : RouletteShowColors.phoneBase,
    ring: onMe ? RouletteShowColors.targetRing : RouletteShowColors.cream,
    ringWidth: onMe ? 8 : 6,
    title: firing
        ? rouletteText(
            '${name(at)} 쪽이에요',
            'Pointing at ${name(at)}',
            '指向${name(at)}',
            '指向${name(at)}',
          )
        : onMe
        ? rouletteText('내 앞이에요', 'In front of you', '在你面前', '在你面前')
        : rouletteText(
            '${name(at)} 앞',
            'At ${name(at)}',
            '在${name(at)}面前',
            '在${name(at)}面前',
          ),
    sub: firing
        ? rouletteText('숨죽여 지켜봐요', 'Hold your breath', '屏住呼吸看着', '屏住呼吸看著')
        : rouletteText(
            '총구가 시계 방향으로 돌아요',
            'The gun turns clockwise',
            '枪口顺时针转动',
            '槍口順時針轉動',
          ),
  );
}

/// 회전 단계에서 지금 총구 앞에 있는 사람입니다.
///
/// 서버는 도착한 대상만 알려 주므로, 남은 칸만큼 시계 반대로 되짚습니다.
String? rouletteGunAt(RussianRouletteView game, int elapsedMs) {
  final alive = [
    for (final p in game.orderedPlayers)
      if (p.alive) p.uid,
  ];
  final end = alive.indexOf(game.targetUid ?? '');
  if (end < 0) return game.targetUid;
  final done = RussianRouletteTiming.completedRotationSteps(
    Duration(milliseconds: elapsedMs),
    game.spinCount,
  );
  return alive[(end - (game.spinCount - done)) % alive.length];
}

/// 첫 턴은 태블릿 시작 연출만큼 마감이 깁니다. 그동안인지 알려 줍니다.
bool roulettePhoneIntro(RussianRouletteView game) {
  if (game.phase != 'selecting' || game.round != 1 || game.paused) return false;
  if (game.deadlineAt <= 0 || !ServerClock.hasSynced) return false;
  return game.deadlineAt - ServerClock.nowMillis() >
      RussianRouletteTiming.turn.inMilliseconds;
}

//=======================화면==============================
class RouletteShowPhone extends StatefulWidget {
  const RouletteShowPhone({
    super.key,
    required this.game,
    required this.meUid,
    required this.elapsedMs,
    required this.onChoose,
    this.submitted = false,
    this.action,
    this.busy = false,
    this.onExit,
  });

  final RussianRouletteView game;
  final String meUid;
  final int elapsedMs;
  final ValueChanged<RouletteAction> onChoose;

  /// 서버가 내 선택을 받았거나, 보내는 중인지입니다.
  final bool submitted;
  final RouletteAction? action;
  final bool busy;
  final void Function(Offset origin)? onExit;

  @override
  State<RouletteShowPhone> createState() => _RouletteShowPhoneState();
}

class _RouletteShowPhoneState extends State<RouletteShowPhone> {
  RouletteAction? _picked;
  String _turn = '';
  Timer? _introTimer;

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(RouletteShowPhone oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  @override
  void dispose() {
    _introTimer?.cancel();
    super.dispose();
  }

  void _sync() {
    final game = widget.game;
    final turn = '${game.startedAt}:${game.round}';
    if (turn != _turn) {
      _turn = turn;
      _picked = null;
    }
    _introTimer?.cancel();
    if (roulettePhoneIntro(game)) {
      // 시작 연출이 끝나는 순간 고르기 화면으로 넘어갑니다.
      final wait =
          game.deadlineAt -
          ServerClock.nowMillis() -
          RussianRouletteTiming.turn.inMilliseconds;
      _introTimer = Timer(Duration(milliseconds: wait + 20), () {
        if (mounted) setState(() {});
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final game = widget.game;
    final me = game.players[widget.meUid];
    final intro = roulettePhoneIntro(game);
    final choosing =
        !game.finished &&
        game.phase == 'selecting' &&
        !intro &&
        me != null &&
        me.alive &&
        !widget.submitted;
    final cue = choosing
        ? null
        : roulettePhoneCue(
            game,
            widget.meUid,
            elapsedMs: widget.elapsedMs,
            intro: intro,
            action: widget.action,
          );
    return MosiTapSound(
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 350),
        color: cue?.background ?? RouletteShowColors.phoneBase,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 20, 22, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ShowPhoneHeader(
                  characterId: me?.characterId,
                  nickname: me?.nickname ?? '',
                  style: const ShowPhoneHeaderStyle(
                    foreground: RouletteShowColors.cream,
                    exitBack: RouletteShowColors.tile,
                    exitTile: RouletteShowColors.cream,
                    exitIcon: RouletteShowColors.red,
                  ),
                  showTimer:
                      game.phase == 'selecting' &&
                      !intro &&
                      !game.finished &&
                      (me?.alive ?? false),
                  expiresAt: game.deadlineAt == 0 ? null : game.deadlineAt,
                  totalSeconds: RussianRouletteTiming.turn.inSeconds,
                  warnsTimeUp: choosing,
                  onExit: widget.onExit,
                ),
                const SizedBox(height: 10),
                if (!game.finished)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _small(
                        rouletteText(
                          '${game.round}턴',
                          'Turn ${game.round}',
                          '第${game.round}回合',
                          '第${game.round}回合',
                        ),
                      ),
                      _small(
                        rouletteText(
                          '${game.aliveCount}명 생존',
                          '${game.aliveCount} alive',
                          '${game.aliveCount}人存活',
                          '${game.aliveCount}人存活',
                        ),
                      ),
                    ],
                  ),
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 320),
                    switchInCurve: Curves.easeOutCubic,
                    transitionBuilder: (child, animation) => FadeTransition(
                      opacity: animation,
                      child: SlideTransition(
                        position: Tween(
                          begin: const Offset(0, .03),
                          end: Offset.zero,
                        ).animate(animation),
                        child: child,
                      ),
                    ),
                    child: cue == null
                        ? _choose(me!)
                        : _CueBody(key: ValueKey(cue.key), cue: cue),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _small(String text) => Text(
    text,
    style: RouletteType.body(
      16,
      RouletteShowColors.cream,
      weight: FontWeight.w700,
    ),
  );

  Widget _choose(RoulettePlayerView me) {
    final picked = _picked;
    final ready = picked != null && !widget.busy;
    return LayoutBuilder(
      key: const ValueKey('choose'),
      builder: (context, box) {
        // 작은 휴대폰에서는 얼굴부터 줄여 버튼이 잘리지 않게 합니다.
        final face = (box.maxHeight - 420).clamp(0.0, 200.0);
        return SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: box.maxHeight),
            child: IntrinsicHeight(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 14),
                  if (face >= 72)
                    Center(
                      child: ShowPhoneFace(
                        characterId: me.characterId,
                        size: face,
                        ringWidth: 8,
                        ring: RouletteShowColors.cream,
                      ),
                    ),
                  const SizedBox(height: 20),
                  Text(
                    rouletteText(
                      '이번 턴, 어떻게 할까요?',
                      'What will you do this turn?',
                      '这回合怎么做？',
                      '這回合怎麼做？',
                    ),
                    style: RouletteType.body(
                      25,
                      RouletteShowColors.cream,
                      weight: FontWeight.w900,
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(height: 16),
                  for (final action in RouletteAction.values) ...[
                    _ActionTile(
                      action: action,
                      picked: picked == action,
                      resting:
                          action == RouletteAction.shield && me.shieldLocked,
                      onTap: () => setState(() => _picked = action),
                    ),
                    if (action != RouletteAction.values.last)
                      const SizedBox(height: 10),
                  ],
                  const Spacer(),
                  const SizedBox(height: 14),
                  MosiPressable(
                    haptic: true,
                    onPressed: ready ? () => widget.onChoose(picked) : null,
                    builder: (_, pressed) => AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      height: 60,
                      alignment: Alignment.center,
                      transform: Matrix4.translationValues(
                        0,
                        pressed ? 2 : 0,
                        0,
                      ),
                      decoration: BoxDecoration(
                        color: ready
                            ? RouletteShowColors.red
                            : RouletteShowColors.tileIcon,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        picked == null
                            ? rouletteText(
                                '하나를 골라 주세요',
                                'Pick one',
                                '请选择一个',
                                '請選擇一個',
                              )
                            : rouletteText(
                                '${rouletteShowActionName(picked)} 확정',
                                'Confirm ${rouletteShowActionName(picked)}',
                                '确认${rouletteShowActionName(picked)}',
                                '確認${rouletteShowActionName(picked)}',
                              ),
                        style: RouletteType.body(
                          18,
                          ready ? Colors.white : RouletteShowColors.tileOff,
                          weight: FontWeight.w900,
                          height: 1.2,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.action,
    required this.picked,
    required this.resting,
    required this.onTap,
  });

  final RouletteAction action;
  final bool picked;

  /// 지난 턴에 써서 이번엔 못 쓰는 방패입니다.
  final bool resting;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fore = picked
        ? RouletteShowColors.ink
        : resting
        ? RouletteShowColors.tileOff
        : RouletteShowColors.cream;
    return Semantics(
      selected: picked,
      child: MosiPressable(
        haptic: true,
        onPressed: resting ? null : onTap,
        builder: (_, pressed) => AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          height: 84,
          padding: const EdgeInsets.fromLTRB(14, 0, 18, 0),
          decoration: BoxDecoration(
            color: picked
                ? RouletteShowColors.cream
                : pressed
                ? RouletteShowColors.tileIcon
                : RouletteShowColors.tile,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              width: 3,
              color: picked
                  ? RouletteShowColors.targetRing
                  : RouletteShowColors.targetRing.withValues(alpha: 0),
            ),
          ),
          child: Row(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: picked
                      ? RouletteShowColors.red
                      : RouletteShowColors.tileIcon,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(
                  rouletteShowActionIcon(action),
                  size: 30,
                  color: picked ? Colors.white : fore,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      rouletteShowActionName(action),
                      style: RouletteType.body(
                        20,
                        fore,
                        weight: FontWeight.w900,
                        height: 1.3,
                      ),
                    ),
                    Text(
                      resting
                          ? rouletteText(
                              '지난 턴에 써서 이번엔 쉬어요',
                              'Used last turn, resting now',
                              '上回合用过，本回合休息',
                              '上回合用過，本回合休息',
                            )
                          : _actionHint(action),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: RouletteType.body(
                        14,
                        fore.withValues(alpha: fore.a * .82),
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CueBody extends StatefulWidget {
  const _CueBody({super.key, required this.cue});
  final RoulettePhoneCue cue;

  @override
  State<_CueBody> createState() => _CueBodyState();
}

class _CueBodyState extends State<_CueBody>
    with SingleTickerProviderStateMixin {
  late final _beat = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (widget.cue.beat && !still) unawaited(_beat.repeat());
  }

  @override
  void dispose() {
    _beat.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cue = widget.cue;
    final action = cue.action;
    Widget face = action != null
        ? Container(
            width: 148,
            height: 148,
            decoration: BoxDecoration(
              color: RouletteShowColors.cream,
              borderRadius: BorderRadius.circular(44),
            ),
            child: Icon(
              rouletteShowActionIcon(action),
              size: 84,
              color: RouletteShowColors.ink,
            ),
          )
        : ShowPhoneFace(
            characterId: cue.characterId,
            size: 148 + cue.ringWidth * 2,
            ring: cue.ring,
            ringWidth: cue.ringWidth,
          );
    if (cue.out) {
      face = TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeOutBack,
        builder: (_, value, child) =>
            Transform.rotate(angle: -math.pi / 2 * value, child: child),
        child: ColorFiltered(
          colorFilter: const ColorFilter.matrix([
            .2126, .7152, .0722, 0, 0, //
            .2126, .7152, .0722, 0, 0, //
            .2126, .7152, .0722, 0, 0, //
            0, 0, 0, 1, 0,
          ]),
          child: face,
        ),
      );
    }
    if (cue.beat) {
      face = AnimatedBuilder(
        animation: _beat,
        builder: (_, child) => Transform.scale(
          scale:
              1 +
              .07 *
                  math
                      .pow(math.sin(math.min(1, _beat.value * 2) * math.pi), 2)
                      .toDouble(),
          child: child,
        ),
        child: face,
      );
    }
    return Align(
      alignment: const Alignment(0, -.35),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(padding: const EdgeInsets.all(10), child: face),
            const SizedBox(height: 18),
            Semantics(
              liveRegion: true,
              child: Text(
                cue.title,
                textAlign: TextAlign.center,
                style: RouletteType.display(
                  38,
                  RouletteShowColors.cream,
                  height: 1.2,
                ),
              ),
            ),
            const SizedBox(height: 10),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 300),
              child: Text(
                cue.sub,
                textAlign: TextAlign.center,
                style: RouletteType.body(
                  17,
                  RouletteShowColors.cream.withValues(alpha: .86),
                  height: 1.5,
                ),
              ),
            ),
            if (cue.dots) ...[
              const SizedBox(height: 22),
              const ShowPhoneDots(color: RouletteShowColors.cream),
            ],
          ],
        ),
      ),
    );
  }
}
