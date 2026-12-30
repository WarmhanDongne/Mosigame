import 'package:flutter/material.dart';
import 'package:game_heavy_thirteen/game_copy.dart';
import 'package:game_heavy_thirteen/game_sounds.dart';
import 'package:game_heavy_thirteen/game_theme.dart';
import 'package:game_heavy_thirteen/phone/widgets/action_button.dart';
import 'package:game_heavy_thirteen/shared/models/game_state.dart';
import 'package:game_heavy_thirteen/shared/widgets/piece_view.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:game_kit/mosi_ui/mosi_pressable.dart';
import 'package:game_kit/mosi_ui/mosi_text.dart';
import 'package:game_kit/sound/sound_effects.dart';

/// 돌 하나와 칩 하나를 고르는 화면입니다.
class HeavyPickView extends StatelessWidget {
  const HeavyPickView({
    super.key,
    required this.hand,
    required this.view,
    required this.stone,
    required this.chip,
    required this.busy,
    required this.onStone,
    required this.onChip,
    required this.onSubmit,
  });

  final HeavyHand hand;
  final HeavyView view;
  final int? stone;
  final HeavyChip? chip;
  final bool busy;
  final ValueChanged<int> onStone;
  final ValueChanged<HeavyChip> onChip;
  final VoidCallback onSubmit;

  String get _hint {
    final porter = chip?.porter, stone = this.stone;
    if (chip == HeavyChip.rainbow) return HeavyCopy.rainbowHint;
    if (porter == null || stone == null) return HeavyCopy.heavyHint;
    return HeavyCopy.now(
      HeavyCopy.after(
        view.sumOf(porter) + stone,
        view.loads[porter.index].length,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final stone = this.stone, chip = this.chip;
    final ready = stone != null && chip != null;
    Widget row(Iterable<int> stones) => Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (final weight in stones)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: _stone(context, weight),
          ),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 18),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: MosiText(
            HeavyCopy.pickTitle,
            style: MosiFonts.sans(
              size: 26,
              weight: FontWeight.w900,
              color: HeavyColors.cream,
              height: 1.3,
            ),
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            for (final value in HeavyChip.values) ...[
              if (value.index > 0) const SizedBox(width: 8),
              Expanded(child: _chip(context, value)),
            ],
          ],
        ),
        const SizedBox(height: 12),
        row(const [0, 1, 2, 3]),
        const SizedBox(height: 8),
        row(const [4, 5, 6]),
        const Spacer(),
        SizedBox(
          height: 24,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: MosiText(
              _hint,
              style: MosiFonts.sans(
                size: 16,
                weight: FontWeight.w700,
                color: HeavyColors.cream,
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        HeavyActionButton(
          label: ready
              ? HeavyCopy.submit(HeavyPick(stone, chip))
              : HeavyCopy.choose,
          onPressed: ready && !busy ? onSubmit : null,
        ),
      ],
    );
  }

  Widget _tile({
    required bool on,
    required bool has,
    required String label,
    required VoidCallback onPressed,
    required double height,
    required Widget child,
    double? width,
    bool lifts = false,
  }) => MosiPressable(
    onPressed: has ? onPressed : null,
    semanticLabel: label,
    builder: (_, pressed) => AnimatedOpacity(
      opacity: has ? 1 : .22,
      duration: const Duration(milliseconds: 200),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: width,
        height: height,
        alignment: Alignment.center,
        transform: Matrix4.translationValues(
          0,
          (on && lifts ? -5 : 0) + (pressed ? 2 : 0),
          0,
        ),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: on ? .2 : .08),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: on ? HeavyColors.gold : Colors.transparent,
            width: 3,
          ),
        ),
        child: child,
      ),
    ),
  );

  Widget _chip(BuildContext context, HeavyChip value) {
    final left = hand.left(value), name = HeavyCopy.chip(value);
    return _tile(
      on: chip == value,
      has: left > 0,
      height: 98,
      label: '$name $left',
      onPressed: () {
        SoundEffects.play(context, HeavySounds.chip);
        onChip(value);
      },
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          HeavyChipView(value, size: 44),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: MosiText(
              '$name $left',
              style: MosiFonts.sans(
                size: 15,
                weight: FontWeight.w700,
                color: HeavyColors.cream,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _stone(BuildContext context, int weight) {
    final has = hand.stones.contains(weight);
    return _tile(
      on: stone == weight,
      has: has,
      width: 79,
      height: 88,
      lifts: true,
      label: has ? '$weight' : '$weight, ${HeavyCopy.used}',
      onPressed: () {
        SoundEffects.play(context, HeavySounds.pick);
        onStone(weight);
      },
      child: HeavyStoneView(weight, size: 74),
    );
  }
}
