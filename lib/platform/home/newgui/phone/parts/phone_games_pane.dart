import 'dart:async';

import 'package:flutter/material.dart';
import 'package:game_kit/mosi_ui/mosi_motion.dart';
import 'package:game_kit/mosi_ui/mosi_pressable.dart';
import 'package:game_kit/mosi_ui/mosi_text.dart';
import 'package:project00/platform/home/collection/lobby_progress.dart';
import 'package:project00/platform/home/newgui/common/lobby_canvas.dart';
import 'package:project00/platform/home/newgui/common/lobby_collection_parts.dart';
import 'package:project00/platform/home/newgui/common/lobby_collection_strings.dart';
import 'package:project00/platform/home/newgui/common/lobby_game_cover.dart';
import 'package:project00/platform/home/newgui/common/lobby_models.dart';
import 'package:project00/platform/home/newgui/common/lobby_strings.dart';
import 'package:project00/platform/home/newgui/common/phone_home_strings.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_game_rules.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_stage_parts.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_store_pane.dart';
import 'package:project00/platform/theme/lobby_phone_tokens.dart';
import 'package:project00/platform/theme/lobby_prototype_style.dart';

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

  List<LobbyGameView> get all => <LobbyGameView>[...mine, ...more];
}

/// 가진 게임과 아직 없는 게임의 표지입니다. 누르면 그 표지의 자리를 함께 알립니다.
class PhoneGamesPane extends StatelessWidget {
  const PhoneGamesPane({super.key, required this.games, required this.onOpen});

