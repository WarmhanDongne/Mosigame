// [show_menu.dart] 는 새 디자인 게임 태블릿의 결과 글자와 버튼을 그리는 파일이다.
//
// - [Package] : 공용(윷놀이·무거운 13·마피아)
// - [Widget] : 승리 글자와 두 버튼([ShowTabletResult])
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:game_kit/localization/game_locale.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:game_kit/mosi_ui/mosi_pressable.dart';
import 'package:game_kit/mosi_ui/mosi_text.dart';

/// 결과 화면에 얹는 글자와 버튼입니다. 이긴 캐릭터는 게임판이 그립니다.
class ShowTabletResult extends StatelessWidget {
  const ShowTabletResult({
    super.key,
    required this.title,
    required this.color,
    required this.primary,
    required this.onLobby,
    required this.onRestart,
    this.fade = const Color(0xE60E0B0B),
    this.unit = 1,
    this.titleDelay = const Duration(milliseconds: 750),
    this.note,
    this.lobby = const Color(0xB80E0D0D),
    this.lobbyText = _dim,
  });

  final String title;
  final Color color;

  /// '다시 하기' 버튼 색입니다.
  final Color primary;

  /// 글자 뒤로 아래쪽을 어둡게 덮는 색입니다.
  final Color fade;
  final double unit;
  final Duration titleDelay;

  /// 있으면 큰 글자 대신 이 색 쪽지에 적은 제목을 붙입니다.
  final Color? note;

  /// '로비로 나가기' 버튼의 바탕과 글자색입니다.
  final Color lobby;
  final Color lobbyText;
  final VoidCallback onLobby;
  final VoidCallback onRestart;

  static const _dim = Color(0xFFECE3D0);

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      Positioned(
        left: 0,
        right: 0,
        bottom: 0,
        height: 380 * unit,
        child: IgnorePointer(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: const [0, .62],
                colors: [fade.withValues(alpha: 0), fade],
              ),
            ),
          ),
        ),
      ),
      Positioned(
        left: 24 * unit,
        right: 24 * unit,
        bottom: 128 * unit,
        child: ShowLate(
          delay: titleDelay,
          slam: true,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Semantics(liveRegion: true, child: _title()),
          ),
        ),
      ),
      Positioned(
        left: 0,
        right: 0,
        bottom: 34 * unit,
        child: ShowLate(
          delay: titleDelay + const Duration(milliseconds: 500),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _button(
                GameLocale.select(
                  ko: '로비로 나가기',
                  en: 'To lobby',
                  zhHans: '返回大厅',
                  zhHant: '返回大廳',
                ),
                240,
                lobby,
                lobbyText,
                onLobby,
                line: note == null ? _dim.withValues(alpha: .5) : null,
              ),
              SizedBox(width: 14 * unit),
              _button(
                GameLocale.select(
                  ko: '다시 하기',
                  en: 'Play again',
                  zhHans: '再来一局',
                  zhHant: '再來一局',
                ),
                280,
                primary,
                Colors.white,
                onRestart,
                autofocus: true,
              ),
            ],
          ),
        ),
      ),
    ],
  );

  Widget _title() {
    final note = this.note;
    final text = MosiText(
      title,
      maxLines: 1,
      style: MosiFonts.sans(
        size: (note == null ? 124 : 56) * unit,
        weight: FontWeight.w900,
        color: color,
        height: 1.15,
      ),
    );
    if (note == null) return text;
    return Padding(
      padding: EdgeInsets.all(20 * unit),
      child: Transform.rotate(
        angle: -.026,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: note,
            boxShadow: [
              BoxShadow(
                color: const Color(0x800E141E),
                offset: Offset(0, 14 * unit),
                blurRadius: 28 * unit,
              ),
            ],
          ),
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              34 * unit,
              10 * unit,
              34 * unit,
              14 * unit,
            ),
            child: text,
          ),
        ),
      ),
    );
  }

  Widget _button(
    String label,
    double width,
    Color background,
    Color foreground,
    VoidCallback onPressed, {
    Color? line,
    bool autofocus = false,
  }) => MosiPressable(
    autofocus: autofocus,
    onPressed: onPressed,
    semanticLabel: label,
    builder: (_, pressed) => AnimatedScale(
      scale: pressed ? .97 : 1,
      duration: MosiMotion.press,
      child: Container(
        width: width * unit,
        height: math.max(48, 68 * unit),
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(20 * unit),
          border: line == null ? null : Border.all(color: line, width: 2),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: MosiText(
            label,
            style: MosiFonts.sans(
              size: math.max(16, 20 * unit),
              weight: FontWeight.w900,
              color: foreground,
            ),
          ),
        ),
      ),
    ),
  );
}

/// [delay] 뒤에 나타납니다. [slam]이면 크게 떨어지고, 아니면 아래에서 올라옵니다.
class ShowLate extends StatelessWidget {
  const ShowLate({
    super.key,
    required this.delay,
    required this.child,
    this.slam = false,
  });

  final Duration delay;
  final bool slam;
  final Widget child;

  static const _length = Duration(milliseconds: 420);

  @override
  Widget build(BuildContext context) {
    final total = delay + _length;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : total,
      builder: (_, value, child) {
        final t =
            ((value * total.inMilliseconds - delay.inMilliseconds) /
                    _length.inMilliseconds)
                .clamp(0.0, 1.0);
        final ease = Curves.easeOutBack.transform(t);
        // 다 나타나기 전에는 손으로도 리모컨으로도 누르지 못합니다.
        return Focus(
          canRequestFocus: false,
          skipTraversal: true,
          onKeyEvent: (_, _) =>
              t < 1 ? KeyEventResult.handled : KeyEventResult.ignored,
          child: IgnorePointer(
            ignoring: t < 1,
            child: Opacity(
              opacity: t,
              child: slam
                  ? Transform.scale(scale: 1.9 - .9 * ease, child: child)
                  : Transform.translate(
                      offset: Offset(0, 16 * (1 - t)),
                      child: child,
                    ),
            ),
          ),
        );
      },
      child: child,
    );
  }
}
