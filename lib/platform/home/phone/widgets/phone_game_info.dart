import 'package:flutter/material.dart';
import 'package:game_kit/localization/game_locale.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:game_kit/mosi_ui/mosi_game_art.dart';
import 'package:game_kit/mosi_ui/mosi_pressable.dart';
import 'package:project00/platform/home/gamelist/models/game_info.dart';
import 'package:project00/platform/home/gamelist/widgets/game_metadata_badge.dart';
import 'package:project00/platform/theme/platform_paints.dart';
import 'package:project00/platform/theme/platform_ui_dimensions.dart';

//=======================휴대폰 게임 표지·설명==============================
// 대기화면 C안: 흰 시트의 그룹 게임 표지를 누르면 같은 시트가 넓어지며
// 그 게임의 설명이 나옵니다. 표지 칸과 설명 패널은 대기실 밖(홈의 보유 게임
// 등)에서도 그대로 쓸 수 있게 GameInfo와 현재 인원만 받습니다.

/// 게임을 [playerCount]명으로 시작할 수 있는지입니다.
extension GameInfoPlayerFit on GameInfo {
  /// 시작까지 더 필요한 인원입니다. 0이면 지금 인원으로 할 수 있습니다.
  int playersNeeded(int playerCount) =>
      minPlayers > playerCount ? minPlayers - playerCount : 0;

  /// 최대 인원을 넘었는지입니다.
  bool tooManyPlayers(int playerCount) =>
      maxPlayers > 0 && playerCount > maxPlayers;
}

/// 누를 수 있는 그룹 게임 표지 한 칸입니다(표지 + 이름).
///
/// 지금 인원으로 시작할 수 없는 게임은 흐리게 두고 몇 명부터인지 적습니다.
class PhoneGameCoverTile extends StatelessWidget {
  const PhoneGameCoverTile({
    super.key,
    required this.game,
    required this.playerCount,
    required this.onTap,
  });