  final List<LobbyGameView> games;
  final void Function(LobbyGameView game, Rect cover) onOpen;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    if (games.isEmpty) {
      return Padding(
        padding: EdgeInsets.only(top: m.px(120)),
        child: const LobbyLoadingNote(),
      );
    }
    return Column(
      children: <Widget>[
        for (var i = 0; i < games.length; i += 2)
          Padding(
            padding: EdgeInsets.only(bottom: m.px(18)),
            child: PhoneRise(
              index: i ~/ 2,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Expanded(
                    child: _GameTile(game: games[i], onOpen: onOpen),
                  ),
                  SizedBox(width: m.px(14)),
                  Expanded(
                    child: i + 1 < games.length
                        ? _GameTile(game: games[i + 1], onOpen: onOpen)
                        : const SizedBox.shrink(),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _GameTile extends StatelessWidget {
  const _GameTile({required this.game, required this.onOpen});

  final LobbyGameView game;
  final void Function(LobbyGameView game, Rect cover) onOpen;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    final locale = Localizations.maybeLocaleOf(context);
    final tag = game.owned
        ? PhoneHomeText.ownedGame
        : game.price ?? PhoneStoreText.comingSoon;
    return MosiPressable(
      key: ValueKey<String>('phone-game-${game.id}'),
      onPressed: () {
        final tile = mosiOriginOf(context)!;
        onOpen(game, tile.topLeft & Size.square(tile.width));
      },
      semanticLabel: '${PhoneHomeText.seeGame(game.name)}, $tag',
      haptic: true,
      builder: (context, pressed) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          AspectRatio(
            aspectRatio: 1,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(m.px(24)),
              child: Stack(
                fit: StackFit.expand,
                children: <Widget>[
                  LobbyCoverArtwork(game: game),
                  Positioned(
                    right: m.px(10),
                    bottom: m.px(10),
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: m.px(11),
                        vertical: m.px(4),
                      ),
                      decoration: BoxDecoration(
                        color: game.owned || game.price == null
                            ? LobbyProtoStyle.surface
                            : LobbyProtoStyle.primary,
                        borderRadius: BorderRadius.circular(m.px(14)),
                      ),
                      child: MosiText(
                        tag,
                        style: LobbyProtoStyle.text(
                          m.px(14),
                          weight: FontWeight.w700,
                          color: game.owned
                              ? LobbyProtoStyle.primaryDeep
                              : game.price == null
                              ? LobbyProtoStyle.textBody
                              : LobbyProtoStyle.surface,
                          locale: locale,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(height: m.px(8)),
          MosiText(
            game.name,
            style: LobbyProtoStyle.text(
              m.px(17),
              weight: FontWeight.w700,
              locale: locale,
            ),
          ),
          MosiText(
            game.description,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: LobbyProtoStyle.text(
              m.px(14),
              color: LobbyProtoStyle.textBody,
              height: 1.4,
              locale: locale,
            ),
          ),
        ],
      ),
    );
  }
}

/// 누른 표지가 그 자리에서 커지며 바뀌는 게임 설명입니다.
class PhoneGameDetail extends StatefulWidget {
  const PhoneGameDetail({
    super.key,
    required this.game,
    required this.from,
    required this.onBack,
    this.onBuy,
  });

  final LobbyGameView game;

  /// 목록에서 표지가 있던 자리입니다(이 위젯의 왼쪽 위 기준).
  final Rect from;
  final VoidCallback onBack;
  final Future<LobbyCollectionResult> Function(LobbyGameView game)? onBuy;

  @override
  State<PhoneGameDetail> createState() => _PhoneGameDetailState();
}

class _PhoneGameDetailState extends State<PhoneGameDetail> {
  bool _buying = false;

  Future<void> _buy() async {
    final buy = widget.onBuy;
    if (_buying || buy == null) return;
    setState(() => _buying = true);
    final result = await buy(widget.game);
    if (!mounted) return;
    setState(() => _buying = false);
    sayPhoneBuyResult(context, result);
  }

  @override
  Widget build(BuildContext context) {
    final stage = PhoneStage.of(context);
    final m = stage.m;
    final locale = Localizations.maybeLocaleOf(context);
    final game = widget.game;
    final price = game.owned ? null : game.price;
    final cover = Rect.fromLTWH(
      m.px(20),
      m.px(stage.top(142)),
      m.size.width - m.px(40),
      m.px(204),
    );
    return Stack(
      key: const ValueKey('phone-game-detail'),
      children: <Widget>[
        TweenAnimationBuilder<double>(
          tween: Tween<double>(begin: 0, end: 1),
          duration: MosiMotion.of(context, PhoneLobbySpec.rise),
          curve: PhoneLobbySpec.curve,
          child: LobbyCoverArtwork(game: game),
          builder: (context, t, child) => Positioned.fromRect(
            rect: Rect.lerp(widget.from, cover, t)!,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(m.px(24 + 12 * t)),
              child: child,
            ),
          ),
        ),
        Positioned(
          left: m.px(22),
          right: m.px(22),
          top: m.px(stage.top(356)),
          bottom: m.px(stage.fromBottom(88)),
          child: SingleChildScrollView(
            child: PhoneRise(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  MosiFitText(
                    game.name,
                    alignment: Alignment.centerLeft,
                    style: LobbyProtoStyle.text(
                      m.px(40),
                      weight: FontWeight.w900,
                      height: 1.3,
                      letterSpacing: m.px(-1.8),
                      locale: locale,
                    ),
                  ),
                  MosiText(
                    '${PhoneLobbyText.players(game.players)} · '
                    '${PhoneLobbyText.minutes(game.playTime)}',
                    style: LobbyProtoStyle.text(
                      m.px(16),
                      color: LobbyProtoStyle.textBody,
                      height: 1.5,
                      locale: locale,
                    ),
                  ),
                  PhoneGameRules(
                    game: game,
                    color: LobbyProtoStyle.ink,
                    accent: LobbyProtoStyle.primary,
                  ),
                  SizedBox(height: m.px(12)),
                ],
              ),
            ),
          ),
        ),
        Positioned(
          left: m.px(16),
          right: m.px(16),
          bottom: m.px(stage.fromBottom(16)),
          child: PhoneRise(
            index: 2,
            child: Row(
              children: <Widget>[
                Expanded(
                  flex: 2,
                  child: PhonePill(
                    key: const ValueKey('phone-game-detail-back'),
                    label: PhoneHomeText.toList,
                    onPressed: widget.onBack,
                    background: PhoneLobbySpec.card,
                    foreground: LobbyProtoStyle.ink,
                  ),
                ),
                if (price != null) ...<Widget>[
                  SizedBox(width: m.px(10)),
                  Expanded(
                    flex: 3,
                    child: PhonePill(
                      key: const ValueKey('phone-game-detail-buy'),
                      label: PhoneHomeText.buyFor(price),
                      onPressed: _buying || widget.onBuy == null
                          ? null
                          : () => unawaited(_buy()),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}
