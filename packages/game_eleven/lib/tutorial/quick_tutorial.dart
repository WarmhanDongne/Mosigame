// [quick_tutorial.dart] 는 ELEVEN '1분 요약' 튜토리얼(자동 진행)이다.
//
// 시안 ElevenTutorialQuickProto: 단계마다 [cap]초 동안 태블릿에 딤 + 문구를 띄운 뒤
// 딤을 걷고 게임 보드를 [play] 구간만큼 재생한다. 휴대폰은 단계 길이의 비율([frames])
// 에 맞춰 실제 화면 그림을 바꾸며 부분 딤·문구·화살표·터치로 짚어 준다.
// 쓰는 곳: 로비 상세 '게임 설명 전체 보기', 게임 안 태블릿 룰북 '게임 설명 다시 보기'.
// 끝 화면 문구는 시안대로 '게임 설명 끝'입니다.

part of 'tutorial.dart';

/// 1분 요약 한 단계입니다.
class _QuickStep {
  const _QuickStep({
    required this.cap,
    required this.hold,
    required this.caption,
    required this.frames,
    this.play,
  });

  /// 딤 + 문구를 보이는 시간(초)입니다. 그동안 보드는 [hold]초 장면에 멈춥니다.
  final double cap;
  final double hold;

  /// 문구 뒤에 재생할 보드 구간(초)입니다. 없으면 문구만 보입니다.
  final (double, double)? play;
  final String Function() caption;

  /// (단계 안 비율, 휴대폰 장면)입니다.
  final List<(double, _QuickFrame)> frames;

  double get duration => cap + (play == null ? 0 : play!.$2 - play!.$1);
}

/// 휴대폰 한 장면: 화면 그림과 덧그림입니다.
class _QuickFrame {
  const _QuickFrame(this.shot, this.overlay);

  final _Shot shot;
  final List<Widget> Function() overlay;
}

// 점수 칩(나 4 : 5) 짚기 — 목표·비밀 단계에서 같이 씁니다.
List<Widget> _scoreChip(String text, [String? second]) => [
  const _Spot(rect: Rect.fromLTWH(14, 16, 146, 56)),
  const _Arrow(start: Offset(330, 150), length: 179, angle: -149.9),
  _PhoneText(
    left: 250,
    top: 160,
    width: 560,
    text: second == null ? text : '$text\n$second',
  ),
];

