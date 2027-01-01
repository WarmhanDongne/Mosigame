import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:game_kit/mosi_ui/mosi_pressable.dart';
import 'package:game_kit/mosi_ui/mosi_text.dart';
import 'package:game_kit/phone/widgets/show_canvas.dart';
import 'package:game_mafia/game_copy.dart';
import 'package:game_mafia/game_theme.dart';
import 'package:game_mafia/shared/data/trivia.dart';

/// 앱을 켠 동안의 퀴즈 기록입니다. 게임에는 영향을 주지 않습니다.
class MafiaQuizBag {
  final _random = math.Random();
  List<Trivia> _left = [];
  int best = 0;

  /// 한 바퀴를 다 돌기 전에는 같은 문제가 나오지 않습니다.
  (Trivia, List<String>) next() {
    if (_left.isEmpty) _left = [...mafiaTrivia]..shuffle(_random);
    final trivia = _left.removeLast();
    return (trivia, [...trivia.$2]..shuffle(_random));
  }
}

/// 밤에 할 일을 마친 사람이 푸는 잡학 퀴즈입니다. 소리와 진동은 내지 않습니다.
class MafiaQuizView extends StatefulWidget {
  const MafiaQuizView({super.key, required this.bag});
  final MafiaQuizBag bag;

  @override
  State<MafiaQuizView> createState() => _MafiaQuizViewState();
}

class _MafiaQuizViewState extends State<MafiaQuizView> {
  static const _story = Duration(milliseconds: 2300);

  late (Trivia, List<String>) _now = widget.bag.next();
  String? _picked;
  int _score = 0;
  int _index = 0;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _pick(String answer) {
    if (_picked != null) return;
    setState(() {
      _picked = answer;
      if (answer == _now.$1.$2.first) {
        _score++;
        widget.bag.best = math.max(widget.bag.best, _score);
      }
    });
    _timer = Timer(_story, _next);
  }

  /// 답을 본 뒤 화면을 누르면 기다리지 않고 다음 문제로 넘어갑니다.
  void _next() {
    if (_picked == null || !mounted) return;
    _timer?.cancel();
    setState(() {
      _now = widget.bag.next();
      _picked = null;
      _index++;
    });
  }

  @override
  Widget build(BuildContext context) {
    final (trivia, answers) = _now;
    final told = _picked != null;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _next,
      child: Stack(
        children: [
          Positioned(
            left: 0,
            right: 0,
            top: 92,
            child: MosiText(
              MafiaCopy.quiz,
              textAlign: TextAlign.center,
              style: MafiaStyle.brush(54, MafiaColors.citizenText),
            ),
          ),
          Positioned(
            left: 20,
            right: 20,
            top: 164,
            height: 148,
            child: ShowPhoneAppear(
              key: ValueKey(_index),
              child: Transform.rotate(
                angle: -.0175,
                child: Container(
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 22,
                    vertical: 10,
                  ),
                  decoration: const BoxDecoration(
                    color: Color(0xFFE6D7AC),
                    boxShadow: [
                      BoxShadow(
                        color: MafiaColors.propShadow,
                        offset: Offset(0, 12),
                        blurRadius: 22,
                      ),
                    ],
                  ),
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    child: MosiBalancedText(
                      told ? trivia.$3 : trivia.$1,
                      key: ValueKey(told),
                      textAlign: TextAlign.center,
                      maxLines: 3,
                      style: MafiaStyle.text(
                        told ? 21 : 26,
                        const Color(0xFF2B2010),
                        height: 1.42,
                        spacing: -.6,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            left: 20,
            right: 20,
            top: 338,
            // 화면이 낮으면 답 줄을 함께 낮춰 점수판에 가려지지 않게 합니다.
            bottom: 26 + 66 + 12,
            child: Column(
              children: [
                for (final (i, answer) in answers.indexed) ...[
                  if (i > 0) const SizedBox(height: 12),
                  Flexible(child: _answer(answer, answer == trivia.$2.first)),
                ],
              ],
            ),
          ),
          Positioned(
            left: 20,
            right: 20,
            bottom: 26,
            height: 66,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 22),
              decoration: BoxDecoration(
                color: const Color(0xDB140D04),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: MafiaColors.brass, width: 2),
              ),
              child: Row(
                children: [
                  MosiText(
                    MafiaCopy.quizScore,
                    style: MafiaStyle.text(
                      17,
                      const Color(0xFFF3E6C4),
                      weight: FontWeight.w700,
                    ),
                  ),
                  const Spacer(),
                  MosiText(
                    MafiaCopy.best(widget.bag.best),
                    style: MafiaStyle.text(
                      15,
                      const Color(0xFFCDBB90),
                      weight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(width: 12),
                  MosiText(
                    '$_score',
                    style: MafiaStyle.text(34, const Color(0xFFFFD66B)),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _answer(String text, bool right) {
    final told = _picked != null;
    final good = told && right, bad = told && !right && text == _picked;
    return MosiPressable(
      onPressed: told ? null : () => _pick(text),
      semanticLabel: text,
      builder: (_, pressed) => AnimatedOpacity(
        opacity: told && !good && !bad ? .45 : 1,
        duration: const Duration(milliseconds: 150),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          height: 78,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          transform: Matrix4.translationValues(0, pressed ? 2 : 0, 0),
          decoration: BoxDecoration(
            color: good
                ? const Color(0xFF1C7F4E)
                : bad
                ? MafiaColors.red
                : const Color(0xFF2A2112),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: good
                  ? const Color(0xFF5FD79A)
                  : bad
                  ? const Color(0xFFFF8A7A)
                  : const Color(0xFF8F7640),
              width: 2,
            ),
          ),
          child: Row(
            children: [
              const SizedBox(width: 30),
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: MosiText(
                    text,
                    style: MafiaStyle.text(
                      22,
                      good || bad ? Colors.white : MafiaColors.citizenText,
                      spacing: -.4,
                    ),
                  ),
                ),
              ),
              SizedBox(
                width: 30,
                child: good || bad
                    ? Icon(
                        good ? Icons.check_rounded : Icons.close_rounded,
                        color: Colors.white,
                        size: 30,
                      )
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
