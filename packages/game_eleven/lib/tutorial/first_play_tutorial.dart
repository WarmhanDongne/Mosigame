// [first_play_tutorial.dart] 는 ELEVEN '첫 플레이' 튜토리얼(안내·연습)이다.
//
// 시안 ElevenTutorialFullProto(11단계): 안내 단계는 두 휴대폰 모두 '이해했어요'를
// 눌러야 넘어가고, 연습 단계(선공 뽑기·타일 내기)는 직접 해 봐야 넘어간다.
// 태블릿은 단계마다 게임 보드 구간(pre)을 재생한 뒤 딤 + 문구를 띄운다.
// 연습 숫자는 A 7 · B 3으로 고정(A가 선공)이다. 자리 순서 첫 사람이 A, 둘째가 B다.
//
// 선공 뽑기 연습은 시안처럼 태블릿의 뒤집힌 카드를 눌러 뽑는다. 휴대폰은 안내 화면(G1)만
// 보이고, 태블릿이 [TutorialTabletView.advance]로 다음 장면을 진행한다.
// 타일 내기 연습은 각자 휴대폰의 '제출하기'를 눌러야 넘어간다.
// 확인·건너뛰기·끝(게임 시작/다시 보기) 버튼은 공용 휴대폰 게이트가 그린다.
// 쓰는 곳: 게임 시작 전 자동 진행. (게임 안 룰북 '게임 설명 다시 보기'는 1분 요약을 엽니다.)

part of 'tutorial.dart';

/// 첫 플레이 단계 번호입니다(시안 cfg 순서).
abstract final class _Step {
  static const start = 0;
  static const tiles = 1;
  static const draw = 2;
  static const first = 3;
  static const submit = 4;
  static const colorOnly = 5;
  static const judge = 6;
  static const nextFirst = 7;
  static const timeLimit = 8;
  static const scoreEnd = 9;
  static const end = 10;
}

/// 안내 단계의 보드 구간(pre)과 멈출 장면(hold)입니다. 시안 cfg 그대로입니다.
const _infoBoard = <int, ((double, double)?, double)>{
  _Step.start: (null, 0),
  _Step.tiles: (null, 8.0),
  _Step.first: ((5.6, 7.3), 7.3),
  _Step.colorOnly: (null, 12.9),
  _Step.judge: ((12.9, 16.4), 16.4),
  _Step.nextFirst: ((16.4, 19.4), 19.4),
  _Step.timeLimit: ((8.4, 10.6), 10.6),
  _Step.scoreEnd: ((19.4, 28.4), 28.4),
  _Step.end: (null, 28.4),
};