final List<_QuickStep> _quickSteps = [
  // 0 시작
  _QuickStep(
    cap: 2.5,
    hold: 0,
    caption: () => _t(
      'ELEVEN · 1 대 1 숫자 타일 대결',
      'ELEVEN · 1-on-1 number tile duel',
      'ELEVEN · 1 对 1 数字牌对决',
      'ELEVEN · 1 對 1 數字牌對決',
    ),
    frames: [
      (
        0,
        _QuickFrame(
          _Shot.p02,
          () => [
            const Positioned.fill(child: ColoredBox(color: _phoneDim)),
            _PhoneText(
              left: 72,
              top: 128,
              width: 700,
              size: 34,
              align: TextAlign.center,
              text: _t(
                '휴대폰 화면이\n저절로 넘어가며 설명해요',
                'Your phone screen\nwalks you through it',
                '手机画面会\n自动播放讲解',
                '手機畫面會\n自動播放講解',
              ),
            ),
          ],
        ),
      ),
    ],
  ),
  // 1 목표
  _QuickStep(
    cap: 3,
    hold: 25,
    caption: () => _t(
      '**11라운드** 동안 더 많이 이긴 사람이 승리',
      'Win more of the **11 rounds** to win',
      '**11 回合**中赢得更多的人获胜',
      '**11 回合**中贏得更多的人獲勝',
    ),
    frames: [
      (
        0,
        _QuickFrame(
          _Shot.p07,
          () => _scoreChip(
            _t(
              '나 4 : 5 · 지금까지 이긴 라운드',
              'Me 4 : 5 · rounds won so far',
              '我 4 : 5 · 目前赢的回合',
              '我 4 : 5 · 目前贏的回合',
            ),
            _t(
              '11라운드 동안 더 많이 이기면 승리',
              'Win more of 11 rounds to win',
              '11 回合中赢得更多即获胜',
              '11 回合中贏得更多即獲勝',
            ),
          ),
        ),
      ),
    ],
  ),
  // 2 타일
  _QuickStep(
    cap: 3,
    hold: 7.6,
    caption: () => _t(
      '각자 **0–9, 11** · 10은 없어요\n흑 0·2·4·6·8·11 / 백 1·3·5·7·9',
      'Each has **0–9, 11** · no 10\nBlack 0·2·4·6·8·11 / White 1·3·5·7·9',
      '每人 **0–9、11** · 没有 10\n黑 0·2·4·6·8·11 / 白 1·3·5·7·9',
      '每人 **0–9、11** · 沒有 10\n黑 0·2·4·6·8·11 / 白 1·3·5·7·9',
    ),
    frames: [
      (
        0,
        _QuickFrame(
          _Shot.p02,
          () => [
            const _Spot(rect: Rect.fromLTWH(34, 112, 486, 228), radius: 20),
            _PhoneText(
              left: 548,
              top: 120,
              width: 280,
              text: _t('내 타일 11장', 'My 11 tiles', '我的 11 张牌', '我的 11 張牌'),
              sub: _t(
                '흑 0·2·4·6·8·11\n백 1·3·5·7·9\n10은 없어요',
                'Black 0·2·4·6·8·11\nWhite 1·3·5·7·9\nNo 10',
                '黑 0·2·4·6·8·11\n白 1·3·5·7·9\n没有 10',
                '黑 0·2·4·6·8·11\n白 1·3·5·7·9\n沒有 10',
              ),
            ),
          ],
        ),
      ),
    ],
  ),
  // 3 선공 뽑기
  _QuickStep(
    cap: 2,
    hold: 0,
    play: (0, 7.4),
    caption: () => _t(
      '카드 한 장씩 뽑아 큰 숫자가 선공',
      'Each draws a card — higher number goes first',
      '各抽一张牌，数字大的先手',
      '各抽一張牌，數字大的先手',
    ),
    frames: [
      (
        0,
        _QuickFrame(
          _Shot.g1,
          () => [
            const _Spot(rect: Rect.fromLTWH(80, 106, 684, 248), radius: 24),
            _PhoneText(
              left: 40,
              top: 352,
              width: 764,
              size: 28,
              align: TextAlign.center,
              text: _t(
                '태블릿에서 카드를 한 장씩 뽑아요',
                'Draw one card each on the tablet',
                '在平板上各抽一张牌',
                '在平板上各抽一張牌',
              ),
            ),
          ],
        ),
      ),
      (
        .5,
        _QuickFrame(
          _Shot.g4,
          () => [
            const _Spot(rect: Rect.fromLTWH(330, 182, 180, 90)),
            const _Arrow(start: Offset(640, 150), length: 132, angle: 150.5),
            _PhoneText(
              left: 560,
              top: 92,
              width: 270,
              text: _t(
                '7 vs 3\n큰 숫자가 선공',
                '7 vs 3\nHigher goes first',
                '7 vs 3\n数字大的先手',
                '7 vs 3\n數字大的先手',
              ),
            ),
          ],
        ),
      ),
    ],
  ),
  // 4 내기
  _QuickStep(
    cap: 2,
    hold: 7.4,
    play: (7.4, 13.2),
    caption: () => _t(
      '선공이 먼저 카드를 제출하면,\n이어서 후공이 제출해요',
      'The first player submits a tile,\nthen the second player follows',
      '先手先提交，\n后手接着提交',
      '先手先提交，\n後手接著提交',
    ),
    frames: [
      (
        0,
        _QuickFrame(
          _Shot.p02,
          () => [
            const _Spot(rect: Rect.fromLTWH(272, 112, 94, 120)),
            const _Touch(at: Offset(284, 138)),
            _PhoneText(
              left: 40,
              top: 345,
              width: 700,
              size: 28,
              text: _t(
                '① 낼 타일을 눌러 골라요',
                '① Tap a tile to pick it',
                '① 点选要出的牌',
                '① 點選要出的牌',
              ),
            ),
          ],
        ),
      ),
      (
        .33,
        _QuickFrame(
          _Shot.p02,
          () => [
            const _Spot(rect: Rect.fromLTWH(566, 258, 246, 76), radius: 18),
            const _Touch(at: Offset(655, 262)),
            _PhoneText(
              left: 40,
              top: 345,
              width: 520,
              size: 28,
              text: _t(
                '② 선공이 먼저 제출해요',
                '② The first player submits',
                '② 先手先提交',
                '② 先手先提交',
              ),
            ),
          ],
        ),
      ),
      (
        .66,
        _QuickFrame(
          _Shot.p03,
          () => [
            const _Spot(rect: Rect.fromLTWH(566, 262, 246, 70), radius: 18),
            const _Arrow(start: Offset(380, 300), length: 172, angle: -.7),
            _PhoneText(
              left: 30,
              top: 112,
              width: 520,
              text: _t(
                '③ 후공은 선공이 낸 뒤에\n이어서 제출해요',
                '③ The second player submits\nafter the first',
                '③ 后手在先手出牌后\n接着提交',
                '③ 後手在先手出牌後\n接著提交',
              ),
            ),
          ],
        ),
      ),
    ],
  ),
  // 5 판정
  _QuickStep(
    cap: 2.5,
    hold: 13.2,
    play: (13.2, 16.4),
    caption: () => _t(
      '합 10 미만이면 큰 수,\n10 이상이면 작은 수가 이겨요',
      'Sum under 10: higher wins.\nSum 10 or more: lower wins',
      '和小于 10 大数赢，\n和 10 以上小数赢',
      '和小於 10 大數贏，\n和 10 以上小數贏',
    ),
    frames: [
      (
        0,
        _QuickFrame(
          _Shot.g6,
          () => [
            const _Spot(rect: Rect.fromLTWH(80, 106, 684, 248), radius: 24),
            _PhoneText(
              left: 40,
              top: 352,
              width: 764,
              size: 28,
              align: TextAlign.center,
              text: _t(
                '승패와 점수는 태블릿에서 확인해요',
                'Results and scores show on the tablet',
                '胜负和分数在平板上确认',
                '勝負和分數在平板上確認',
              ),
            ),
          ],
        ),
      ),
    ],
  ),
  // 6 다음 선공
  _QuickStep(
    cap: 2,
    hold: 16.4,
    play: (16.4, 19.4),
    caption: () => _t(
      '이긴 사람이 다음 라운드 선공',
      'The winner goes first next round',
      '赢家下一回合先手',
      '贏家下一回合先手',
    ),
    frames: [
      (
        0,
        _QuickFrame(
          _Shot.p03,
          () => [
            const _Spot(rect: Rect.fromLTWH(172, 14, 522, 58)),
            const _Arrow(start: Offset(430, 190), length: 102, angle: -90),
            _PhoneText(
              left: 80,
              top: 200,
              width: 700,
              align: TextAlign.center,
              text: _t(
                '진 사람은 다음 라운드 후공',
                'The loser goes second next round',
                '输家下一回合后手',
                '輸家下一回合後手',
              ),
              sub: _t(
                '이긴 사람이 다음 선공 · 기다리는 동안 미리 골라 둘 수 있어요',
                'You can pick a tile while you wait',
                '等待时可以先选好牌',
                '等待時可以先選好牌',
              ),
            ),
          ],
        ),
      ),
    ],
  ),
  // 7 특수 규칙
  _QuickStep(
    cap: 2.5,
    hold: 19.4,
    play: (19.4, 22.4),
    caption: () => _t(
      '11과 9(합 20)면 **11** 승\n같은 숫자면 **동점** · 둘 다 0점',
      '11 and 9 (sum 20): **11** wins\nSame number: **tie** · no points',
      '11 和 9（和 20）时 **11** 赢\n数字相同为**平局** · 双方 0 分',
      '11 和 9（和 20）時 **11** 贏\n數字相同為**平局** · 雙方 0 分',
    ),
    frames: [
      (
        0,
        _QuickFrame(
          _Shot.g6,
          () => [
            const Positioned.fill(child: ColoredBox(color: _phoneDim)),
            _PhoneText(
              left: 72,
              top: 120,
              width: 700,
              size: 36,
              align: TextAlign.center,
              text: _t(
                '11과 9(합 20)면 **11** 승\n같은 숫자면 **동점** · 둘 다 0점',
                '11 and 9 (sum 20): **11** wins\nSame number: **tie** · 0 points',
                '11 和 9（和 20）时 **11** 赢\n数字相同为**平局** · 双方 0 分',
                '11 和 9（和 20）時 **11** 贏\n數字相同為**平局** · 雙方 0 分',
              ),
            ),
          ],
        ),
      ),
    ],
  ),
  // 8 비밀
  _QuickStep(
    cap: 2.5,
    hold: 22.4,
    play: (22.4, 28.4),
    caption: () => _t(
      '상대 숫자는 끝까지 비밀,\n점수는 휴대폰에서만',
      'Their numbers stay secret,\nscores only on your phone',
      '对手数字始终保密，\n分数只在手机上',
      '對手數字始終保密，\n分數只在手機上',
    ),
    frames: [
      (
        0,
        _QuickFrame(
          _Shot.p07,
          () => _scoreChip(
            _t(
              '점수는 내 휴대폰에서만 보여요',
              'Your score shows only on your phone',
              '分数只显示在自己的手机上',
              '分數只顯示在自己的手機上',
            ),
          ),
        ),
      ),
      (
        .5,
        _QuickFrame(
          _Shot.p04,
          () => [
            const _Spot(rect: Rect.fromLTWH(552, 88, 274, 296), radius: 22),
            _PhoneText(
              left: 30,
              top: 150,
              width: 500,
              text: _t(
                '상대가 낸 숫자는 끝까지 비밀',
                'Their numbers stay secret',
                '对手出的数字始终保密',
                '對手出的數字始終保密',
              ),
              sub: _t(
                '결과만 태블릿에서 알려 줘요',
                'Only the result shows on the tablet',
                '只在平板上显示结果',
                '只在平板上顯示結果',
              ),
            ),
          ],
        ),
      ),
    ],
  ),
];

