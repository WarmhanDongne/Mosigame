import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:game_kit/core/constants/room_character.dart';
import 'package:game_kit/localization/game_locale.dart';
import 'package:game_kit/mosi_ui/mosi_text.dart';
import 'package:game_kit/sound/app_sounds.dart';
import 'package:game_kit/sound/sound_effects.dart';
import 'package:project00/platform/home/collection/lobby_progress.dart';
import 'package:project00/platform/home/collection/lobby_settlement.dart';
import 'package:project00/platform/home/newgui/common/lobby_canvas.dart';
import 'package:project00/platform/home/newgui/common/lobby_collection_parts.dart';
import 'package:project00/platform/home/newgui/common/lobby_collection_strings.dart';
import 'package:project00/platform/home/newgui/common/lobby_controls.dart';
import 'package:project00/platform/theme/lobby_float_tokens.dart';
import 'package:project00/platform/theme/lobby_prototype_style.dart';
import 'package:project00/platform/theme/lobby_settle_tokens.dart';

/// 태블릿에서 '로비로 나가기'를 눌렀을 때 각자 휴대폰에 나오는 정산 화면입니다.
///
/// 서버가 남긴 기록을 `PlaySettlementWatcher`가 비교해 대기실에서 띄웁니다.
class PhoneSettleView extends StatefulWidget {
  const PhoneSettleView({
    super.key,
    required this.settlement,
    required this.characterId,
    required this.collection,
    required this.onDone,
    this.onUnlock,
  });

  final LobbySettlement settlement;
  final String? characterId;

  /// 정산이 반영된 뒤의 도전과제 상태입니다.
  final LobbyCollection collection;
  final VoidCallback onDone;
  final ValueChanged<LobbyChallenge>? onUnlock;

  @override
  State<PhoneSettleView> createState() => _PhoneSettleViewState();
}