/// 안내 단계 문구입니다.
String _infoCaption(int step) => switch (step) {
  _Step.start => _t(
    'ELEVEN · 1 대 1 숫자 타일 대결.\n한 판을 따라 하며 배워 볼게요!',
    'ELEVEN · a 1-on-1 number tile duel.\nLet\'s learn by playing a round!',
    'ELEVEN · 1 对 1 数字牌对决。\n跟着玩一局来学习吧！',
    'ELEVEN · 1 對 1 數字牌對決。\n跟著玩一局來學習吧！',
  ),
  _Step.tiles => _t(
    '각자 숫자 타일 11장: **0–9, 11** (10은 없어요)\n흑 **0·2·4·6·8·11** · 백 **1·3·5·7·9**\n한 번 낸 타일은 다시 쓸 수 없어요',
    'Each has 11 number tiles: **0–9, 11** (no 10)\nBlack **0·2·4·6·8·11** · White **1·3·5·7·9**\nA played tile can\'t be used again',
    '每人 11 张数字牌：**0–9、11**（没有 10）\n黑 **0·2·4·6·8·11** · 白 **1·3·5·7·9**\n出过的牌不能再用',
    '每人 11 張數字牌：**0–9、11**（沒有 10）\n黑 **0·2·4·6·8·11** · 白 **1·3·5·7·9**\n出過的牌不能再用',
  ),
  _Step.first => _t(
    '더 큰 숫자를 뽑은 사람이 1라운드 선공.\n같은 숫자는 나오지 않아요',
    'Whoever draws the higher number goes first in round 1.\nThere are no ties',
    '抽到较大数字的人第 1 回合先手。\n不会抽到相同数字',
    '抽到較大數字的人第 1 回合先手。\n不會抽到相同數字',
  ),
  _Step.colorOnly => _t(
    '상대가 낸 타일은 색만 보여요.\n숫자는 끝까지 공개되지 않아요',
    'You only see the color of their tile.\nNumbers are never revealed',
    '对手出的牌只显示颜色。\n数字始终不公开',
    '對手出的牌只顯示顏色。\n數字始終不公開',
  ),
  _Step.judge => _t(
    '두 숫자의 **합이 10보다 작으면 큰 수**가,\n**10 이상이면 작은 수**가 이겨요\n합이 20(11과 9)이면 **11**이 이겨요\n같은 숫자면 **동점** · 둘 다 0점',
    'If the **sum is under 10, higher wins**;\nif **10 or more, lower wins**\nSum 20 (11 and 9): **11** wins\nSame number: **tie** · no points',
    '两数之**和小于 10 时大数**赢，\n**10 以上时小数**赢\n和为 20（11 和 9）时 **11** 赢\n数字相同为**平局** · 双方 0 分',
    '兩數之**和小於 10 時大數**贏，\n**10 以上時小數**贏\n和為 20（11 和 9）時 **11** 贏\n數字相同為**平局** · 雙方 0 分',
  ),
  _Step.nextFirst => _t(
    '이긴 사람이 다음 라운드 선공.\n동점이면 선공 그대로',
    'The winner goes first next round.\nOn a tie, the first player stays',
    '赢家下一回合先手。\n平局时先手不变',
    '贏家下一回合先手。\n平局時先手不變',
  ),
  _Step.timeLimit => _t(
    '제한 시간은 각자 60초.\n지나면 남은 타일 중 하나가 무작위로 제출돼요',
    'Each turn has 60 seconds.\nAfter that, a random remaining tile is submitted',
    '每人限时 60 秒。\n超时会随机提交一张剩余的牌',
    '每人限時 60 秒。\n超時會隨機提交一張剩餘的牌',
  ),
  _Step.scoreEnd => _t(
    '점수는 **각자 휴대폰**에서만 보여요\n점수 차가 남은 라운드보다 커지면 **바로 끝**\n11라운드 뒤 점수가 같으면 **무승부**',
    'Scores show only on **your own phone**\nIf the lead exceeds the rounds left, it **ends early**\nTied after 11 rounds: **draw**',
    '分数只在**各自手机**上显示\n分差大于剩余回合时**立即结束**\n11 回合后同分为**平局**',
    '分數只在**各自手機**上顯示\n分差大於剩餘回合時**立即結束**\n11 回合後同分為**平局**',
  ),
  _ => _t(
    '튜토리얼 완료!\n게임을 시작할까요?',
    'Tutorial complete!\nReady to play?',
    '教程完成！\n开始游戏吗？',
    '教學完成！\n開始遊戲嗎？',
  ),
};

/// 안내 단계마다 두 휴대폰에 보일 화면입니다(시안 순서).
const _infoShot = <int, _Shot>{
  _Step.start: _Shot.p01,
  _Step.tiles: _Shot.p02,
  _Step.first: _Shot.g4,
  _Step.colorOnly: _Shot.p05,
  _Step.judge: _Shot.g6,
  _Step.nextFirst: _Shot.p03,
  _Step.timeLimit: _Shot.p06,
  _Step.scoreEnd: _Shot.p07,
  _Step.end: _Shot.p01,
};

/// 선공 뽑기 연습에서 A·B가 누를 카드 가운데 자리(보드 좌표)입니다.
const _drawCards = [Offset(795, 341), Offset(861, 493)];

/// ELEVEN 첫 플레이 튜토리얼입니다(안내 9 · 연습 2 · 끝).
class ElevenFirstPlayTutorial extends GameTutorial {
  const ElevenFirstPlayTutorial();

  @override
  String get gameId => 'eleven';

  /// 1분 요약(`eleven`)과 완료 기록·방 세션을 나눕니다.
  @override
  String get progressId => 'eleven_first_play';

  @override
  String get backgroundMusicAsset => ElevenSounds.background;

  @override
  String get title => 'ELEVEN';

  @override
  int get stepCount => _Step.end + 1;

  @override
  int phaseCount(int step) =>
      step == _Step.draw || step == _Step.submit ? 2 : 1;

  @override
  bool isInfo(int step, int phase) =>
      step != _Step.draw && step != _Step.submit;

  @override
  bool get phoneLandscape => true;

  @override
  Size get tabletDesignSize => _tabletSize;

  @override
  Size get phoneDesignSize => _phoneSize;

  @override
  Widget buildTabletBackground(BuildContext context) =>
      const ColoredBox(color: _stageInk);

  @override
  Widget buildPhoneBackground(BuildContext context) =>
      const _PhoneEdgeBackground();

