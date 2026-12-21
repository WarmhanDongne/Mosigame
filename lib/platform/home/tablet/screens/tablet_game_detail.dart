import 'package:project00/platform/theme/platform_ui_effects.dart';
import 'package:project00/platform/theme/platform_ui_dimensions.dart';
import 'package:project00/platform/theme/platform_paints.dart';
import 'package:project00/platform/home/tablet/widgets/detail/game_presentation.dart';
import 'package:flutter/material.dart';
import 'package:game_kit/localization/game_locale.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:game_kit/mosi_ui/mosi_game_art.dart';
import 'package:project00/platform/home/gamelist/models/game_info.dart';
import 'package:project00/platform/home/gamelist/widgets/game_metadata_badge.dart';
import 'package:project00/platform/home/room/providers/room_provider.dart';
import 'package:project00/platform/home/tablet/widgets/detail/game_cinematic.dart';
import 'package:project00/platform/home/tablet/widgets/detail/game_detail_previews.dart';
import 'package:project00/platform/home/tablet/widgets/tablet_game_shelf.dart';

/// 로비 왼쪽에서만 교체되는 게임 소개입니다. 방 패널은 상위 로비가 유지합니다.
class TabletGameDetailContent extends StatefulWidget {
  const TabletGameDetailContent({
    super.key,
    required this.game,
    required this.roomProvider,
    this.onOpenTutorial,
  });
  final GameInfo game;
  final RoomProvider roomProvider;
  final VoidCallback? onOpenTutorial;
  @override
  State<TabletGameDetailContent> createState() =>
      _TabletGameDetailContentState();
}

class _TabletGameDetailContentState extends State<TabletGameDetailContent> {
  @override
  Widget build(BuildContext context) {
    final art = MosiGameArt.of(widget.game.id, fallbackName: widget.game.name);
    final theme = art.lobbyDetailTheme.resolve(context);
    final title = widget.game.localizedName(Localizations.localeOf(context));
    final locale = Localizations.localeOf(context);
    final range = gamePlayerRangeValue(widget.game, widget.roomProvider);
    final description = widget.game.effectiveTabletDescriptionFor(locale);

    return DefaultTextStyle(
      style: MosiFonts.sans(color: theme.fg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            style: MosiFonts.sans(
              size: PlatformUiDimensions.text32,
              weight: FontWeight.w700,
              color: theme.fg,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            key: const Key('tablet-game-detail-metadata'),
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (widget.game.playTime > 0)
                GameMetadataBadge(
                  type: GameMetadataBadgeType.playTime,
                  value: '${widget.game.playTime}',
                  color: theme.fg,
                ),
              if (range.isNotEmpty)
                GameMetadataBadge(
                  type: GameMetadataBadgeType.players,
                  value: range,
                  color: theme.fg,
                ),
            ],
          ),
          if (description.isNotEmpty) ...[
            const SizedBox(height: 8),
            // 세로 태블릿·큰 글자에서도 단어 단위로 세 줄 안에 맞춥니다.
            MosiBalancedText(
              description,
              maxLines: 3,
              style: MosiFonts.sans(
                size: PlatformUiDimensions.text15,
                // ELEVEN 크림 시안은 설명을 한 단계 옅은 글자로 칠합니다.
                color: widget.game.id == 'eleven' ? theme.fgDim : theme.fg,
              ),
            ),
          ],
          const SizedBox(height: 14),
          Expanded(
            child: Container(
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: theme.deep,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: PlatformPaints.resolve(
                    MosiColorTheme.of(context),
                    MosiColors.ink,
                  ),
                  width: 3,
                ),
              ),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  // 미리보기·구성품 대신 규칙을 1인칭 연출로 보여 줍니다.
                  _buildPreview(),
                  if (widget.onOpenTutorial != null)
                    Positioned(
                      right: 14,
                      bottom: 14,
                      child: _TutorialButton(
                        color: art.accent,
                        foregroundColor:
                            GamePresentationCatalog.find(
                              widget.game.id,
                            )?.tutorialForeground ??
                            PlatformPaints.resolve(
                              MosiColorTheme.of(context),
                              Colors.white,
                            ),
                        onPressed: widget.onOpenTutorial!,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPreview() {
    final scene =
        buildGameCinematic(widget.game.id) ??
        buildGamePlayPreview(widget.game.id);
    if (scene != null) {
      // 연출·미리보기는 상자에 맞춰 통째로 줄이는 그림이라 기기 글자 크기를
      // 따르지 않습니다. 따르면 정해진 칸을 넘어 글자가 잘립니다.
      return MediaQuery.withNoTextScaling(child: scene);
    }
    // 미리보기가 등록되지 않은 게임은 서버의 구성품 사진을 보여 줍니다.
    final url = widget.game.componentImageUrl;
    if (url.isNotEmpty) {
      return Image.network(
        url,
        key: const Key('game-component-artwork'),
        fit: BoxFit.contain,
        errorBuilder: (_, _, _) => const _PreviewUnavailable(),
      );
    }
    return const _PreviewUnavailable();
  }
}

/// 연출 상자 오른쪽 아래의 '게임 설명 전체 보기' 버튼입니다. 튜토리얼을 엽니다.
class _TutorialButton extends StatelessWidget {
  const _TutorialButton({
    required this.color,
    required this.foregroundColor,
    required this.onPressed,
  });

  final Color color;
  final Color foregroundColor;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final label = GameLocale.select(
      ko: '게임 설명 전체 보기',
      en: 'Full game guide',
      zhHans: '查看完整玩法',
      zhHant: '查看完整玩法',
    );
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          boxShadow: [
            BoxShadow(
              color: PlatformPaints.resolve(
                MosiColorTheme.of(context),
                MosiColors.ink,
              ),
              offset: PlatformUiEffects.shadow4x4,
            ),
          ],
        ),
        child: MosiPressSink(
          child: FilledButton.icon(
            key: const ValueKey('tablet-game-detail-tutorial'),
            onPressed: onPressed,
            style: FilledButton.styleFrom(
              minimumSize: const Size(0, 44),
              padding: const EdgeInsets.symmetric(horizontal: 18),
              backgroundColor: color,
              foregroundColor: foregroundColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              side: BorderSide(
                color: PlatformPaints.resolve(
                  MosiColorTheme.of(context),
                  MosiColors.ink,
                ),
                width: 3,
              ),
            ),
            icon: const Icon(Icons.menu_book_rounded, size: 20),
            label: Text(
              label,
              style: MosiFonts.sans(
                size: PlatformUiDimensions.text15,
                weight: FontWeight.w800,
                color: foregroundColor,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PreviewUnavailable extends StatelessWidget {
  const _PreviewUnavailable();

  @override
  Widget build(BuildContext context) {
    return Center(
      key: const Key('unknown-game-preview-artwork'),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.extension_outlined,
            color: PlatformPaints.resolve(
              MosiColorTheme.of(context),
              PlatformPaints.whiteAlpha99,
            ),
            size: 34,
          ),
          const SizedBox(height: 8),
          Text(
            GameLocale.select(
              ko: '게임 미리보기를 준비 중입니다.',
              en: 'The game preview is being prepared.',
              zhHans: '游戏预览正在准备中。',
              zhHant: '遊戲預覽正在準備中。',
            ),
            style: MosiFonts.sans(
              size: PlatformUiDimensions.text13,
              color: PlatformPaints.resolve(
                MosiColorTheme.of(context),
                PlatformPaints.whiteAlphaCC,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