/// ELEVEN 1분 요약 튜토리얼입니다(자동 진행, 약 50초 + 끝 카운트).
class ElevenQuickTutorial extends GameTutorial {
  const ElevenQuickTutorial();

  @override
  String get gameId => 'eleven';

  @override
  String get backgroundMusicAsset => ElevenSounds.background;

  @override
  String get title => 'ELEVEN';

  @override
  int get stepCount => _quickSteps.length + 1;

  @override
  bool isInfo(int step, int phase) => true;

  @override
  bool get autoPlay => true;

  @override
  bool get phoneLandscape => true;

  @override
  Size get tabletDesignSize => _tabletSize;

  @override
  Size get phoneDesignSize => _phoneSize;

  @override
  Duration autoDuration(int step) => Duration(
    milliseconds: step < _quickSteps.length
        ? (_quickSteps[step].duration * 1000).round()
        : 0,
  );

  /// 모든 단계 길이의 합(초)입니다. 끝 카운트는 빼고 셉니다.
  static double get totalSeconds =>
      _quickSteps.fold(0.0, (sum, step) => sum + step.duration);

  @override
  TutorialEndStyle get autoEndStyle => const TutorialEndStyle(
    ink: _ink,
    cream: _cream,
    accent: _red,
    goBg: _red,
    shade: Color(0xD90E0D0C),
  );