  final GameInfo game;
  final int playerCount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context);
    final name = game.localizedName(locale);
    final short = game.playersNeeded(playerCount) > 0;
    final navy = context.mosiColor(MosiColors.navy);
    return MosiPressable(
      onPressed: onTap,
      semanticLabel: GameLocale.select(
        ko: '$name 설명 보기',
        en: 'View $name details',
        zhHans: '查看$name说明',
        zhHant: '查看$name說明',
      ),
      builder: (context, pressed) => AnimatedSlide(
        // 통일안 누름 규칙: 눌리는 동안 살짝 가라앉습니다.
        offset: pressed ? const Offset(0, 0.02) : Offset.zero,
        duration: pressed ? MosiMotion.press : MosiMotion.release,
        curve: MosiMotion.curve,
        child: Opacity(
          opacity: short ? .55 : 1,
          child: LayoutBuilder(
            builder: (context, constraints) => Column(
              children: [
                MosiGameCover(
                  gameId: game.id,
                  width: constraints.maxWidth - 3,
                  shadow: 3,
                  shadowColor: PlatformPaints.resolve(
                    MosiColorTheme.of(context),
                    MosiColors.ink,
                  ),
                  fallbackName: game.name,
                  fallbackImageUrl: game.imageUrl,
                  displayName: name,
                  englishName: game.englishName,
                ),
                const SizedBox(height: 6),
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: MosiFonts.sans(
                    size: PlatformUiDimensions.text12,
                    weight: FontWeight.w700,
                    color: navy,
                  ),
                ),
                if (short)
                  Text(
                    GameLocale.select(
                      ko: '${game.minPlayers}명부터',
                      en: '${game.minPlayers}+ players',
                      zhHans: '${game.minPlayers} 人起',
                      zhHant: '${game.minPlayers} 人起',
                    ),
                    maxLines: 1,
                    style: MosiFonts.sans(
                      size: PlatformUiDimensions.text11,
                      weight: FontWeight.w700,
                      color: context.mosiColor(MosiColors.violet),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 게임 하나의 설명 패널입니다. 표지·이름·시간·인원, 지금 인원으로 시작할
/// 수 있는지, 진행 방법을 차례로 보여 줍니다.
class PhoneGameInfoPanel extends StatelessWidget {
  const PhoneGameInfoPanel({
    super.key,
    required this.game,
    required this.playerCount,
    required this.onClose,
    this.padding = EdgeInsets.zero,
  });

  final GameInfo game;
  final int playerCount;
  final VoidCallback onClose;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context);
    final name = game.localizedName(locale);
    final rules = game.localizedRulesFor(locale).trim();
    final description = game.localizedDescription(locale).trim();
    final howTo = rules.isNotEmpty ? rules : description;
    final navy = context.mosiColor(MosiColors.navy);
    final muted = context.mosiColor(MosiColors.muted);
    return ListView(
      key: ValueKey('phone-game-info-${game.id}'),
      padding: padding,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                GameLocale.select(
                  ko: '게임 설명',
                  en: 'About this game',
                  zhHans: '游戏说明',
                  zhHant: '遊戲說明',
                ),
                style: MosiFonts.sans(
                  size: PlatformUiDimensions.text13,
                  weight: FontWeight.w700,
                  color: muted,
                ),
              ),
            ),
            MosiButton(
              key: const Key('phone-game-info-close'),
              label: GameLocale.select(
                ko: '닫기',
                en: 'Close',
                zhHans: '关闭',
                zhHant: '關閉',
              ),
              leading: Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 20,
                color: navy,
              ),
              background: context.mosiColor(MosiColors.white),
              height: PlatformUiDimensions.buttonHeight44,
              fontSize: PlatformUiDimensions.text14,
              shadowOffset: 3,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              onPressed: onClose,
            ),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 88,
              child: MosiGameCover(
                gameId: game.id,
                width: 84,
                shadow: 4,
                shadowColor: PlatformPaints.resolve(
                  MosiColorTheme.of(context),
                  MosiColors.ink,
                ),
                fallbackName: game.name,
                fallbackImageUrl: game.imageUrl,
                displayName: name,
                englishName: game.englishName,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    key: const Key('phone-game-info-name'),
                    maxLines: 2,
                    style: MosiFonts.sans(
                      size: PlatformUiDimensions.text22,
                      weight: FontWeight.w700,
                      color: navy,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      if (game.playTime > 0)
                        GameMetadataBadge(
                          type: GameMetadataBadgeType.playTime,
                          value: '${game.playTime}',
                          color: navy,
                          height: 28,
                        ),
                      if (game.minPlayers > 0)
                        GameMetadataBadge(
                          type: GameMetadataBadgeType.players,
                          value: formatGamePlayerRangeValue(game),
                          color: navy,
                          height: 28,
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  PhoneGamePlayerFitNotice(
                    game: game,
                    playerCount: playerCount,
                  ),
                ],
              ),
            ),
          ],
        ),
        if (howTo.isNotEmpty) ...[
          const SizedBox(height: 18),
          Divider(
            height: 2,
            thickness: 2,
            color: PlatformPaints.resolve(
              MosiColorTheme.of(context),
              PlatformPaints.divider,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            GameLocale.select(
              ko: '어떻게 하나요',
              en: 'How to play',
              zhHans: '怎么玩',
              zhHant: '怎麼玩',
            ),
            style: MosiFonts.sans(
              size: PlatformUiDimensions.text16,
              weight: FontWeight.w700,
              color: navy,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            mosiKeepWords(howTo),
            key: const Key('phone-game-info-how-to'),
            style: MosiFonts.sans(
              size: PlatformUiDimensions.text14,
              color: muted,
              height: 1.6,
            ),
          ),
        ],
      ],
    );
  }
}

/// 지금 인원으로 게임을 시작할 수 있는지 한 줄로 알려 줍니다.
class PhoneGamePlayerFitNotice extends StatelessWidget {
  const PhoneGamePlayerFitNotice({
    super.key,
    required this.game,
    required this.playerCount,
  });

  final GameInfo game;
  final int playerCount;

  @override
  Widget build(BuildContext context) {
    final needed = game.playersNeeded(playerCount);
    final tooMany = game.tooManyPlayers(playerCount);
    final ok = needed == 0 && !tooMany;
    final text = needed > 0
        ? GameLocale.select(
            ko: '지금 $playerCount명 · $needed명 더 있어야 시작할 수 있어요',
            en: '$playerCount now · needs $needed more to start',
            zhHans: '现在 $playerCount 人 · 还需要 $needed 人才能开始',
            zhHant: '現在 $playerCount 人 · 還需要 $needed 人才能開始',
          )
        : tooMany
        ? GameLocale.select(
            ko: '지금 $playerCount명 · 최대 ${game.maxPlayers}명까지 할 수 있어요',
            en: '$playerCount now · up to ${game.maxPlayers} players',
            zhHans: '现在 $playerCount 人 · 最多 ${game.maxPlayers} 人',
            zhHant: '現在 $playerCount 人 · 最多 ${game.maxPlayers} 人',
          )
        : GameLocale.select(
            ko: '지금 $playerCount명 · 바로 할 수 있어요',
            en: '$playerCount now · ready to play',
            zhHans: '现在 $playerCount 人 · 可以直接开始',
            zhHant: '現在 $playerCount 人 · 可以直接開始',
          );
    final theme = MosiColorTheme.of(context);
    final foreground = ok
        ? PlatformPaints.resolve(theme, PlatformPaints.authSuccessText)
        : PlatformPaints.resolve(theme, PlatformPaints.authDanger);
    final background = ok
        ? PlatformPaints.resolve(theme, PlatformPaints.authSuccessSoft)
        : PlatformPaints.resolve(theme, PlatformPaints.authDangerSoft);
    return Container(
      key: const Key('phone-game-info-fit'),
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        mosiKeepWords(text),
        style: MosiFonts.sans(
          size: PlatformUiDimensions.text13,
          weight: FontWeight.w700,
          color: foreground,
          height: 1.4,
        ),
      ),
    );
  }
}
