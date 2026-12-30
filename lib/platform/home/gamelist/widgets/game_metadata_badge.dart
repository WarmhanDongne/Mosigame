import 'package:flutter/material.dart';
import 'package:game_kit/localization/game_locale.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:game_kit/mosi_ui/mosi_text.dart';
import 'package:project00/platform/home/gamelist/models/game_info.dart';

enum GameMetadataBadgeType { playTime, players }

/// 게임 목록의 플레이 시간·지원 인원을 같은 캡슐 디자인으로 표시합니다.
///
/// 기본 크기는 48px 높이, 20px 아이콘·글자, 2.5px 테두리입니다. 좁은
/// 카드에서는 [height]만 줄이면 나머지 치수가 같은 비율로 줄어듭니다.
class GameMetadataBadge extends StatelessWidget {
  const GameMetadataBadge({
    super.key,
    required this.type,
    required this.value,
    this.color = MosiColors.white,
    this.height = 48,
    this.semanticLabel,
  });

  final GameMetadataBadgeType type;
  final String value;
  final Color color;
  final double height;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final resolvedColor = context.mosiColor(color);
    final scale = height / 48;
    final label =
        semanticLabel ??
        switch (type) {
          GameMetadataBadgeType.playTime => GameLocale.select(
            ko: '$value분',
            en: '$value minutes',
            zhHans: '$value 分钟',
            zhHant: '$value 分鐘',
          ),
          GameMetadataBadgeType.players => GameLocale.select(
            ko: '$value명',
            en: '$value players',
            zhHans: '$value 人',
            zhHant: '$value 人',
          ),
        };

    return Semantics(
      label: label,
      container: true,
      child: ExcludeSemantics(
        child: Container(
          height: height,
          padding: EdgeInsets.symmetric(horizontal: 8 * scale),
          decoration: BoxDecoration(
            border: Border.all(color: resolvedColor, width: 2.5 * scale),
            borderRadius: BorderRadius.circular(999),
          ),
          child: Align(
            alignment: Alignment.center,
            widthFactor: 1,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    switch (type) {
                      GameMetadataBadgeType.playTime =>
                        Icons.access_time_rounded,
                      GameMetadataBadgeType.players => Icons.group_rounded,
                    },
                    size: 20 * scale,
                    color: resolvedColor,
                  ),
                  SizedBox(width: 5 * scale),
                  MosiText(
                    value,
                    maxLines: 1,
                    softWrap: false,
                    style: MosiFonts.sans(
                      locale: Localizations.maybeLocaleOf(context),
                      size: 20 * scale,
                      weight: FontWeight.w800,
                      color: resolvedColor,
                      height: 1.1,
                      letterSpacing: -.3 * scale,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 카탈로그 지원 인원을 배지 안에 들어갈 숫자 형태로 만듭니다.
///
/// 연속 범위는 `3–6`, 떨어진 값은 `4 · 6`으로 표시합니다. 단위는 접근성
/// 라벨에서 제공하므로 화면에는 붙이지 않습니다.
String formatGamePlayerRangeValue(
  GameInfo game, {
  Iterable<int>? supportedPlayerCounts,
}) {
  final supported = game.id == 'yut' ? null : supportedPlayerCounts;
  if (supported != null) {
    final ordered = supported.where((count) => count > 0).toSet().toList()
      ..sort();
    if (ordered.isNotEmpty) {
      final consecutive = ordered.indexed
          .skip(1)
          .every((entry) => entry.$2 == ordered[entry.$1 - 1] + 1);
      if (consecutive && ordered.length > 1) {
        return '${ordered.first}–${ordered.last}';
      }
      return ordered.join(' · ');
    }
  }

  final minPlayers = game.id == 'yut' ? 2 : game.minPlayers;
  final maxPlayers = game.id == 'yut' ? 4 : game.maxPlayers;
  if (minPlayers > 0 && maxPlayers > 0) {
    return minPlayers == maxPlayers ? '$minPlayers' : '$minPlayers–$maxPlayers';
  }
  if (minPlayers > 0) return '$minPlayers+';
  if (maxPlayers > 0) return '≤$maxPlayers';
  return '';
}
