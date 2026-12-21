import 'package:project00/platform/theme/platform_ui_dimensions.dart';
import 'package:project00/platform/localization/platform_localizations.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:project00/platform/home/howtoplay/screens/how_to_play_route.dart';

//=======================플레이 방식 안내 열기 버튼==============================
// 홈(휴대폰·태블릿)의 헤더에 두는 아이콘입니다. 누르면 이 아이콘 자리에서
// 안내 화면이 원형으로 펼쳐집니다.

class HowToPlayButton extends StatelessWidget {
  const HowToPlayButton({
    super.key,
    this.compact = true,
    this.foreground = MosiColors.navy,
  });

  /// true면 아이콘만, false면 아이콘과 문구를 함께 보여 줍니다.
  final bool compact;

  /// 테두리와 아이콘 색입니다. 머리 바탕에 맞춰 바꿉니다.
  final Color foreground;

  void _open(BuildContext context) => unawaited(openHowToPlay(context));

  @override
  Widget build(BuildContext context) {
    final resolvedForeground = context.mosiColor(foreground);
    return Semantics(
      button: true,
      label: context.l10n.howToPlay,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: () => _open(context),
        child: MosiPressShadow(
          offset: 3,
          borderRadius: BorderRadius.circular(999),
          child: Container(
            height: 40,
            padding: EdgeInsets.symmetric(horizontal: compact ? 8 : 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: resolvedForeground, width: 2),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.play_circle_outline,
                  size: 20,
                  color: resolvedForeground,
                ),
                if (!compact) ...[
                  const SizedBox(width: 6),
                  Text(
                    context.l10n.howToPlay,
                    style: MosiFonts.sans(
                      locale: Localizations.maybeLocaleOf(context),
                      size: PlatformUiDimensions.text13,
                      weight: FontWeight.w700,
                      color: resolvedForeground,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
