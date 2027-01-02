import 'package:flutter/material.dart';
import 'package:game_kit/mosi_ui/mosi_text.dart';
import 'package:project00/platform/home/newgui/common/lobby_canvas.dart';
import 'package:project00/platform/home/newgui/common/lobby_models.dart';
import 'package:project00/platform/home/newgui/common/lobby_welcome_strings.dart';
import 'package:project00/platform/home/newgui/common/phone_home_strings.dart';
import 'package:project00/platform/theme/lobby_prototype_style.dart';

/// 게임을 '시작 · 내 차례 · 이기려면' 세 줄로 설명합니다. 로비의 게임 설명과 방의
/// 게임 설명이 함께 씁니다.
class PhoneGameRules extends StatelessWidget {
  const PhoneGameRules({
    super.key,
    required this.game,
    required this.color,
    required this.accent,
  });

  final LobbyGameView game;
  final Color color;

  /// '시작' 같은 작은 머리글의 색입니다.
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    final locale = Localizations.maybeLocaleOf(context);
    final guide = LobbyGameGuide.of(game.id);
    final rows = <(String?, String)>[
      if (guide == null)
        (null, game.description)
      else ...<(String?, String)>[
        (PhoneHomeText.ruleStart, guide.start),
        (PhoneHomeText.ruleTurn, guide.turn),
        (PhoneHomeText.ruleWin, guide.win),
      ],
    ];
    return Column(
      key: ValueKey<String>('phone-game-rules-${game.id}'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        for (final (title, body) in rows) ...<Widget>[
          SizedBox(height: m.px(14)),
          if (title != null)
            MosiText(
              title,
              style: LobbyProtoStyle.text(
                m.px(16),
                weight: FontWeight.w700,
                color: accent,
                height: 1.45,
                locale: locale,
              ),
            ),
          MosiText(
            body,
            style: LobbyProtoStyle.text(
              m.px(19),
              weight: FontWeight.w700,
              color: color,
              height: 1.47,
              letterSpacing: m.px(-.5),
              locale: locale,
            ),
          ),
        ],
      ],
    );
  }
}