  @override
  Widget buildTablet(BuildContext context, TutorialTabletView view) {
    String nameOf(int index) {
      final players = view.players;
      final name = index < players.length ? players[index].nickname : '';
      return name.isEmpty ? (index == 0 ? 'A' : 'B') : name;
    }

    bool doneOf(int index) =>
        index < view.players.length && view.isDone(view.players[index].uid);

    switch (view.step) {
      case _Step.draw:
        return _DrawPractice(
          phase: view.phase.clamp(0, 1),
          names: [nameOf(0), nameOf(1)],
          advance: view.advance,
        );
      case _Step.submit:
        final actor = view.phase.clamp(0, 1);
        final submitted = doneOf(actor);
        final (from, to) = actor == 0
            ? (submitted ? (9.8, 11.5) : (7.4, 8.4))
            : (submitted ? (12.3, 12.9) : (11.5, 11.5));
        return Stack(
          fit: StackFit.expand,
          children: [
            _Board(from: from, to: to),
            if (!submitted)
              _TabletBanner(
                area: _TabletBanner.submitArea,
                text: actor == 0
                    ? _t(
                        '선공 **${nameOf(0)}**가 먼저 · 휴대폰에서 **제출하기**를 눌러 보세요',
                        'First player **${nameOf(0)}** goes first · tap **Submit** on your phone',
                        '先手 **${nameOf(0)}** 先出 · 在手机上点**提交**',
                        '先手 **${nameOf(0)}** 先出 · 在手機上點**提交**',
                      )
                    : _t(
                        '이제 후공 **${nameOf(1)}** 차례 · 휴대폰에서 **제출하기**',
                        'Now second player **${nameOf(1)}** · tap **Submit**',
                        '现在轮到后手 **${nameOf(1)}** · 在手机上点**提交**',
                        '現在輪到後手 **${nameOf(1)}** · 在手機上點**提交**',
                      ),
              ),
          ],
        );
      default:
        final (pre, hold) = _infoBoard[view.step] ?? (null, 28.4);
        final wait = pre == null ? 0.0 : pre.$2 - pre.$1;
        return Stack(
          fit: StackFit.expand,
          children: [
            _Board(from: pre?.$1 ?? hold, to: pre?.$2 ?? hold),
            // 끝 화면은 공용 끝 창이 덮으므로 문구를 띄우지 않습니다.
            if (view.step < _Step.end)
              _TabletCaption(
                text: _infoCaption(view.step),
                delay: Duration(milliseconds: (wait * 1000).round()),
              ),
          ],
        );
    }
  }

  @override
  Widget buildPhone(BuildContext context, TutorialPhoneView view) {
    final me = view.myIndex.clamp(0, 1);
    switch (view.step) {
      case _Step.draw:
        // 뽑기는 태블릿에서 합니다. 휴대폰은 안내 화면만 보여 줍니다.
        return const _ShotImage(_Shot.g1);
      case _Step.submit:
        final actor = view.phase.clamp(0, 1);
        if (me != actor) {
          // A는 낸 뒤(P04), B는 선공을 기다리며 잠긴 제출(P03)을 봅니다.
          return _Waiting(
            view: view,
            shot: me == 0 ? _Shot.p04 : _Shot.p03,
            text: _t('상대 차례를 기다려요', 'Waiting for the opponent', '等待对手', '等待對手'),
          );
        }
        if (view.done) {
          return _ShotImage(me == 0 ? _Shot.p04 : _Shot.g6);
        }
        return _Practice(
          shot: me == 0 ? _Shot.p02 : _Shot.p05,
          spot: const Rect.fromLTWH(566, 258, 246, 76),
          spotRadius: 18,
          touch: const Offset(655, 262),
          text: _t('제출하기를 눌러 보세요', 'Tap Submit', '点提交', '點提交'),
          onTap: () => view.complete('submit'),
        );
      default:
        return _ShotImage(_infoShot[view.step] ?? _Shot.p01);
    }
  }
}

/// 선공 뽑기 연습입니다. 차례인 사람이 태블릿의 뒤집힌 카드를 눌러 뽑습니다.
///
/// 누르면 보드가 뽑기 구간을 재생하고(A 2.6→3.9초, B 3.9→5.6초), 재생이 끝나면
/// [advance]로 다음 장면(B 차례 → 다음 단계)으로 넘깁니다.
class _DrawPractice extends StatefulWidget {
  const _DrawPractice({
    required this.phase,
    required this.names,
    required this.advance,
  });

  /// 0이면 A 차례, 1이면 B 차례입니다.
  final int phase;
  final List<String> names;
  final VoidCallback? advance;

  @override
  State<_DrawPractice> createState() => _DrawPracticeState();
}

class _DrawPracticeState extends State<_DrawPractice> {
  bool _drawn = false;
  Timer? _next;