  @override
  Widget buildAutoEndSlogan(BuildContext context) => MosiText(
    _t('게임 설명 끝', 'Game guide complete', '游戏说明结束', '遊戲說明結束'),
    textAlign: TextAlign.center,
    style:
        ElevenNoirText.body(
          64,
          weight: FontWeight.w900,
          color: _cream,
          height: 1.25,
        ).copyWith(
          shadows: const [Shadow(color: _ink, offset: Offset(0, 5))],
        ),
  );

  @override
  Widget buildTabletBackground(BuildContext context) =>
      const ColoredBox(color: _stageInk);

  @override
  Widget buildPhoneBackground(BuildContext context) =>
      const _PhoneEdgeBackground();

  @override
  Widget buildTablet(BuildContext context, TutorialTabletView view) {
    if (view.step >= _quickSteps.length) return const _BoardAt(t: 28.4);
    return _QuickTablet(step: view.step);
  }

  @override
  Widget buildPhone(BuildContext context, TutorialPhoneView view) {
    if (view.step >= _quickSteps.length) return const SizedBox.shrink();
    return _QuickPhone(step: view.step, view: view);
  }
}

/// 단계가 시작된 뒤 흐른 시간(초)을 넘겨주는 시계입니다.
class _StepClock extends StatefulWidget {
  const _StepClock({required this.seconds, required this.builder});

  final double seconds;
  final Widget Function(BuildContext context, double elapsed) builder;

  @override
  State<_StepClock> createState() => _StepClockState();
}

class _StepClockState extends State<_StepClock>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: (widget.seconds * 1000).round()),
  )..forward();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    builder: (context, _) =>
        widget.builder(context, _controller.value * widget.seconds),
  );
}

/// 지금까지 지난 전체 비율(0–1)입니다.
double _quickProgress(int step, double elapsed) {
  var done = elapsed;
  for (var i = 0; i < step; i++) {
    done += _quickSteps[i].duration;
  }
  return (done / ElevenQuickTutorial.totalSeconds).clamp(0.0, 1.0);
}

