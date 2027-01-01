// [show_phone.dart] 는 러시안 룰렛 휴대폰의 새 화면을 그리는 파일이다.
//
// - [Package] : 러시안 룰렛
// - [Widget] : 행동 고르기, 기다리기, 총구 위치·결과 안내
//
// 서버 상태([RussianRouletteView])만 받아 그립니다. 규칙과 명령은 phone.dart가 맡습니다.
import 'dart:async';
import 'dart:math' as math;

import 'package:game_russian_roulette/src/rule_summary.dart';
import 'package:flutter/material.dart';
import 'package:game_kit/sound/app_sounds.dart';
import 'package:game_kit/characters/character_top_art.dart';
import 'package:game_kit/core/time/server_clock.dart';
import 'package:game_kit/game_flow/game_flow_copy.dart';
import 'package:game_kit/mosi_ui/mosi_pressable.dart';
import 'package:game_kit/mosi_ui/mosi_text.dart';
import 'package:game_kit/phone/widgets/show_header.dart';
import 'package:game_russian_roulette/src/action_art.dart';
import 'package:game_russian_roulette/src/show_tokens.dart';
import 'package:game_russian_roulette/src/theme.dart';
import 'package:game_russian_roulette/src/timing.dart';
import 'package:game_russian_roulette/src/view.dart';
import 'package:game_russian_roulette/src/widgets.dart';
import 'package:game_kit/core/theme/game_shadow_colors.dart';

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