  @override
  void didUpdateWidget(_DrawPractice oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.phase != widget.phase) {
      _next?.cancel();
      _drawn = false;
    }
  }

  @override
  void dispose() {
    _next?.cancel();
    super.dispose();
  }

  void _draw() {
    if (_drawn) return;
    setState(() => _drawn = true);
    final seconds = widget.phase == 0 ? 3.9 - 2.6 : 5.6 - 3.9;
    _next = Timer(
      Duration(milliseconds: (seconds * 1000).round() + 300),
      () => widget.advance?.call(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final a = widget.phase == 0;
    final (from, to) = a
        ? (_drawn ? (2.6, 3.9) : (0.0, 2.6))
        : (_drawn ? (3.9, 5.6) : (3.9, 3.9));
    final name = widget.names[widget.phase];
    return Stack(
      fit: StackFit.expand,
      children: [
        _Board(from: from, to: to),
        if (!_drawn) ...[
          _TabletBanner(
            area: _TabletBanner.drawArea,
            text: a
                ? _t(
                    '**$name** 차례 · 뒤집힌 카드 중 한 장을 눌러 보세요',
                    '**$name**\'s turn · tap one of the face-down cards',
                    '轮到 **$name** · 点一张背面朝上的牌',
                    '輪到 **$name** · 點一張背面朝上的牌',
                  )
                : _t(
                    '**$name** 차례예요 · 한 장을 눌러 보세요',
                    '**$name**\'s turn · tap a card',
                    '轮到 **$name** · 点一张牌',
                    '輪到 **$name** · 點一張牌',
                  ),
          ),
          _BoardTouch(card: _drawCards[widget.phase], onTap: _draw),
        ],
      ],
    );
  }
}

/// 태블릿 보드 위 카드 자리에 누름 표시를 띄우고, 그 카드를 누를 수 있게 합니다.
class _BoardTouch extends StatelessWidget {
  const _BoardTouch({required this.card, required this.onTap});

  /// 카드 가운데(보드 좌표)입니다.
  final Offset card;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    const size = 68 / _preview;
    // 시안 버튼 78×103(미리보기) → 보드 좌표. 카드(94×126)를 넉넉히 덮습니다.
    const hit = Size(78 / _preview, 103 / _preview);
    return Positioned.fill(
      child: Center(
        child: FittedBox(
          child: SizedBox.fromSize(
            size: _tabletSize,
            child: Stack(
              children: [
                _Touch(at: card - const Offset(size / 2, size / 2), size: size),
                Positioned(
                  left: card.dx - hit.width / 2,
                  top: card.dy - hit.height / 2,
                  width: hit.width,
                  height: hit.height,
                  // 이 장면에서 누를 것은 이 카드뿐이라 리모컨도 처음부터 골라 둡니다.
                  child: MosiFocusable(
                    autofocus: true,
                    onPressed: onTap,
                    child: GestureDetector(
                      key: const ValueKey('eleven-tutorial-draw-card'),
                      behavior: HitTestBehavior.opaque,
                      onTap: onTap,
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

/// 연습 차례인 휴대폰: 짚은 곳을 눌러야 넘어갑니다.
class _Practice extends StatelessWidget {
  const _Practice({
    required this.shot,
    required this.spot,
    required this.touch,
    required this.text,
    required this.onTap,
    this.spotRadius = 16,
  });

  final _Shot shot;
  final Rect spot;
  final double spotRadius;
  final Offset touch;
  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      _ShotImage(shot, dimmed: true),
      _Spot(rect: spot, radius: spotRadius),
      _Touch(at: touch),
      _PhoneText(left: 40, top: 345, width: 520, size: 28, text: text),
      Positioned.fromRect(
        rect: spot,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: const SizedBox.expand(),
        ),
      ),
    ],
  );
}

/// 차례가 아닌 휴대폰: 바로 '마침'을 알려 차례인 사람만 기다리게 합니다.
class _Waiting extends StatefulWidget {
  const _Waiting({required this.view, required this.shot, required this.text});

  final TutorialPhoneView view;
  final _Shot shot;
  final String text;

  @override
  State<_Waiting> createState() => _WaitingState();
}

class _WaitingState extends State<_Waiting> {
  @override
  void initState() {
    super.initState();
    _report();
  }

  @override
  void didUpdateWidget(_Waiting oldWidget) {
    super.didUpdateWidget(oldWidget);
    _report();
  }

  void _report() {
    if (widget.view.done) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !widget.view.done) widget.view.complete('wait');
    });
  }

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      _ShotImage(widget.shot),
      _PhoneChip(text: widget.text),
    ],
  );
}
