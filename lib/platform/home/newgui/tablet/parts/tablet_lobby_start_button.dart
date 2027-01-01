import 'package:game_kit/sound/sound_effects.dart';
import 'package:game_kit/sound/app_sounds.dart';
import 'package:flutter/material.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:game_kit/mosi_ui/mosi_pressable.dart';
import 'package:game_kit/mosi_ui/mosi_text.dart';
import 'package:project00/platform/home/newgui/common/lobby_canvas.dart';
import 'package:project00/platform/home/newgui/common/lobby_start_state.dart';
import 'package:project00/platform/home/newgui/common/lobby_strings.dart';
import 'package:project00/platform/theme/lobby_prototype_style.dart';
import 'package:project00/platform/theme/lobby_start_button_tokens.dart';

/// 버튼이 그리는 모습입니다. 인원 상태에 '시작하는 중'을 더했습니다.
enum _Look { waiting, short, ready, over, starting }

enum _Fx { none, pop, shake }

/// 인원에 따라 스스로 바뀌는 시작 버튼입니다(시안 '시작 버튼 · 인원 상태').
///
/// 크기와 모양은 그대로 두고 색과 글자만 바꿉니다. 시작할 수 있게 되면 빛이
/// 한 번 지나가며 살짝 튀고, 인원이 넘치면 한 번 흔들립니다. 아직 시작할 수
/// 없을 때 누르면 흔들리며 [onBlocked]로 이유를 알려 줍니다.
class TabletLobbyStartButton extends StatefulWidget {
  const TabletLobbyStartButton({
    super.key,
    required this.state,
    required this.onStart,
    required this.onBlocked,
    this.starting = false,
  });

  final LobbyStartState state;
  final VoidCallback onStart;
  final ValueChanged<String> onBlocked;
  final bool starting;

  @override
  State<TabletLobbyStartButton> createState() => _TabletLobbyStartButtonState();
}

