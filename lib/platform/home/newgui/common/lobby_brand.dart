import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:game_kit/localization/game_locale.dart';
import 'package:game_kit/mosi_ui/mosi_text.dart';
import 'package:project00/gen/assets.gen.dart';
import 'package:project00/platform/home/newgui/common/lobby_canvas.dart';
import 'package:project00/platform/theme/lobby_prototype_style.dart';
import 'package:project00/platform/theme/lobby_season.dart';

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
    final season = LobbySeason.current;
    // 행사 기간에는 로고 전체를 키 컬러 한 색으로 칠합니다.
    final tint = season.isBase
        ? null
        : ColorFilter.mode(season.primary, BlendMode.srcIn);
    final korean = GameLocale.isKorean;
    final mark = korean
        ? Assets.images.logo.mosigameLogoSvg.svg(
            height: side,
            colorFilter: tint,
          )
        : Assets.images.logo.mosigameSymbolSvg.svg(
            height: side,
            width: side,
            colorFilter: tint,
          );
    return Semantics(
      label: label ?? 'MosiGame',
      image: true,
      child: _Glow(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            _Ornamented(
              side: side,
              ornament: season.ornament,
              wide: korean,
              child: mark,
            ),
            if (!korean) ...<Widget>[
              SizedBox(width: m.px(height * .25)),
              MosiText(
                'MosiGame',
                style: LobbyProtoStyle.title(
                  m.px(height * .94),
                  height: 1,
                  letterSpacing: 0,
                  color: season.isBase ? LobbyProtoStyle.ink : season.primary,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// 로고 위에 행사 그림을 작게 얹습니다. 로고의 크기와 자리는 바뀌지 않습니다.
class _Ornamented extends StatelessWidget {
  const _Ornamented({
    required this.side,
    required this.ornament,
    required this.wide,
    required this.child,
  });

  /// 로고 높이입니다.
  final double side;
  final LobbyOrnament? ornament;

  /// 글자까지 있는 가로 로고인지입니다.
  final bool wide;
  final Widget child;

  /// 오른쪽 위 그림([LobbyOrnament.tail])의 자리·크기입니다. 로고 높이의 배수입니다.
  static const _tailWidth = .67;
  static const _tailRight = -.35;
  static const _tailTop = -.34;
  static const _tailDegrees = 12;

  @override
  Widget build(BuildContext context) {
    final art = ornament;
    if (art == null) return child;
    return Stack(
      clipBehavior: Clip.none,
      children: <Widget>[
        child,
        Positioned(
          left: art.offset.dx * side,
          top: art.offset.dy * side,
          child: Transform.rotate(
            angle: art.degrees * math.pi / 180,
            child: SvgPicture.asset(
              art.asset,
              width: art.width * side,
              height: art.height * side,
              excludeFromSemantics: true,
            ),
          ),
        ),
        if (wide && art.tail != null)
          Positioned(
            right: _tailRight * side,
            top: _tailTop * side,
            child: Transform.rotate(
              angle: _tailDegrees * math.pi / 180,
              child: SvgPicture.asset(
                art.tail!,
                width: _tailWidth * side,
                excludeFromSemantics: true,
              ),
            ),
          ),
      ],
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