class _PhoneSettleViewState extends State<PhoneSettleView> {
  int _step = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  @override
  void didUpdateWidget(PhoneSettleView old) {
    super.didUpdateWidget(old);
    if (old.settlement.outcome != widget.settlement.outcome) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _start());
    }
  }

  /// 결과를 알게 된 때부터 숫자를 바꿉니다. 기다리는 동안에는 이전 기록을 둡니다.
  void _start() {
    if (!mounted) return;
    final outcome = widget.settlement.outcome;
    if (outcome == LobbyGameOutcome.waiting) return;
    final sound = switch (outcome) {
      LobbyGameOutcome.win => AppSounds.win,
      LobbyGameOutcome.lose => AppSounds.lose,
      LobbyGameOutcome.draw => AppSounds.draw,
      _ => null,
    };
    if (sound != null) SoundEffects.play(context, sound);
    _timer?.cancel();
    if (!outcome.decided || MediaQuery.disableAnimationsOf(context)) {
      // 바뀐 숫자가 없으면 차례로 보여 줄 것도 없습니다.
      setState(() => _step = LobbySettleSpec.steps);
      return;
    }
    setState(() => _step = 0);
    _timer = Timer(LobbySettleSpec.first, _advance);
  }

  /// 플레이 → 승패 → 승률 → 연승 → 도전과제 순서로 하나씩 바뀝니다.
  void _advance() {
    if (!mounted || _step >= LobbySettleSpec.steps) return;
    setState(() => _step += 1);
    final ready = widget.collection.hasReady;
    SoundEffects.play(
      context,
      _step < LobbySettleSpec.steps
          ? AppSounds.statUp
          : ready
          ? AppSounds.unlock
          : AppSounds.statUp,
    );
    if (_step < LobbySettleSpec.steps) {
      _timer = Timer(LobbySettleSpec.step, _advance);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final landscape =
        MediaQuery.orientationOf(context) == Orientation.landscape;
    return Material(
      color: LobbySettleSpec.back,
      child: MosiTapSound(
        child: LobbyCanvas(
          design: landscape
              ? LobbyProtoStyle.phoneCanvas.flipped
              : LobbyProtoStyle.phoneCanvas,
          builder: (context, m) =>
              SafeArea(child: landscape ? _landscape(m) : _portrait(m)),
        ),
      ),
    );
  }

  Widget _portrait(LobbyMetrics m) => Padding(
    padding: EdgeInsets.fromLTRB(m.px(20), m.px(20), m.px(20), m.px(20)),
    child: Column(
      children: <Widget>[
        Expanded(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: SizedBox(
              width: m.size.width - m.px(40),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  _hero(m, 38),
                  SizedBox(height: m.px(18)),
                  ..._stats(m, false),
                ],
              ),
            ),
          ),
        ),
        SizedBox(height: m.px(14)),
        SizedBox(width: double.infinity, child: _done()),
      ],
    ),
  );

  Widget _landscape(LobbyMetrics m) => Padding(
    padding: EdgeInsets.symmetric(horizontal: m.px(26), vertical: m.px(14)),
    child: Row(
      children: <Widget>[
        SizedBox(
          width: m.px(236),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Flexible(
                child: FittedBox(fit: BoxFit.scaleDown, child: _hero(m, 34)),
              ),
              SizedBox(height: m.px(12)),
              SizedBox(width: m.px(200), child: _done()),
            ],
          ),
        ),
        SizedBox(width: m.px(24)),
        Expanded(
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: SizedBox(
                width: m.px(520),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: _stats(m, true),
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );

  Widget _done() => LobbyPrimaryButton(
    key: const ValueKey<String>('phone-settle-done'),
    label: GameLocale.select(ko: '확인', en: 'OK', zhHans: '确定', zhHant: '確定'),
    onPressed: widget.onDone,
  );

  Widget _hero(LobbyMetrics m, double size) {
    final locale = Localizations.maybeLocaleOf(context);
    final outcome = widget.settlement.outcome;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        _SettleCharacter(
          characterId: widget.characterId,
          outcome: outcome,
          size: m.px(LobbySettleSpec.character),
        ),
        // 긴 안내와 번역도 한 줄에 맞춥니다.
        FittedBox(
          fit: BoxFit.scaleDown,
          child: MosiText(
            switch (outcome) {
              LobbyGameOutcome.win => GameLocale.select(
                ko: '이겼어요!',
                en: 'You won!',
                zhHans: '你赢了！',
                zhHant: '你贏了！',
              ),
              LobbyGameOutcome.lose => GameLocale.select(
                ko: '아쉽게 졌어요',
                en: 'So close!',
                zhHans: '很遗憾，你输了',
                zhHant: '很遺憾，你輸了',
              ),
              LobbyGameOutcome.draw => GameLocale.select(
                ko: '비겼어요',
                en: 'It’s a draw',
                zhHans: '打平了',
                zhHant: '打平了',
              ),
              LobbyGameOutcome.waiting => GameLocale.select(
                ko: '기록을 정리하고 있어요',
                en: 'Saving your result',
                zhHans: '正在整理记录',
                zhHant: '正在整理紀錄',
              ),
              LobbyGameOutcome.late => GameLocale.select(
                ko: '기록이 조금 늦어져요',
                en: 'Your result is on its way',
                zhHans: '记录稍后更新',
                zhHant: '紀錄稍後更新',
              ),
              LobbyGameOutcome.unranked => GameLocale.select(
                ko: '기록 없이 끝났어요',
                en: 'This game was not counted',
                zhHans: '本局不计入记录',
                zhHant: '本局不計入紀錄',
              ),
            },
            style: LobbyProtoStyle.text(
              m.px(size),
              weight: FontWeight.w900,
              height: 1.2,
              locale: locale,
            ),
          ),
        ),
        SizedBox(height: m.px(4)),
        MosiText(
          widget.settlement.gameName,
          style: LobbyProtoStyle.text(
            m.px(16),
            weight: FontWeight.w700,
            color: LobbySettleSpec.label,
            locale: locale,
          ),
        ),
      ],
    );
  }

  List<Widget> _stats(LobbyMetrics m, bool landscape) {
    final s = widget.settlement;
    final a = s.before, b = s.after;
    final gap = SizedBox(height: m.px(landscape ? 12 : 14));
    final next = widget.collection.next;
    return <Widget>[
      _RateCard(
        before: a.winRate,
        after: b.winRate,
        shown: _step >= 3,
        landscape: landscape,
      ),
      gap,
      Row(
        children: <Widget>[
          for (final (i, (label, x, y, at, good))
              in <(String, int, int, int, bool)>[
                (
                  GameLocale.select(
                    ko: '플레이',
                    en: 'Played',
                    zhHans: '场次',
                    zhHant: '場次',
                  ),
                  a.plays,
                  b.plays,
                  1,
                  true,
                ),
                (
                  GameLocale.select(
                    ko: '승리',
                    en: 'Won',
                    zhHans: '胜',
                    zhHant: '勝',
                  ),
                  a.wins,
                  b.wins,
                  2,
                  true,
                ),
                (
                  GameLocale.select(
                    ko: '패배',
                    en: 'Lost',
                    zhHans: '负',
                    zhHant: '敗',
                  ),
                  a.plays - a.wins,
                  b.plays - b.wins,
                  2,
                  false,
                ),
                (
                  GameLocale.select(
                    ko: '연승',
                    en: 'Streak',
                    zhHans: '连胜',
                    zhHant: '連勝',
                  ),
                  s.streakBefore,
                  s.streakAfter,
                  4,
                  s.streakAfter > s.streakBefore,
                ),
              ].indexed) ...<Widget>[
            if (i > 0) SizedBox(width: m.px(landscape ? 10 : 8)),
            Expanded(
              child: _Tile(
                label: label,
                before: x,
                after: y,
                shown: _step >= at,
                good: good,
                landscape: landscape,
              ),
            ),
          ],
        ],
      ),
      gap,
      AnimatedOpacity(
        duration: LobbySettleSpec.change,
        opacity: _step >= LobbySettleSpec.steps ? 1 : 0,
        child: _GoalCard(
          challenge: next,
          collection: widget.collection,
          onUnlock: widget.collection.isReady(next) && widget.onUnlock != null
              ? () => widget.onUnlock!(next)
              : null,
        ),
      ),
    ];
  }
}

