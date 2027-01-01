import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:game_kit/core/constants/room_character.dart';
import 'package:game_kit/mosi_ui/mosi_pressable.dart';
import 'package:game_kit/mosi_ui/mosi_text.dart';
import 'package:project00/platform/home/collection/lobby_progress.dart';
import 'package:project00/platform/home/newgui/common/lobby_canvas.dart';
import 'package:project00/platform/home/newgui/common/lobby_collection_parts.dart';
import 'package:project00/platform/home/newgui/common/lobby_collection_strings.dart';
import 'package:project00/platform/home/newgui/common/lobby_game_cover.dart';
import 'package:project00/platform/home/newgui/common/lobby_modal.dart';
import 'package:project00/platform/home/newgui/common/lobby_models.dart';
import 'package:project00/platform/home/newgui/common/lobby_welcome_strings.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_game_guide_sheet.dart';
import 'package:project00/platform/theme/lobby_birthday_tokens.dart';
import 'package:project00/platform/theme/lobby_prototype_style.dart';

/// 내가 할 수 있는 게임을 모은 시트를 엽니다. [onMore]는 상점의 그 게임을 엽니다.
Future<void> showPhoneMyGamesSheet({
  required BuildContext context,
  required ValueListenable<LobbyCollection> collection,
  required ValueListenable<List<LobbyGameView>> games,
  required ValueChanged<LobbyGameView> onMore,
}) => showLobbySheet<void>(
  context: context,
  builder: (sheetContext) => PhoneMyGamesSheet(
    collection: collection,
    games: games,
    onMore: (game) {
      Navigator.of(sheetContext).pop();
      onMore(game);
    },
  ),
);

/// 게임을 '내 것'(선물 → 산 것 → 기본)과 '아직 없는 것'으로 나눈 목록입니다.
@immutable
class PhoneMyGames {
  factory PhoneMyGames(LobbyCollection collection, List<LobbyGameView> games) {
    int rank(LobbyGameView game) => collection.giftedGames.contains(game.id)
        ? 0
        : collection.games.contains(game.id)
        ? 1
        : 2;
    final mine = <(int, int, LobbyGameView)>[
      for (final (i, game) in games.indexed)
        if (game.owned) (rank(game), i, game),
    ]..sort((a, b) => a.$1 != b.$1 ? a.$1 - b.$1 : a.$2 - b.$2);
    return PhoneMyGames._(
      <LobbyGameView>[for (final item in mine) item.$3],
      <LobbyGameView>[
        for (final game in games)
          if (!game.owned) game,
      ],
    );
  }

  const PhoneMyGames._(this.mine, this.more);

  final List<LobbyGameView> mine;
  final List<LobbyGameView> more;
}

class PhoneMyGamesSheet extends StatelessWidget {
  const PhoneMyGamesSheet({
    super.key,
    required this.collection,
    required this.games,
    required this.onMore,
  });

  final ValueListenable<LobbyCollection> collection;
  final ValueListenable<List<LobbyGameView>> games;
  final ValueChanged<LobbyGameView> onMore;

  @override
  Widget build(BuildContext context) => LobbyModalScope(
    builder: (context, m, _) => LobbyTallSheet(
      semanticLabel: PhoneMyGamesText.title,
      child: ListenableBuilder(
        listenable: Listenable.merge(<Listenable>[collection, games]),
        builder: (context, _) {
          final view = PhoneMyGames(collection.value, games.value);
          return Column(
            children: <Widget>[
              LobbySheetHeader(
                title: PhoneMyGamesText.title,
                badge: PhoneMyGamesText.count(view.mine.length),
                closeLabel: PhoneMyGamesText.close,
                onClose: () => Navigator.of(context).pop(),
              ),
              Expanded(
                child: games.value.isEmpty
                    ? const LobbyLoadingNote()
                    : _list(context, m, view),
              ),
            ],
          );
        },
      ),
    ),
  );

  /// 태블릿이 게임을 골랐을 때 뜨는 것과 같은 설명 창을 '내 게임' 위에 엽니다.
  static void _openGuide(BuildContext context, LobbyGameView game) => unawaited(
    showLobbySheet<void>(
      context: context,
      builder: (sheetContext) => LobbyModalScope(
        builder: (_, _, _) => PhoneGameGuideSheet(
          game: game,
          onClose: () => Navigator.of(sheetContext).pop(),
        ),
      ),
    ),
  );

