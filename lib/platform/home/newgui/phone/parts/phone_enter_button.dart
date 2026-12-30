import 'package:flutter/material.dart';
import 'package:game_kit/mosi_ui/mosi_pressable.dart';
import 'package:game_kit/mosi_ui/mosi_text.dart';
import 'package:project00/platform/home/newgui/common/lobby_canvas.dart';
import 'package:project00/platform/home/newgui/common/lobby_strings.dart';
import 'package:project00/platform/theme/lobby_enter_button_tokens.dart';
import 'package:project00/platform/theme/lobby_prototype_style.dart';

/// 방 코드로 입장하는 일이 지금 어디까지 왔는지입니다.
enum PhoneEnterStatus {
  /// 아직 누르지 않았습니다. 글자 수에 따라 '더 입력'이나 '입장하기'입니다.
  idle,

  /// 이전 방을 확인하는 중이라 아직 누를 수 없습니다.
  preparing,

  /// 코드로 방을 찾는 중입니다.
  finding,

  /// 방을 찾아 들어가는 중입니다.
  joining,

  /// 들어가지 못했습니다.
  error,

  /// 들어갔습니다. 곧 대기 화면으로 넘어갑니다.
  success;

  bool get busy => this == preparing || this == finding || this == joining;
}

/// 상태마다 색·글자·표시가 바뀌는 '입장하기' 버튼입니다.
///
/// 누를 수 없는 상태에서 누르면 흔들리기만 하고 [onEnter]를 부르지 않습니다.
class PhoneEnterButton extends StatefulWidget {
  const PhoneEnterButton({
    super.key,
    required this.status,
    required this.typed,
    required this.length,
    required this.onEnter,
    this.checkCode = false,
  });

  final PhoneEnterStatus status;

  /// 지금까지 넣은 글자 수와 전체 글자 수입니다.
  final int typed;
  final int length;
  final VoidCallback onEnter;

  /// 코드가 틀려서 실패했는지입니다. 실패 글자를 고릅니다.
  final bool checkCode;

  @override
  State<PhoneEnterButton> createState() => _PhoneEnterButtonState();
}

enum _Look { typing, ready, progress, error, success }