BoxDecoration _card(LobbyMetrics m, {double radius = LobbySettleSpec.radius}) =>
    BoxDecoration(
      color: LobbyProtoStyle.surface,
      borderRadius: BorderRadius.circular(m.px(radius)),
      boxShadow: <BoxShadow>[
        BoxShadow(
          color: LobbyProtoStyle.primaryA(.1),
          blurRadius: m.px(20),
          offset: Offset(0, m.px(6)),
        ),
      ],
    );

class _RateCard extends StatelessWidget {
  const _RateCard({
    required this.before,
    required this.after,
    required this.shown,
    required this.landscape,
  });

  final int before;
  final int after;
  final bool shown;
  final bool landscape;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    final locale = Localizations.maybeLocaleOf(context);
    final gap = after - before;
    final tone = gap >= 0 ? LobbySettleSpec.up : LobbySettleSpec.down;
    return Container(
      padding: EdgeInsets.fromLTRB(
        m.px(20),
        m.px(landscape ? 14 : 18),
        m.px(20),
        m.px(landscape ? 16 : 20),
      ),
      decoration: _card(m),
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(
          begin: before.toDouble(),
          end: (shown ? after : before).toDouble(),
        ),
        duration: LobbySettleSpec.change,
        curve: Curves.easeOutCubic,
        builder: (context, rate, _) => Column(
          children: <Widget>[
            Row(
              children: <Widget>[
                MosiText(
                  GameLocale.select(
                    ko: '승률',
                    en: 'Win rate',
                    zhHans: '胜率',
                    zhHant: '勝率',
                  ),
                  style: LobbyProtoStyle.text(
                    m.px(17),
                    weight: FontWeight.w900,
                    color: LobbySettleSpec.label,
                    locale: locale,
                  ),
                ),
                const Spacer(),
                AnimatedScale(
                  duration: LobbySettleSpec.change,
                  curve: Curves.easeOutBack,
                  scale: shown && gap != 0 ? 1 : 0,
                  child: Container(
                    height: m.px(32),
                    padding: EdgeInsets.symmetric(horizontal: m.px(10)),
                    decoration: BoxDecoration(
                      color: gap >= 0
                          ? LobbySettleSpec.upSoft
                          : LobbySettleSpec.downSoft,
                      borderRadius: BorderRadius.circular(m.px(16)),
                    ),
                    child: Row(
                      children: <Widget>[
                        Icon(
                          gap >= 0
                              ? Icons.arrow_drop_up_rounded
                              : Icons.arrow_drop_down_rounded,
                          size: m.px(24),
                          color: tone,
                        ),
                        MosiText(
                          '${gap.abs()}%p',
                          style: LobbyProtoStyle.text(
                            m.px(17),
                            weight: FontWeight.w900,
                            color: tone,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SizedBox(width: m.px(12)),
                MosiText(
                  '${rate.round()}%',
                  style:
                      LobbyProtoStyle.text(
                        m.px(landscape ? 40 : 48),
                        weight: FontWeight.w900,
                        height: 1.1,
                      ).copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                ),
              ],
            ),
            SizedBox(height: m.px(10)),
            ClipRRect(
              borderRadius: BorderRadius.circular(m.px(7)),
              child: SizedBox(
                height: m.px(14),
                child: LayoutBuilder(
                  builder: (context, box) {
                    final low = math.min(before.toDouble(), rate) / 100;
                    final high = math.max(before.toDouble(), rate) / 100;
                    return Stack(
                      fit: StackFit.expand,
                      children: <Widget>[
                        const ColoredBox(color: LobbySettleSpec.track),
                        Positioned(
                          left: 0,
                          top: 0,
                          bottom: 0,
                          width: box.maxWidth * high,
                          child: ColoredBox(color: tone),
                        ),
                        Positioned(
                          left: 0,
                          top: 0,
                          bottom: 0,
                          width: box.maxWidth * low,
                          child: ColoredBox(color: LobbyProtoStyle.primary),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.label,
    required this.before,
    required this.after,
    required this.shown,
    required this.good,
    required this.landscape,
  });

  final String label;
  final int before;
  final int after;
  final bool shown;

  /// 늘어난 것이 좋은 숫자인지입니다(패배·끊긴 연승은 붉게).
  final bool good;
  final bool landscape;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    final gap = after - before;
    final changed = shown && gap != 0;
    return Container(
      height: m.px(landscape ? 90 : 108),
      decoration: _card(m, radius: 22),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          MosiText(
            label,
            maxLines: 1,
            style: LobbyProtoStyle.text(
              m.px(15),
              weight: FontWeight.w700,
              color: LobbySettleSpec.label,
              locale: Localizations.maybeLocaleOf(context),
            ),
          ),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 320),
            transitionBuilder: (child, animation) => ScaleTransition(
              scale: CurvedAnimation(
                parent: animation,
                curve: Curves.easeOutBack,
              ),
              child: child,
            ),
            child: Padding(
              key: ValueKey<int>(shown ? after : before),
              // 네 자리부터는 카드 끝에 닿지 않게 작게 씁니다.
              padding: m.insets(left: 8, right: 8),
              child: MosiFitText(
                '${shown ? after : before}',
                style: LobbyProtoStyle.text(
                  m.px(landscape ? 27 : 32),
                  weight: FontWeight.w900,
                  height: 1.2,
                ),
              ),
            ),
          ),
          SizedBox(
            height: m.px(22),
            child: changed
                ? MosiFitText(
                    '${gap > 0 ? '+' : '-'}${gap.abs()}',
                    style: LobbyProtoStyle.text(
                      m.px(16),
                      weight: FontWeight.w900,
                      color: good ? LobbySettleSpec.up : LobbySettleSpec.down,
                    ),
                  )
                : null,
          ),
        ],
      ),
    );
  }
}

class _GoalCard extends StatelessWidget {
  const _GoalCard({
    required this.challenge,
    required this.collection,
    required this.onUnlock,
  });

  final LobbyChallenge challenge;
  final LobbyCollection collection;
  final VoidCallback? onUnlock;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    final locale = Localizations.maybeLocaleOf(context);
    final ready = collection.isReady(challenge);
    final now = challenge.progress(collection.record);
    final fore = ready ? LobbyProtoStyle.surface : LobbyProtoStyle.ink;
    return Container(
      padding: EdgeInsets.all(m.px(16)),
      decoration: ready
          ? _card(m).copyWith(color: LobbyProtoStyle.primary)
          : _card(m),
      child: Row(
        children: <Widget>[
          ClipOval(
            child: LobbyCharacterFace(
              character: challenge.character,
              diameter: 64,
              gray: !ready,
              opacity: ready ? 1 : .6,
            ),
          ),
          SizedBox(width: m.px(14)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: MosiFitText(
                        challenge.title,
                        alignment: Alignment.centerLeft,
                        style: LobbyProtoStyle.text(
                          m.px(17),
                          weight: FontWeight.w900,
                          color: fore,
                          locale: locale,
                        ),
                      ),
                    ),
                    if (!ready)
                      MosiText(
                        '$now / ${challenge.goal}',
                        style: LobbyProtoStyle.text(
                          m.px(16),
                          weight: FontWeight.w900,
                          color: LobbyProtoStyle.primary,
                        ),
                      ),
                  ],
                ),
                MosiFitText(
                  ready
                      ? GameLocale.select(
                          ko: '새 캐릭터를 열 수 있어요',
                          en: 'You can unlock a new character',
                          zhHans: '可以解锁新角色',
                          zhHant: '可以解鎖新角色',
                        )
                      : challenge.goalText,
                  alignment: Alignment.centerLeft,
                  style: LobbyProtoStyle.text(
                    m.px(15),
                    color: ready ? fore : LobbySettleSpec.label,
                    locale: locale,
                  ),
                ),
                if (!ready) ...<Widget>[
                  SizedBox(height: m.px(6)),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(m.px(5)),
                    child: LinearProgressIndicator(
                      minHeight: m.px(10),
                      value: now / challenge.goal,
                      backgroundColor: LobbySettleSpec.track,
                      color: LobbyProtoStyle.primary,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (ready && onUnlock != null) ...<Widget>[
            SizedBox(width: m.px(10)),
            TextButton(
              onPressed: onUnlock,
              style: TextButton.styleFrom(
                backgroundColor: LobbyProtoStyle.surface,
                foregroundColor: LobbyProtoStyle.primary,
                minimumSize: Size(m.px(84), m.px(48)),
              ),
              child: MosiText(
                GameLocale.select(
                  ko: '열어 보기',
                  en: 'Open',
                  zhHans: '打开',
                  zhHant: '打開',
                ),
                style: LobbyProtoStyle.text(
                  m.px(15),
                  weight: FontWeight.w900,
                  color: LobbyProtoStyle.primary,
                  locale: locale,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// 이기면 깡충깡충 뛰고, 지면 비구름 아래 시무룩한 내 캐릭터입니다.
class _SettleCharacter extends StatefulWidget {
  const _SettleCharacter({
    required this.characterId,
    required this.outcome,
    required this.size,
  });

  final String? characterId;
  final LobbyGameOutcome outcome;
  final double size;

  @override
  State<_SettleCharacter> createState() => _SettleCharacterState();
}

class _SettleCharacterState extends State<_SettleCharacter>
    with SingleTickerProviderStateMixin {
  late final AnimationController _loop = AnimationController(
    vsync: this,
    duration: LobbySettleSpec.move,
  );
  final Stopwatch _since = Stopwatch()..start();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _loop.stop();
    } else if (!_loop.isAnimating) {
      unawaited(_loop.repeat());
    }
  }

  @override
  void dispose() {
    _loop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final character = roomCharacterById(widget.characterId);
    final win = widget.outcome != LobbyGameOutcome.lose;
    final sheet = character.moveAssetPath(win: win);
    final asset = sheet ?? character.floatAssetPath ?? character.assetPath;
    final columns = sheet != null
        ? LobbySettleSpec.moveColumns
        : character.floatAssetPath != null
        ? LobbyFloatSpec.sheetColumns
        : 1;
    final rows = sheet != null
        ? LobbySettleSpec.moveRows
        : character.floatAssetPath != null
        ? LobbyFloatSpec.sheetRows
        : 1;
    return SizedBox.square(
      dimension: widget.size,
      child: AnimatedBuilder(
        animation: _loop,
        builder: (context, _) {
          final t = _loop.value;
          int column = 0, row = 0;
          var lift = 0.0, tilt = 0.0;
          if (sheet != null) {
            final frame = (t * columns * rows).floor().clamp(
              0,
              columns * rows - 1,
            );
            column = frame % columns;
            row = frame ~/ columns;
          } else {
            // 움직임 그림이 없으면 떠다니는 그림으로 뛰거나 고개를 숙입니다.
            final beat = t * 3 % 1;
            column = rows == 1 ? 0 : LobbyFloatSpec.sheetColumns ~/ 2;
            row = rows == 1
                ? 0
                : win
                ? LobbyFloatSpec.rowArmsUp
                : LobbyFloatSpec.rowDown;
            lift = win ? math.sin(beat * math.pi) * .16 : 0;
            tilt = win
                ? math.sin(t * math.pi * 6) * .06
                : math.sin(t * math.pi * 2) * .05;
          }
          return Stack(
            clipBehavior: Clip.none,
            children: <Widget>[
              Positioned(
                left: widget.size * .11,
                top: widget.size * .13,
                child: Container(
                  width: widget.size * LobbySettleSpec.disc / 200,
                  height: widget.size * LobbySettleSpec.disc / 200,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: widget.outcome == LobbyGameOutcome.win
                        ? LobbySettleSpec.winDisc
                        : LobbySettleSpec.loseDisc,
                  ),
                ),
              ),
              if (widget.outcome == LobbyGameOutcome.win)
                Positioned.fill(
                  child: CustomPaint(
                    painter: _ConfettiPainter(
                      _loop.isAnimating ? _since.elapsedMilliseconds / 1000 : 9,
                    ),
                  ),
                ),
              Positioned.fill(
                child: Transform.translate(
                  offset: Offset(0, -lift * widget.size),
                  child: Transform.rotate(
                    angle: tilt,
                    alignment: Alignment.bottomCenter,
                    child: _Cell(
                      asset: asset,
                      column: column,
                      row: row,
                      columns: columns,
                      rows: rows,
                    ),
                  ),
                ),
              ),
              if (sheet == null && !win)
                Positioned.fill(child: CustomPaint(painter: _CloudPainter(t))),
            ],
          );
        },
      ),
    );
  }
}

class _Cell extends StatelessWidget {
  const _Cell({
    required this.asset,
    required this.column,
    required this.row,
    required this.columns,
    required this.rows,
  });

  final String asset;
  final int column;
  final int row;
  final int columns;
  final int rows;

  @override
  Widget build(BuildContext context) => ClipRect(
    child: LayoutBuilder(
      builder: (context, box) => OverflowBox(
        maxWidth: box.maxWidth * columns,
        maxHeight: box.maxHeight * rows,
        alignment: Alignment(
          columns == 1 ? 0 : column / (columns - 1) * 2 - 1,
          rows == 1 ? 0 : row / (rows - 1) * 2 - 1,
        ),
        child: Image.asset(
          asset,
          width: box.maxWidth * columns,
          height: box.maxHeight * rows,
          fit: BoxFit.fill,
          gaplessPlayback: true,
          filterQuality: FilterQuality.medium,
          excludeFromSemantics: true,
        ),
      ),
    ),
  );
}

/// 처음 한 번만 터지는 색종이입니다.
class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.seconds);
  final double seconds;

  @override
  void paint(Canvas canvas, Size size) {
    final p = ((seconds - .45) / 1.3).clamp(0.0, 1.0);
    if (p <= 0 || p >= 1) return;
    final k = size.width / 200;
    final random = math.Random(11);
    for (var i = 0; i < 18; i++) {
      final angle = -math.pi * (i + .5) / 18;
      final reach = (70 + random.nextDouble() * 50) * k;
      final e = Curves.easeOutCubic.transform(p);
      canvas
        ..save()
        ..translate(
          size.width / 2 + math.cos(angle) * reach * e,
          size.height * .52 + math.sin(angle) * reach * e + 60 * k * p * p,
        )
        ..rotate(p * 6 + i)
        ..drawRect(
          Rect.fromCenter(center: Offset.zero, width: 8 * k, height: 12 * k),
          Paint()
            ..color = LobbySettleSpec
                .confetti[i % LobbySettleSpec.confetti.length]
                .withValues(alpha: 1 - p * p),
        )
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => old.seconds != seconds;
}

class _CloudPainter extends CustomPainter {
  _CloudPainter(this.t);
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final k = size.width / 200;
    final x = size.width / 2 + math.sin(t * math.pi * 2) * 4 * k;
    final cloud = Paint()..color = LobbySettleSpec.cloud;
    for (final (dx, dy, r) in const <(double, double, double)>[
      (-20, 4, 13),
      (0, -3, 18),
      (20, 3, 14),
    ]) {
      canvas.drawCircle(Offset(x + dx * k, (22 + dy) * k), r * k, cloud);
    }
    final rain = Paint()
      ..color = LobbySettleSpec.rain
      ..strokeWidth = 3 * k
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 4; i++) {
      final y = (40 + (t * 4 + i * .27) % 1 * 22) * k;
      final dx = (i * 13 - 20) * k;
      canvas.drawLine(Offset(x + dx, y), Offset(x + dx, y + 6 * k), rain);
    }
  }

  @override
  bool shouldRepaint(_CloudPainter old) => old.t != t;
}