  Widget _list(BuildContext context, LobbyMetrics m, PhoneMyGames view) {
    final locale = Localizations.maybeLocaleOf(context);
    return ListView(
      padding: m.insets(left: 20, top: 6, right: 20, bottom: 36),
      children: <Widget>[
        for (var i = 0; i < view.mine.length; i += 2) ...<Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              for (var k = i; k < i + 2; k++) ...<Widget>[
                if (k > i) SizedBox(width: m.px(14)),
                Expanded(
                  child: k < view.mine.length
                      ? _OwnedGame(
                          key: ValueKey('my-game-${view.mine[k].id}'),
                          game: view.mine[k],
                          onPressed: () => _openGuide(context, view.mine[k]),
                          gifted: collection.value.giftedGames.contains(
                            view.mine[k].id,
                          ),
                          bought: collection.value.games.contains(
                            view.mine[k].id,
                          ),
                        )
                      : const SizedBox.shrink(),
                ),
              ],
            ],
          ),
          SizedBox(height: m.px(18)),
        ],
        if (view.more.isNotEmpty) ...<Widget>[
          SizedBox(height: m.px(10)),
          MosiText(
            PhoneMyGamesText.more,
            style: LobbyProtoStyle.text(
              m.px(16),
              weight: FontWeight.w900,
              locale: locale,
            ),
          ),
          SizedBox(height: m.px(10)),
          Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: LobbyProtoStyle.surface,
              borderRadius: BorderRadius.circular(m.px(24)),
              border: Border.all(color: LobbyProtoStyle.border),
            ),
            child: Column(
              children: <Widget>[
                for (final (i, game) in view.more.indexed) ...<Widget>[
                  if (i > 0)
                    Container(height: 1, color: LobbyProtoStyle.primaryA(.1)),
                  _MoreRow(game: game, onPressed: () => onMore(game)),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _OwnedGame extends StatelessWidget {
  const _OwnedGame({
    super.key,
    required this.game,
    required this.onPressed,
    required this.gifted,
    required this.bought,
  });

  final LobbyGameView game;
  final VoidCallback onPressed;
  final bool gifted;
  final bool bought;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    final locale = Localizations.maybeLocaleOf(context);
    return MosiPressable(
      onPressed: onPressed,
      semanticLabel: '${game.name}, ${LobbyGameGuide.title}',
      builder: (context, pressed) => AnimatedScale(
        scale: pressed ? .97 : 1,
        duration: MosiPressable.pressDuration,
        child: _content(m, locale),
      ),
    );
  }

  Widget _content(LobbyMetrics m, Locale? locale) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        LayoutBuilder(
          builder: (context, box) => Stack(
            children: <Widget>[
              LobbyGameCover(
                game: game,
                size: box.maxWidth / m.scale,
                radius: 24,
                titleSize: 24,
              ),
              if (gifted)
                Positioned(
                  left: m.px(10),
                  bottom: m.px(10),
                  child: Container(
                    height: m.px(28),
                    padding: m.insets(left: 8, right: 11),
                    decoration: BoxDecoration(
                      color: LobbyBirthdaySpec.giftTag,
                      borderRadius: BorderRadius.circular(m.px(14)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Icon(
                          Icons.card_giftcard_rounded,
                          size: m.px(16),
                          color: LobbyProtoStyle.ink,
                        ),
                        SizedBox(width: m.px(5)),
                        MosiText(
                          PhoneMyGamesText.gift,
                          style: LobbyProtoStyle.text(
                            m.px(13),
                            weight: FontWeight.w900,
                            locale: locale,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
        SizedBox(height: m.px(9)),
        MosiText(
          game.name,
          style: LobbyProtoStyle.text(
            m.px(16),
            weight: FontWeight.w700,
            height: 22 / 16,
            locale: locale,
          ),
        ),
        MosiText(
          gifted
              ? PhoneMyGamesText.gift
              : bought
              ? PhoneMyGamesText.purchased
              : PhoneMyGamesText.included,
          style: LobbyProtoStyle.text(
            m.px(13),
            height: 19 / 13,
            color: LobbyProtoStyle.textMuted,
            locale: locale,
          ),
        ),
      ],
    );
  }
}

class _MoreRow extends StatelessWidget {
  const _MoreRow({required this.game, required this.onPressed});

  final LobbyGameView game;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    final locale = Localizations.maybeLocaleOf(context);
    return MosiPressable(
      onPressed: onPressed,
      semanticLabel: '${game.name}, ${game.price ?? PhoneStoreText.title}',
      builder: (context, pressed) => Container(
        height: m.px(76),
        padding: m.insets(left: 12, right: 14),
        color: pressed ? LobbyProtoStyle.primaryA(.05) : null,
        child: Row(
          children: <Widget>[
            LobbyGameCover(game: game, size: 52, radius: 15, showTitle: false),
            SizedBox(width: m.px(12)),
            Expanded(
              child: MosiText(
                game.name,
                style: LobbyProtoStyle.text(
                  m.px(16),
                  weight: FontWeight.w700,
                  locale: locale,
                ),
              ),
            ),
            if (game.price case final price?)
              MosiText(
                price,
                style: LobbyProtoStyle.text(
                  m.px(15),
                  weight: FontWeight.w700,
                  color: LobbyProtoStyle.primary,
                  locale: locale,
                ),
              ),
            SizedBox(width: m.px(8)),
            Icon(
              Icons.chevron_right_rounded,
              size: m.px(20),
              color: LobbyProtoStyle.primary,
            ),
          ],
        ),
      ),
    );
  }
}

/// 홈에서 '내 게임'을 여는 카드입니다. 표지 세 장을 겹쳐 보여 주고, 게임을 아직
/// 읽지 못했으면 도전과제 카드처럼 회색 캐릭터를 대신 둡니다.
class PhoneMyGamesCard extends StatelessWidget {
  const PhoneMyGamesCard({
    super.key,
    required this.games,
    required this.onPressed,
  });

  /// 내가 가진 게임입니다(선물 → 산 것 → 기본 순서).
  final List<LobbyGameView> games;
  final VoidCallback onPressed;

  /// 표지 자리를 채우는 게임 말 캐릭터입니다.
  static final RoomCharacter _placeholder = roomCharacterById(
    defaultRoomCharacterId,
  );

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    final locale = Localizations.maybeLocaleOf(context);
    final count = PhoneMyGamesText.count(games.length);
    final top = games.take(3).toList().reversed.toList();
    return MosiPressable(
      onPressed: onPressed,
      haptic: true,
      semanticLabel: games.isEmpty
          ? PhoneMyGamesText.title
          : '${PhoneMyGamesText.title}, $count',
      builder: (context, pressed) => AnimatedScale(
        scale: pressed ? .98 : 1,
        duration: MosiPressable.pressDuration,
        child: Container(
          height: m.px(72),
          padding: m.insets(left: 12, right: 14),
          decoration: LobbyProtoStyle.glass(m.scale, radius: 24, opacity: .94),
          child: Row(
            children: <Widget>[
              if (top.isEmpty)
                LobbyCardFace(
                  key: const ValueKey('phone-my-games-placeholder'),
                  character: _placeholder,
                  colored: false,
                )
              else
                SizedBox(
                  width: m.px(76),
                  height: m.px(48),
                  child: Stack(
                    children: <Widget>[
                      for (final (i, game) in top.indexed)
                        Positioned(
                          left: m.px((top.length - 1 - i) * 14),
                          child: Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(m.px(14)),
                              border: Border.all(
                                color: LobbyProtoStyle.surface,
                                width: m.px(2),
                              ),
                            ),
                            child: LobbyGameCover(
                              game: game,
                              size: 44,
                              radius: 12,
                              showTitle: false,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              SizedBox(width: m.px(12)),
              Expanded(
                child: MosiText(
                  PhoneMyGamesText.title,
                  style: LobbyProtoStyle.text(
                    m.px(17),
                    weight: FontWeight.w900,
                    locale: locale,
                  ),
                ),
              ),
              if (games.isNotEmpty) LobbyCountBadge(count),
            ],
          ),
        ),
      ),
    );
  }
}
