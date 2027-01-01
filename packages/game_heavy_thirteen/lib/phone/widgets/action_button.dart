import 'package:flutter/material.dart';
import 'package:game_heavy_thirteen/game_theme.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:game_kit/mosi_ui/mosi_pressable.dart';
import 'package:game_kit/mosi_ui/mosi_text.dart';

/// 화면 맨 아래의 큰 버튼입니다. [onPressed]가 null이면 흐리게 보입니다.
class HeavyActionButton extends StatelessWidget {
  const HeavyActionButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.color = HeavyColors.gold,
    this.textColor = HeavyColors.ink,
    this.hint,
    this.outlined = false,
  });

  final String label;

  /// 이름 옆에 작게 붙는 설명입니다.
  final String? hint;
  final Color color;
  final Color textColor;
  final bool outlined;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final on = onPressed != null;
    final ink = outlined
        ? HeavyColors.cream
        : on
        ? textColor
        : HeavyColors.cream.withValues(alpha: .75);
    return MosiPressable(
      onPressed: onPressed,
      semanticLabel: hint == null ? label : '$label, $hint',
      builder: (_, pressed) => AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        height: 64,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        alignment: Alignment.center,
        transform: Matrix4.translationValues(0, pressed ? 2 : 0, 0),
        decoration: BoxDecoration(
          color: outlined
              ? Colors.transparent
              : on
              ? color
              : Colors.white.withValues(alpha: .12),
          borderRadius: BorderRadius.circular(20),
          border: outlined
              ? Border.all(
                  color: HeavyColors.cream.withValues(alpha: .45),
                  width: 2,
                )
              : null,
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: MosiText.rich(
            TextSpan(
              text: label,
              children: [
                if (hint case final hint?)
                  TextSpan(
                    text: '  $hint',
                    style: MosiFonts.sans(
                      size: 15,
                      weight: FontWeight.w500,
                      color: ink,
                    ),
                  ),
              ],
            ),
            maxLines: 1,
            style: MosiFonts.sans(
              size: 19,
              weight: FontWeight.w900,
              color: ink,
            ),
          ),
        ),
      ),
    );
  }
}
