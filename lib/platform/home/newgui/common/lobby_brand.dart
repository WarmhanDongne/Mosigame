import 'package:flutter/material.dart';
import 'package:game_kit/localization/game_locale.dart';
import 'package:project00/gen/assets.gen.dart';
import 'package:project00/platform/home/newgui/common/lobby_canvas.dart';
import 'package:project00/platform/theme/lobby_prototype_style.dart';

/// 로비 맨 위의 모시겜 로고입니다.
///
/// 한국어에서는 글자까지 들어 있는 로고를, 다른 언어에서는 심볼과 `MosiGame`
/// 글자를 나란히 보여 줍니다(시안과 같은 규칙).
class LobbyBrandMark extends StatelessWidget {
  const LobbyBrandMark({super.key, required this.height, this.label});

  /// 시안 기준 높이입니다.
  final double height;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    final side = m.px(height);
    final semantics = label ?? 'MosiGame';
    if (GameLocale.isKorean) {
      return Semantics(
        label: semantics,
        image: true,
        child: _Glow(
          child: Assets.images.logo.mosigameLogoSvg.svg(height: side),
        ),
      );
    }
    return Semantics(
      label: semantics,
      image: true,
      child: _Glow(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Assets.images.logo.mosigameSymbolSvg.svg(height: side, width: side),
            SizedBox(width: m.px(height * .25)),
            Text(
              'MosiGame',
              style: LobbyProtoStyle.title(
                m.px(height * .94),
                height: 1,
                letterSpacing: 0,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 움직이는 표지 위에서도 로고가 또렷하도록 뒤에 까는 흰 빛입니다.
class _Glow extends StatelessWidget {
  const _Glow({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(m.px(LobbyProtoStyle.logoGlow)),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: LobbyProtoStyle.surfaceA(.94),
            blurRadius: m.px(LobbyProtoStyle.logoGlow),
            spreadRadius: m.px(LobbyProtoStyle.logoGlow * .7),
          ),
        ],
      ),
      child: child,
    );
  }
}