class _QuickTablet extends StatelessWidget {
  const _QuickTablet({required this.step});

  final int step;

  @override
  Widget build(BuildContext context) {
    final spec = _quickSteps[step];
    return _StepClock(
      seconds: spec.duration,
      builder: (context, e) {
        final play = spec.play;
        final t = e < spec.cap || play == null
            ? spec.hold
            : math.min(play.$2, play.$1 + (e - spec.cap));
        // 문구는 마지막 0.3초 동안 사라집니다.
        final captionOpacity = (spec.cap - e) / .3;
        return Stack(
          fit: StackFit.expand,
          children: [
            _BoardAt(t: t),
            if (e < spec.cap)
              Opacity(
                opacity: captionOpacity.clamp(0.0, 1.0),
                child: Stack(
                  fit: StackFit.expand,
                  children: [_TabletCaption(text: spec.caption(), size: 32)],
                ),
              ),
            Positioned(
              // 위쪽은 상대가 보는 타일 수 자리라 비어 있는 가운데 줄에 둡니다.
              left: 20 / _preview,
              top: 0,
              bottom: 0,
              child: Center(
                child: _StepBadge(
                  text: '${step + 1}/${_quickSteps.length + 1}',
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: 6 / _preview,
              child: _ProgressBar(value: _quickProgress(step, e)),
            ),
          ],
        );
      },
    );
  }
}

class _QuickPhone extends StatelessWidget {
  const _QuickPhone({required this.step, required this.view});

  final int step;
  final TutorialPhoneView view;

  @override
  Widget build(BuildContext context) {
    final spec = _quickSteps[step];
    return _StepClock(
      seconds: spec.duration,
      builder: (context, e) {
        final f = e / spec.duration;
        var frame = spec.frames.first.$2;
        for (final (at, candidate) in spec.frames) {
          if (f >= at) frame = candidate;
        }
        return ClipRect(
          child: Stack(
            fit: StackFit.expand,
            children: [
              // 1분 요약의 휴대폰 장면은 모두 딤(전체·부분)을 얹습니다.
              _ShotImage(frame.shot, dimmed: true),
              ...frame.overlay(),
              Positioned(
                left: 0,
                right: 0,
                top: 0,
                height: 8,
                child: _ProgressBar(value: _quickProgress(step, e)),
              ),
              // 설명 중에 쓰지 않는 '?'·나가기 단추 자리입니다. 아래에 두면 제출
              // 단추와 안내 글을 가립니다.
              Positioned(
                left: 700,
                right: 8,
                top: 13,
                height: 62,
                child: _SkipToggle(on: view.skipOn, onPressed: view.toggleSkip),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// 단계 번호 알약(시안 빨간 바탕)입니다.
class _StepBadge extends StatelessWidget {
  const _StepBadge({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.symmetric(
      horizontal: 16 / _preview,
      vertical: 4 / _preview,
    ),
    decoration: BoxDecoration(
      color: _red,
      borderRadius: BorderRadius.circular(999),
      border: Border.all(color: _ink, width: 3),
    ),
    child: MosiText(
      text,
      style: ElevenNoirText.body(
        20 / _preview,
        weight: FontWeight.w900,
        color: _cream,
      ),
    ),
  );
}

class _ProgressBar extends StatelessWidget {
  const _ProgressBar({required this.value});

  final double value;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: const Color(0xCC3A3734),
    child: Align(
      alignment: Alignment.centerLeft,
      child: FractionallySizedBox(
        widthFactor: value,
        heightFactor: 1,
        child: const ColoredBox(color: _red),
      ),
    ),
  );
}

/// 1분 요약 휴대폰의 '건너뛰기'입니다. 모두 누르면 진행자가 끝냅니다.
class _SkipToggle extends StatelessWidget {
  const _SkipToggle({required this.on, required this.onPressed});

  final bool on;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: onPressed,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: on ? _cream : const Color(0xFF2A2826),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: on ? _ink : ElevenV2Colors.mutedOnDim,
          width: 3,
        ),
        boxShadow: const [BoxShadow(color: Colors.black, offset: Offset(0, 5))],
      ),
      child: MosiFitText(
        on
            ? _t('건너뛰는 중', 'Skipping', '跳过中', '跳過中')
            : _t('건너뛰기', 'Skip', '跳过', '跳過'),
        style: ElevenNoirText.body(
          26,
          weight: FontWeight.w900,
          color: on ? _ink : _cream,
        ),
      ),
    ),
  );
}