/// 지금 상태에서 화면이 무엇을 말할지 정한 결과입니다.
class RoulettePhoneCue {
  const RoulettePhoneCue({
    required this.key,
    required this.title,
    required this.sub,
    this.characterId,
    this.action,
    required this.background,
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

  /// 탈락해 회색이 된 얼굴입니다.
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
  Color zone(String? uid) => rouletteZoneColor(game.players[uid]);
  if (game.finished) {
    final won = game.winnerUid == meUid;
    return RoulettePhoneCue(
      key: 'end',
      background: characterZoneColor(art(game.winnerUid) ?? ''),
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
      background: zone(meUid),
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
            background: zone(hitUid),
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
            background: RouletteShowColors.phoneOut,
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
      background: zone(meUid),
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
    background: onMe ? RouletteShowColors.phoneAim : zone(at),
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

/// 그 사람 자리의 바닥 색입니다. 태블릿과 같은 색이고, 탈락하면 어두운 회색입니다.
Color rouletteZoneColor(RoulettePlayerView? player) =>
    player == null || !player.alive
    ? RouletteShowColors.phoneOut
    : characterZoneColor(player.characterId);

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
    final seats = game.orderedPlayers;
    final mine = seats.indexWhere((p) => p.uid == widget.meUid);
    RoulettePlayerView? beside(int step) =>
        mine < 0 ? null : seats[(mine + step) % seats.length];
    final aimed = choosing && game.targetUid == widget.meUid;
    return MosiTapSound(
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 350),
        color: cue?.background ?? rouletteZoneColor(me),
        child: LayoutBuilder(
          builder: (context, box) {
            final inset = MediaQuery.paddingOf(context);
            final table = _TableLayout(box.biggest, inset.bottom);
            return Stack(
              children: [
                Positioned.fill(
                  child: _PhoneTable(
                    layout: table,
                    lowered: !choosing,
                    left: rouletteZoneColor(beside(1)),
                    right: rouletteZoneColor(beside(-1)),
                    beam: aimed,
                  ),
                ),
                Positioned.fill(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 320),
                    switchInCurve: Curves.easeOutCubic,
                    child: cue == null
                        ? _choose(me!, table, inset.top, aimed)
                        : Padding(
                            key: ValueKey(cue.key),
                            padding: EdgeInsets.fromLTRB(
                              22,
                              inset.top + _TableLayout.header,
                              22,
                              _TableLayout.loweredPeek(inset.bottom),
                            ),
                            child: _CueBody(cue: cue),
                          ),
                  ),
                ),
                Positioned(
                  left: 22,
                  right: 22,
                  top: inset.top + 20,
                  child: ShowPhoneHeader(
                    characterId: me?.characterId,
                    nickname: me?.nickname ?? '',
                    style: const ShowPhoneHeaderStyle(
                      foreground: RouletteShowColors.cream,
                    ),
                    showTimer:
                        game.phase == 'selecting' &&
                        !intro &&
                        !game.finished &&
                        (me?.alive ?? false),
                    expiresAt: game.deadlineAt == 0 ? null : game.deadlineAt,
                    totalSeconds: RussianRouletteTiming.turn.inSeconds,
                    warnsTimeUp: choosing,
                    rules: (_) =>
                        RussianRoulettePhoneRuleSummary(uid: widget.meUid),
                    onExit: widget.onExit,
                  ),
                ),
                if (game.finished)
                  Positioned(
                    left: 22,
                    right: 22,
                    bottom: inset.bottom + 40,
                    child: MosiText(
                      GameFlowCopy.resultButtonsOnTablet,
                      textAlign: TextAlign.center,
                      style: RouletteType.body(
                        17,
                        RouletteShowColors.ink,
                        weight: FontWeight.w700,
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _choose(
    RoulettePlayerView me,
    _TableLayout table,
    double top,
    bool aimed,
  ) {
    final picked = _picked;
    final ready = picked != null && !widget.busy;
    final head = top + _TableLayout.header;
    // 작은 휴대폰에서는 얼굴부터 줄여 버튼이 잘리지 않게 합니다.
    final seat = (table.top - head - 24).clamp(0.0, 220.0);
    return Stack(
      key: const ValueKey('choose'),
      children: [
        if (seat >= 110)
          Positioned(
            left: 0,
            right: 0,
            top: head,
            height: table.top - head,
            child: Center(
              child: _PhoneSeat(
                beat: aimed,
                child: ShowPhoneFace(
                  characterId: me.characterId,
                  size: seat - _PhoneSeat.rim * 2,
                  ringWidth: 6,
                  ring: aimed
                      ? RouletteShowColors.targetRing
                      : RouletteShowColors.cream,
                ),
              ),
            ),
          ),
        Positioned(
          left: 20,
          right: 20,
          top: table.top + _TableLayout.textInset,
          bottom: table.bottomGap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: MosiText(
                  aimed
                      ? rouletteText(
                          '총구가 나를 향해요',
                          'The gun points at you',
                          '枪口正对着你',
                          '槍口正對著你',
                        )
                      : rouletteText(
                          '이번 턴, 어떻게 할까요?',
                          'What will you do this turn?',
                          '这回合怎么做？',
                          '這回合怎麼做？',
                        ),
                  maxLines: 1,
                  style: RouletteType.display(
                    27,
                    RouletteShowColors.ink,
                    height: 1.25,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                spacing: 10,
                children: [
                  for (final action in RouletteAction.values)
                    Expanded(
                      child: _ActionTile(
                        action: action,
                        picked: picked == action,
                        faded: picked != null && picked != action,
                        resting:
                            action == RouletteAction.shield && me.shieldLocked,
                        onTap: () => setState(() => _picked = action),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              SizedBox(
                height: 24,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: MosiText(
                    picked != null
                        ? _actionHint(picked)
                        : me.shieldLocked
                        ? rouletteText(
                            '방패는 지난 턴에 써서 이번엔 쉬어요',
                            'Your shield rests this turn',
                            '护盾上回合用过，本回合休息',
                            '護盾上回合用過，本回合休息',
                          )
                        : '',
                    style: RouletteType.body(
                      16,
                      RouletteShowColors.ink,
                      weight: FontWeight.w700,
                      height: 1.4,
                    ),
                  ),
                ),
              ),
              const Spacer(),
              MosiPressable(
                haptic: true,
                onPressed: ready ? () => widget.onChoose(picked) : null,
                builder: (_, pressed) => AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  height: 60,
                  alignment: Alignment.center,
                  transform: Matrix4.translationValues(0, pressed ? 2 : 0, 0),
                  decoration: BoxDecoration(
                    color: ready
                        ? RouletteShowColors.ink
                        : RouletteShowColors.buttonOff,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: MosiText(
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
                      ready ? Colors.white : RouletteShowColors.buttonOffText,
                      weight: FontWeight.w900,
                      height: 1.2,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

//=======================아래쪽 둥근 판==============================
/// 휴대폰 아래에 놓인 둥근 판의 자리입니다. 시안(390×844)의 값을 폭에 맞춥니다.
@immutable
class _TableLayout {
  _TableLayout(this.size, double safeBottom)
    : scale = size.width / 390,
      bottomGap = math.max(30, safeBottom + 10) {
    top = size.height - bottomGap - 328 - textInset;
  }

  final Size size;
  final double scale;
  final double bottomGap;

  /// 판의 가장 높은 곳입니다.
  late final double top;

  /// 머리줄 아래까지의 높이입니다.
  static const header = 92.0;

  /// 판 꼭대기에서 글이 시작되는 곳까지입니다. 눈금 아래로 내려옵니다.
  static const textInset = 74.0;
  static const _lowered = 214.0;

  /// 지켜보는 동안 내려간 판이 화면에 남는 높이입니다.
  static double loweredPeek(double safeBottom) =>
      math.max(30, safeBottom + 10) + 328 + textInset - _lowered;

  double get radius => 496 * scale;
  Offset get center => Offset(size.width / 2, top + radius);

  @override
  bool operator ==(Object other) =>
      other is _TableLayout &&
      other.size == size &&
      other.bottomGap == bottomGap;

  @override
  int get hashCode => Object.hash(size, bottomGap);
}

class _PhoneTable extends StatelessWidget {
  const _PhoneTable({
    required this.layout,
    required this.lowered,
    required this.left,
    required this.right,
    required this.beam,
  });

  final _TableLayout layout;
  final bool lowered;
  final Color left;
  final Color right;
  final bool beam;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(end: lowered ? 1 : 0),
    duration: const Duration(milliseconds: 450),
    curve: Curves.easeOutCubic,
    builder: (_, down, _) => ClipRect(
      child: CustomPaint(
        painter: _TablePainter(layout, down, left, right, beam),
      ),
    ),
  );
}

class _TablePainter extends CustomPainter {
  const _TablePainter(this.layout, this.down, this.left, this.right, this.beam);

  final _TableLayout layout;
  final double down;
  final Color left;
  final Color right;
  final bool beam;

  @override
  void paint(Canvas canvas, Size size) {
    final k = layout.scale;
    final c = layout.center;
    final w = size.width;
    canvas.translate(0, down * _TableLayout._lowered);
    // 옆 두 자리의 바닥입니다. 태블릿처럼 총이 있는 가운데에서 갈라집니다.
    final line = Paint()
      ..color = RouletteShowColors.cream
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4;
    for (final (x, color) in [(-30 * k, left), (w + 30 * k, right)]) {
      final path = Path()
        ..moveTo(c.dx, c.dy)
        ..lineTo(x, c.dy - 720 * k)
        ..lineTo(x, c.dy)
        ..close();
      canvas
        ..drawPath(path, Paint()..color = color)
        ..drawPath(path, line);
    }
    if (beam) {
      final to = layout.top - 374 * k;
      final path = Path()
        ..addPolygon([
          Offset(c.dx - 14 * k, layout.top + 6),
          Offset(c.dx - 131 * k, to),
          Offset(c.dx + 131 * k, to),
          Offset(c.dx + 14 * k, layout.top + 6),
        ], true);
      canvas.drawPath(
        path,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.bottomCenter,
            end: Alignment.topCenter,
            colors: [
              RouletteShowColors.beam.withValues(alpha: .62),
              RouletteShowColors.beam.withValues(alpha: 0),
            ],
          ).createShader(Rect.fromLTRB(0, to, w, layout.top)),
      );
    }
    final rim = layout.radius + 26 * k;
    canvas
      ..drawCircle(
        c + const Offset(0, 6),
        rim,
        Paint()..color = RouletteShowColors.ink.withValues(alpha: .28),
      )
      ..drawCircle(c, rim, Paint()..color = RouletteShowColors.phoneRim)
      ..drawCircle(
        c,
        layout.radius + 11 * k,
        Paint()..color = RouletteShowColors.phoneTable,
      );
    final tick = Paint()
      ..color = RouletteShowColors.ink
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;
    const step = math.pi * 2 / 380;
    for (var i = -26; i <= 26; i++) {
      final d = Offset.fromDirection(-math.pi / 2 + i * step);
      final long = i % 4 == 0;
      canvas.drawLine(
        c + d * layout.radius,
        c + d * (layout.radius - (long ? 20 : 10) * k),
        tick,
      );
    }
    canvas.drawCircle(
      c,
      layout.radius - 34 * k,
      Paint()
        ..color = RouletteShowColors.ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6,
    );
  }

  @override
  bool shouldRepaint(_TablePainter old) =>
      old.layout != layout ||
      old.down != down ||
      old.left != left ||
      old.right != right ||
      old.beam != beam;
}

/// 캐릭터가 앉은 검은 자리입니다. [beat]면 심장처럼 뜁니다.
class _PhoneSeat extends StatefulWidget {
  const _PhoneSeat({required this.child, this.beat = false});
  final Widget child;
  final bool beat;

  static const rim = 22.0;

  @override
  State<_PhoneSeat> createState() => _PhoneSeatState();
}

class _PhoneSeatState extends State<_PhoneSeat>
    with SingleTickerProviderStateMixin {
  late final _beat = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(_PhoneSeat oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.beat != widget.beat) _sync();
  }

  void _sync() {
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (widget.beat && !still) {
      unawaited(_beat.repeat());
    } else {
      _beat.value = 0;
    }
  }

  @override
  void dispose() {
    _beat.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      color: RouletteShowColors.phoneSeat,
      shape: BoxShape.circle,
      boxShadow: [
        BoxShadow(
          color: Color(0x47000000),
          blurRadius: 30,
          offset: Offset(0, 16),
        ),
      ],
    ),
    child: Padding(
      padding: const EdgeInsets.all(_PhoneSeat.rim),
      child: AnimatedBuilder(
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
        child: widget.child,
      ),
    ),
  );
}

/// 행동 타일의 바탕·글자·테두리 색입니다.
({Color back, Color fore, Color edge}) _tileColors(RouletteAction action) =>
    switch (action) {
      RouletteAction.spin => (
        back: RouletteShowColors.red,
        fore: Colors.white,
        edge: RouletteShowColors.spinEdge,
      ),
      RouletteAction.shield => (
        back: RouletteShowColors.cream,
        fore: RouletteShowColors.ink,
        edge: RouletteShowColors.ink,
      ),
      RouletteAction.none => (
        back: RouletteShowColors.noneTile,
        fore: Colors.white,
        edge: RouletteShowColors.noneEdge,
      ),
    };

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.action,
    required this.picked,
    required this.faded,
    required this.resting,
    required this.onTap,
  });

  final RouletteAction action;
  final bool picked;

  /// 다른 행동을 골라 뒤로 물러난 상태입니다.
  final bool faded;

  /// 지난 턴에 써서 이번엔 못 쓰는 방패입니다.
  final bool resting;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final look = _tileColors(action);
    return Semantics(
      selected: picked,
      child: MosiPressable(
        haptic: true,
        onPressed: resting ? null : onTap,
        builder: (_, pressed) => AnimatedOpacity(
          duration: const Duration(milliseconds: 200),
          opacity: resting
              ? .32
              : faded
              ? .55
              : 1,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutCubic,
            height: 126,
            transform: Matrix4.translationValues(
              0,
              picked
                  ? -6
                  : pressed
                  ? 2
                  : 0,
              0,
            ),
            decoration: BoxDecoration(
              color: look.back,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(width: 3, color: look.edge),
              boxShadow: [
                if (picked) ...const [
                  BoxShadow(
                    color: Color(0x52171513),
                    blurRadius: 22,
                    offset: Offset(0, 14),
                  ),
                  BoxShadow(
                    color: RouletteShowColors.phonePick,
                    spreadRadius: 5,
                  ),
                ] else
                  const BoxShadow(
                    color: Color(0x47171513),
                    offset: Offset(0, 5),
                  ),
              ],
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                RouletteActionIcon(action: action, size: 50, color: look.fore),
                const SizedBox(height: 8),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: MosiText(
                    rouletteShowActionName(action),
                    maxLines: 1,
                    style: RouletteType.body(
                      18,
                      look.fore,
                      weight: FontWeight.w900,
                      height: 1.3,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CueBody extends StatelessWidget {
  const _CueBody({required this.cue});
  final RoulettePhoneCue cue;

  static const _gray = ColorFilter.matrix([
    .2126, .7152, .0722, 0, 0, //
    .2126, .7152, .0722, 0, 0, //
    .2126, .7152, .0722, 0, 0, //
    0, 0, 0, 1, 0,
  ]);

  Widget _figure() {
    final action = cue.action;
    if (action != null) {
      final look = _tileColors(action);
      return Container(
        width: 156,
        height: 156,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: look.back,
          borderRadius: BorderRadius.circular(38),
          border: Border.all(width: 4, color: look.edge),
          boxShadow: const [
            BoxShadow(
              color: GameShadowColors.medium,
              blurRadius: 30,
              offset: Offset(0, 14),
            ),
          ],
        ),
        child: RouletteActionIcon(action: action, size: 84, color: look.fore),
      );
    }
    final face = ShowPhoneFace(
      characterId: cue.characterId,
      size: 148 + cue.ringWidth * 2,
      ring: cue.ring,
      ringWidth: cue.ringWidth,
    );
    return _PhoneSeat(
      beat: cue.beat,
      child: cue.out ? ColorFiltered(colorFilter: _gray, child: face) : face,
    );
  }

  @override
  Widget build(BuildContext context) => Align(
    alignment: const Alignment(0, -.35),
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: SizedBox(
        width: 330,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 10),
            _figure(),
            const SizedBox(height: 24),
            Semantics(
              liveRegion: true,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: MosiText(
                  cue.title,
                  maxLines: 1,
                  style: RouletteType.display(
                    38,
                    RouletteShowColors.cream,
                    height: 1.2,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            MosiText(
              cue.sub,
              textAlign: TextAlign.center,
              style: RouletteType.body(
                17,
                RouletteShowColors.cream.withValues(alpha: .86),
                height: 1.5,
              ),
            ),
            if (cue.dots) ...[
              const SizedBox(height: 22),
              const ShowPhoneDots(color: RouletteShowColors.cream),
            ],
          ],
        ),
      ),
    ),
  );
}
