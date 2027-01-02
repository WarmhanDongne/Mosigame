import 'package:flutter/material.dart';
import 'package:game_kit/mosi_ui/mosi_pressable.dart';
import 'package:game_kit/mosi_ui/mosi_text.dart';
import 'package:project00/platform/home/newgui/common/lobby_brand.dart';
import 'package:project00/platform/home/newgui/common/lobby_canvas.dart';
import 'package:project00/platform/home/newgui/common/lobby_strings.dart';
import 'package:project00/platform/theme/lobby_prototype_style.dart';

/// 게스트 로그인을 기다리는 첫 화면입니다.
class PhoneBootStep extends StatelessWidget {
  const PhoneBootStep({super.key});

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    final locale = Localizations.maybeLocaleOf(context);
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          LobbyBrandMark(height: 52, label: PhoneLobbyText.logoAlt),
          SizedBox(height: m.px(28)),
          const PhoneLoadingDots(size: 9),
          SizedBox(height: m.px(12)),
          MosiText(
            PhoneLobbyText.boot,
            style: LobbyProtoStyle.text(
              m.px(15),
              color: LobbyProtoStyle.textMuted,
              locale: locale,
            ),
          ),
        ],
      ),
    );
  }
}

/// 점 세 개가 번갈아 밝아지는 표시입니다.
class PhoneLoadingDots extends StatefulWidget {
  const PhoneLoadingDots({super.key, this.size = 8});

  final double size;

  @override
  State<PhoneLoadingDots> createState() => _PhoneLoadingDotsState();
}

class _PhoneLoadingDotsState extends State<PhoneLoadingDots>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) => Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          for (var i = 0; i < 3; i++) ...<Widget>[
            if (i > 0) SizedBox(width: m.px(7)),
            Opacity(
              opacity: _opacity(i),
              child: Container(
                width: m.px(widget.size),
                height: m.px(widget.size),
                decoration: BoxDecoration(
                  color: LobbyProtoStyle.primary,
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  double _opacity(int index) {
    final shifted = (_controller.value - index * .17) % 1;
    final wave = shifted < .5 ? shifted * 2 : (1 - shifted) * 2;
    return .25 + wave * .75;
  }
}

/// 휴대폰의 큰 보라 버튼입니다.
class PhonePrimaryButton extends StatelessWidget {
  const PhonePrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.height = 58,
    this.radius = 18,
    this.fontSize = 17,
    this.busy = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final double height;
  final double radius;
  final double fontSize;

  /// 답을 기다리는 중인지입니다. 색을 유지한 채 도는 표시를 붙이고 누름을 막습니다.
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    final onPressed = busy ? null : this.onPressed;
    final enabled = busy || onPressed != null;
    return MosiPressable(
      onPressed: onPressed,
      haptic: true,
      builder: (context, pressed) => AnimatedScale(
        scale: pressed ? .98 : 1,
        duration: MosiPressable.pressDuration,
        curve: MosiPressable.curve,
        child: Container(
          width: double.infinity,
          height: m.px(height),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: enabled
                ? LobbyProtoStyle.primary
                : LobbyProtoStyle.primaryA(.35),
            borderRadius: BorderRadius.circular(m.px(radius)),
            boxShadow: enabled
                ? LobbyProtoStyle.primaryShadow(m.scale)
                : const <BoxShadow>[],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (busy) ...<Widget>[
                LobbyBusyMark(size: 18, color: LobbyProtoStyle.surface),
                SizedBox(width: m.px(10)),
              ],
              Flexible(
                child: MosiText(
                  label,
                  textAlign: TextAlign.center,
                  style: LobbyProtoStyle.text(
                    m.px(fontSize),
                    weight: FontWeight.w700,
                    color: LobbyProtoStyle.surface,
                    locale: Localizations.maybeLocaleOf(context),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 버튼 안에서 답을 기다릴 때 도는 동그라미입니다.
class LobbyBusyMark extends StatelessWidget {
  const LobbyBusyMark({super.key, required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    return SizedBox.square(
      dimension: m.px(size),
      child: CircularProgressIndicator(
        strokeWidth: m.px(2.5),
        color: color,
        backgroundColor: color.withValues(alpha: .3),
      ),
    );
  }
}