class _PhoneEnterButtonState extends State<PhoneEnterButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _shake = AnimationController(
    vsync: this,
    duration: LobbyEnterButtonSpec.shakeDuration,
  );
  static final Animatable<double> _offsets =
      TweenSequence<double>(<TweenSequenceItem<double>>[
        for (var i = 1; i < LobbyEnterButtonSpec.shakeOffsets.length; i++)
          TweenSequenceItem<double>(
            tween: Tween<double>(
              begin: LobbyEnterButtonSpec.shakeOffsets[i - 1],
              end: LobbyEnterButtonSpec.shakeOffsets[i],
            ),
            weight: 1,
          ),
      ]);

  _Look get _look => switch (widget.status) {
    PhoneEnterStatus.error => _Look.error,
    PhoneEnterStatus.success => _Look.success,
    PhoneEnterStatus.finding || PhoneEnterStatus.joining => _Look.progress,
    _ when widget.typed < widget.length => _Look.typing,
    PhoneEnterStatus.preparing => _Look.progress,
    PhoneEnterStatus.idle => _Look.ready,
  };

  String get _label => switch (_look) {
    _Look.typing => PhoneLobbyText.enterMore(widget.length - widget.typed),
    _Look.ready => PhoneLobbyText.enter,
    _Look.progress =>
      widget.status == PhoneEnterStatus.preparing
          ? PhoneLobbyText.enterPreparing
          : PhoneLobbyText.entering,
    _Look.error =>
      widget.checkCode ? PhoneLobbyText.enterRetry : PhoneLobbyText.enterFailed,
    _Look.success => PhoneLobbyText.entered,
  };

  @override
  void didUpdateWidget(PhoneEnterButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.status != widget.status &&
        widget.status == PhoneEnterStatus.error) {
      _playShake();
    }
  }

  @override
  void dispose() {
    _shake.dispose();
    super.dispose();
  }

  void _playShake() {
    if (!MediaQuery.disableAnimationsOf(context)) _shake.forward(from: 0);
  }

  void _tap() {
    switch (_look) {
      case _Look.ready:
        widget.onEnter();
      case _Look.typing || _Look.error:
        _playShake();
      case _Look.progress || _Look.success:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    final reduce = MediaQuery.disableAnimationsOf(context);
    final kind = _look;
    final look = switch (kind) {
      _Look.typing => LobbyEnterButtonLook.typing,
      _Look.ready => LobbyEnterButtonLook.ready,
      _Look.progress => LobbyEnterButtonLook.progress,
      _Look.error => LobbyEnterButtonLook.error,
      _Look.success => LobbyEnterButtonLook.success,
    };
    final shadow = look.shadow;
    return AnimatedBuilder(
      animation: _shake,
      builder: (context, child) => Transform.translate(
        offset: Offset(m.px(_offsets.evaluate(_shake)), 0),
        child: child,
      ),
      child: MosiPressable(
        onPressed: kind == _Look.progress || kind == _Look.success
            ? null
            : _tap,
        semanticLabel: _label,
        haptic: true,
        builder: (context, pressed) => AnimatedScale(
          scale: pressed ? LobbyEnterButtonSpec.pressedScale : 1,
          duration: MosiPressable.pressDuration,
          curve: MosiPressable.curve,
          child: AnimatedContainer(
            duration: reduce
                ? Duration.zero
                : LobbyEnterButtonSpec.colorDuration,
            curve: Curves.easeOut,
            width: double.infinity,
            height: m.px(LobbyEnterButtonSpec.height),
            padding: EdgeInsets.symmetric(
              horizontal: m.px(LobbyEnterButtonSpec.labelPadding),
            ),
            decoration: BoxDecoration(
              color: look.background,
              borderRadius: BorderRadius.circular(
                m.px(LobbyEnterButtonSpec.radius),
              ),
              border: Border.all(color: look.border),
              boxShadow: shadow == null
                  ? const <BoxShadow>[]
                  : LobbyProtoStyle.tintShadow(
                      shadow,
                      m.scale,
                      alpha: look.shadowAlpha,
                    ),
            ),
            child: ExcludeSemantics(
              child: AnimatedSwitcher(
                duration: reduce
                    ? Duration.zero
                    : LobbyEnterButtonSpec.labelDuration,
                switchInCurve: Curves.easeOut,
                switchOutCurve: Curves.easeIn,
                transitionBuilder: (child, animation) => FadeTransition(
                  opacity: animation,
                  child: SlideTransition(
                    position: Tween<Offset>(
                      begin: const Offset(
                        0,
                        LobbyEnterButtonSpec.labelRise /
                            LobbyEnterButtonSpec.height,
                      ),
                      end: Offset.zero,
                    ).animate(animation),
                    child: child,
                  ),
                ),
                child: SizedBox.expand(
                  key: ValueKey<_Look>(kind),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: _content(context, m, kind, look.foreground),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _content(
    BuildContext context,
    LobbyMetrics m,
    _Look kind,
    Color color,
  ) {
    final label = MosiText(
      _label,
      style: LobbyProtoStyle.text(
        m.px(
          kind == _Look.typing
              ? LobbyEnterButtonSpec.countFont
              : LobbyEnterButtonSpec.font,
        ),
        weight: FontWeight.w700,
        color: color,
        locale: Localizations.maybeLocaleOf(context),
      ),
    );
    if (kind == _Look.typing) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          label,
          SizedBox(height: m.px(LobbyEnterButtonSpec.pipsGap)),
          _Pips(typed: widget.typed, length: widget.length),
        ],
      );
    }
    Widget icon(IconData data) =>
        Icon(data, size: m.px(LobbyEnterButtonSpec.icon), color: color);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        if (kind == _Look.progress) ...<Widget>[
          SizedBox.square(
            dimension: m.px(LobbyEnterButtonSpec.spinner),
            child: CircularProgressIndicator(
              strokeWidth: m.px(LobbyEnterButtonSpec.spinnerStroke),
              color: color,
              backgroundColor: color.withValues(
                alpha: LobbyEnterButtonSpec.spinnerTrackAlpha,
              ),
            ),
          ),
          SizedBox(width: m.px(LobbyEnterButtonSpec.spinnerGap)),
        ] else if (kind != _Look.ready) ...<Widget>[
          icon(
            kind == _Look.error
                ? Icons.error_outline_rounded
                : Icons.check_rounded,
          ),
          SizedBox(width: m.px(LobbyEnterButtonSpec.iconGap)),
        ],
        label,
        if (kind == _Look.ready) ...<Widget>[
          SizedBox(width: m.px(LobbyEnterButtonSpec.iconGap)),
          icon(Icons.arrow_forward_rounded),
        ],
      ],
    );
  }
}

/// 넣은 글자 수만큼 채워지는 점입니다.
class _Pips extends StatelessWidget {
  const _Pips({required this.typed, required this.length});

  final int typed;
  final int length;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : LobbyEnterButtonSpec.labelDuration;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        for (var i = 0; i < length; i++) ...<Widget>[
          if (i > 0) SizedBox(width: m.px(LobbyEnterButtonSpec.pipGap)),
          AnimatedScale(
            scale: i < typed ? 1 : LobbyEnterButtonSpec.pipEmptyScale,
            duration: duration,
            child: AnimatedContainer(
              duration: duration,
              width: m.px(LobbyEnterButtonSpec.pip),
              height: m.px(LobbyEnterButtonSpec.pip),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: i < typed
                    ? LobbyEnterButtonLook.pipFilled
                    : LobbyEnterButtonLook.pipEmpty,
              ),
            ),
          ),
        ],
      ],
    );
  }
}