class _TabletLobbyStartButtonState extends State<TabletLobbyStartButton>
    with TickerProviderStateMixin {
  late final AnimationController _fx = AnimationController(vsync: this);
  late final AnimationController _sweep = AnimationController(
    vsync: this,
    duration: LobbyStartButtonSpec.sweepDuration,
  );
  _Fx _effect = _Fx.none;

  _Look get _look =>
      widget.starting ? _Look.starting : _lookOf(widget.state.kind);

  @override
  void didUpdateWidget(TabletLobbyStartButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    final before = oldWidget.starting
        ? _Look.starting
        : _lookOf(oldWidget.state.kind);
    final after = _look;
    if (before == after) return;
    if (after == _Look.ready && before != _Look.starting) {
      _play(_Fx.pop);
      _playSweep();
    } else if (after == _Look.over) {
      _play(_Fx.shake);
    }
  }

  static _Look _lookOf(LobbyStartKind kind) => switch (kind) {
    LobbyStartKind.waiting => _Look.waiting,
    LobbyStartKind.short => _Look.short,
    LobbyStartKind.ready => _Look.ready,
    LobbyStartKind.over => _Look.over,
  };

  bool get _reduceMotion => MediaQuery.disableAnimationsOf(context);

  void _play(_Fx effect) {
    if (_reduceMotion) return;
    setState(() => _effect = effect);
    _fx.duration = effect == _Fx.pop
        ? LobbyStartButtonSpec.popDuration
        : LobbyStartButtonSpec.shakeDuration;
    _fx.forward(from: 0);
  }

  void _playSweep() {
    if (_reduceMotion) return;
    _sweep.forward(from: 0);
  }

  void _tap() {
    final state = widget.state;
    if (_look != _Look.ready && _look != _Look.starting) {
      SoundEffects.play(context, AppSounds.deny);
    }
    switch (_look) {
      case _Look.ready:
        widget.onStart();
      case _Look.starting:
        return;
      case _Look.waiting:
        _play(_Fx.shake);
        widget.onBlocked(TabletLobbyText.startHintWaiting);
      case _Look.short:
        _play(_Fx.shake);
        widget.onBlocked(TabletLobbyText.startHintNeed(state.needed));
      case _Look.over:
        _play(_Fx.shake);
        widget.onBlocked(
          TabletLobbyText.startHintOver(state.maxPlayers, state.extra),
        );
    }
  }

  @override
  void dispose() {
    _fx.dispose();
    _sweep.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    final look = _lookStyle(_look);
    final reduce = _reduceMotion;
    final shadow = look.shadow;
    return AnimatedBuilder(
      animation: _fx,
      builder: (context, child) {
        final t = _fx.value;
        final dx = _effect == _Fx.shake && _fx.isAnimating
            ? _sample(LobbyStartButtonSpec.shakeOffsets, t)
            : 0.0;
        final scale = _effect == _Fx.pop && _fx.isAnimating
            ? _sample(LobbyStartButtonSpec.popScales, t)
            : 1.0;
        return Transform.translate(
          offset: Offset(m.px(dx), 0),
          child: Transform.scale(scale: scale, child: child),
        );
      },
      child: MosiPressable(
        onPressed: _tap,
        semanticLabel: _label(widget.state, _look),
        haptic: true,
        builder: (context, pressed) => AnimatedScale(
          scale: pressed ? .97 : 1,
          duration: MosiPressable.pressDuration,
          curve: MosiPressable.curve,
          child: AnimatedContainer(
            duration: reduce
                ? Duration.zero
                : LobbyStartButtonSpec.colorDuration,
            curve: Curves.easeOut,
            width: m.px(LobbyStartButtonSpec.width),
            height: m.px(LobbyStartButtonSpec.height),
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: look.background,
              borderRadius: BorderRadius.circular(
                m.px(LobbyStartButtonSpec.radius),
              ),
              border: Border.all(color: look.border),
              boxShadow: shadow == null
                  ? const <BoxShadow>[]
                  : <BoxShadow>[
                      BoxShadow(
                        color: shadow.withValues(alpha: look.shadowAlpha),
                        blurRadius: m.px(look.shadowBlur),
                        offset: Offset(0, m.px(look.shadowY)),
                      ),
                    ],
            ),
            child: Stack(
              fit: StackFit.expand,
              children: <Widget>[
                _Sweep(animation: _sweep),
                AnimatedSwitcher(
                  duration: reduce
                      ? Duration.zero
                      : LobbyStartButtonSpec.labelDuration,
                  switchInCurve: Curves.easeOut,
                  switchOutCurve: Curves.easeIn,
                  transitionBuilder: (child, animation) => FadeTransition(
                    opacity: animation,
                    child: SlideTransition(
                      position: Tween<Offset>(
                        begin: Offset(
                          0,
                          LobbyStartButtonSpec.labelRise /
                              LobbyStartButtonSpec.height,
                        ),
                        end: Offset.zero,
                      ).animate(animation),
                      child: child,
                    ),
                  ),
                  child: KeyedSubtree(
                    key: ValueKey<_Look>(_look),
                    child: _ButtonLabel(
                      look: _look,
                      state: widget.state,
                      color: look.foreground,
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

  static LobbyStartButtonLook _lookStyle(_Look look) => switch (look) {
    _Look.waiting => LobbyStartButtonLook.waiting,
    _Look.short => LobbyStartButtonLook.short,
    _Look.ready => LobbyStartButtonLook.ready,
    _Look.over => LobbyStartButtonLook.over,
    _Look.starting => LobbyStartButtonLook.starting,
  };

  static String _label(LobbyStartState state, _Look look) => switch (look) {
    _Look.waiting => TabletLobbyText.startWaiting,
    _Look.short => TabletLobbyText.startNeed(state.needed),
    _Look.ready => TabletLobbyText.start,
    _Look.over => TabletLobbyText.startOver(state.extra),
    _Look.starting => TabletLobbyText.startStarting,
  };

  /// [values]를 같은 간격으로 놓고 [t] 자리의 값을 직선으로 이어 구합니다.
  static double _sample(List<double> values, double t) {
    final last = values.length - 1;
    final position = (t.clamp(0.0, 1.0)) * last;
    final index = position.floor().clamp(0, last - 1);
    final local = position - index;
    return values[index] + (values[index + 1] - values[index]) * local;
  }
}

/// 시작할 수 있게 될 때 버튼 위를 한 번 지나가는 빛입니다.
class _Sweep extends StatelessWidget {
  const _Sweep({required this.animation});

  final Animation<double> animation;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: animation,
        builder: (context, _) {
          if (!animation.isAnimating) return const SizedBox.shrink();
          final t = Curves.easeInOutCubic.transform(animation.value);
          return FractionalTranslation(
            translation: Offset(-1.1 + 2.2 * t, 0),
            child: const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: <Color>[
                    LobbyStartButtonLook.sweepEdge,
                    LobbyStartButtonLook.sweep,
                    LobbyStartButtonLook.sweepEdge,
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// 상태별 글자입니다.
class _ButtonLabel extends StatelessWidget {
  const _ButtonLabel({
    required this.look,
    required this.state,
    required this.color,
  });

  final _Look look;
  final LobbyStartState state;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    final locale = Localizations.maybeLocaleOf(context);
    TextStyle style(double size, {FontWeight weight = FontWeight.w900}) =>
        LobbyProtoStyle.text(
          m.px(size),
          weight: weight,
          color: color,
          height: LobbyStartButtonSpec.labelHeight,
          locale: locale,
        );
    Widget line(IconData? icon, String text, double size, {double? gap}) => Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        if (icon != null) ...<Widget>[
          Icon(icon, size: m.px(LobbyStartButtonSpec.icon), color: color),
          SizedBox(width: m.px(gap ?? LobbyStartButtonSpec.iconGap)),
        ],
        MosiText(text, maxLines: 1, softWrap: false, style: style(size)),
      ],
    );
    final sub = style(LobbyStartButtonSpec.subFont, weight: FontWeight.w700);
    final Widget content = switch (look) {
      _Look.waiting => Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              MosiText(
                TabletLobbyText.startWaiting,
                maxLines: 1,
                softWrap: false,
                style: style(LobbyStartButtonSpec.labelFont),
              ),
              SizedBox(width: m.px(LobbyStartButtonSpec.iconGap)),
              ExcludeSemantics(
                child: MosiLoadingDots(
                  color: color,
                  size: m.px(LobbyStartButtonSpec.dotSize),
                ),
              ),
            ],
          ),
          SizedBox(height: m.px(LobbyStartButtonSpec.lineGap)),
          Opacity(
            opacity: LobbyStartButtonSpec.subOpacity,
            child: MosiText(
              TabletLobbyText.startWaitingSub,
              maxLines: 1,
              softWrap: false,
              style: sub,
            ),
          ),
        ],
      ),
      _Look.short => Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          line(
            Icons.person_add_alt_1_outlined,
            TabletLobbyText.startNeed(state.needed),
            LobbyStartButtonSpec.labelFont,
          ),
          SizedBox(height: m.px(LobbyStartButtonSpec.pipsGap)),
          _Pips(total: state.minPlayers, filled: state.playerCount),
        ],
      ),
      _Look.ready => line(
        Icons.play_arrow_rounded,
        TabletLobbyText.start,
        LobbyStartButtonSpec.readyFont,
        gap: LobbyStartButtonSpec.readyIconGap,
      ),
      _Look.over => Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          line(
            Icons.person_remove_outlined,
            TabletLobbyText.startOver(state.extra),
            LobbyStartButtonSpec.labelFont,
          ),
          SizedBox(height: m.px(LobbyStartButtonSpec.lineGap / 2)),
          MosiText(
            TabletLobbyText.startOverSub(state.maxPlayers),
            maxLines: 1,
            softWrap: false,
            style: sub,
          ),
        ],
      ),
      _Look.starting => Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          SizedBox.square(
            dimension: m.px(LobbyStartButtonSpec.spinner),
            child: CircularProgressIndicator(
              strokeWidth: m.px(LobbyStartButtonSpec.spinnerStroke),
              color: color,
              backgroundColor: color.withValues(
                alpha: LobbyStartButtonSpec.spinnerTrackAlpha,
              ),
            ),
          ),
          SizedBox(width: m.px(LobbyStartButtonSpec.readyIconGap)),
          MosiText(
            TabletLobbyText.startStarting,
            maxLines: 1,
            softWrap: false,
            style: style(LobbyStartButtonSpec.startingFont),
          ),
        ],
      ),
    };
    return ExcludeSemantics(
      child: Center(
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: m.px(LobbyStartButtonSpec.labelPadding),
          ),
          child: FittedBox(fit: BoxFit.scaleDown, child: content),
        ),
      ),
    );
  }
}

/// 최소 인원만큼의 점입니다. 들어온 사람 수만큼 채워집니다.
class _Pips extends StatelessWidget {
  const _Pips({required this.total, required this.filled});

  final int total;
  final int filled;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    final reduce = MediaQuery.disableAnimationsOf(context);
    final duration = reduce ? Duration.zero : LobbyStartButtonSpec.pipDuration;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        for (var i = 0; i < total; i++) ...<Widget>[
          if (i > 0) SizedBox(width: m.px(LobbyStartButtonSpec.pipGap)),
          AnimatedScale(
            key: ValueKey<int>(i),
            scale: i < filled ? 1 : LobbyStartButtonSpec.pipEmptyScale,
            duration: duration,
            child: AnimatedContainer(
              duration: duration,
              width: m.px(LobbyStartButtonSpec.pip),
              height: m.px(LobbyStartButtonSpec.pip),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: i < filled
                    ? LobbyStartButtonLook.pipFilled
                    : LobbyStartButtonLook.pipEmpty,
              ),
            ),
          ),
        ],
      ],
    );
  }
}
