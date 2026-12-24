import 'package:flutter/material.dart';
import 'package:game_kit/mosi_ui/mosi_game_art.dart';
import 'package:project00/platform/home/newgui/common/lobby_canvas.dart';
import 'package:project00/platform/home/newgui/common/lobby_collection_strings.dart';
import 'package:project00/platform/home/newgui/common/lobby_models.dart';
import 'package:project00/platform/theme/lobby_prototype_style.dart';

/// 시안의 정사각 표지입니다. 구체·대기 화면·결제 화면이 모두 이 표지를 씁니다.
class LobbyGameCover extends StatelessWidget {
  const LobbyGameCover({
    super.key,
    required this.game,
    required this.size,
    this.radius = 28,
    this.titleSize = 40,
    this.selected = false,
    this.showTitle = true,
    this.showPrice = false,
    this.ringWidth = 0,
    this.shadow,
  });

  final LobbyGameView game;

  /// 시안 기준 한 변의 길이입니다.
  final double size;
  final double radius;
  final double titleSize;

  /// 가운데로 올라온 표지인지입니다. 흰 테두리와 보라 띠가 붙습니다.
  final bool selected;
  final bool showTitle;
  final bool showPrice;

  /// 직접 지정하는 테두리 두께입니다. 0이면 [selected]를 따릅니다.
  final double ringWidth;
  final List<BoxShadow>? shadow;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    final locale = Localizations.maybeLocaleOf(context);
    final side = m.px(size);
    final double ring = ringWidth > 0 ? ringWidth : (selected ? 4.0 : 0.0);
    return Container(
      width: side,
      height: side,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(m.px(radius)),
        boxShadow:
            shadow ??
            <BoxShadow>[
              if (selected)
                BoxShadow(
                  color: LobbyProtoStyle.primary.withValues(alpha: .38),
                  blurRadius: m.px(44),
                  offset: Offset(0, m.px(20)),
                )
              else
                BoxShadow(
                  color: LobbyProtoStyle.ink.withValues(alpha: .22),
                  blurRadius: m.px(36),
                  offset: Offset(0, m.px(16)),
                ),
            ],
      ),
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          ClipRRect(
            borderRadius: BorderRadius.circular(m.px(radius)),
            child: ColoredBox(
              color: LobbyProtoStyle.darkSurface,
              child: Stack(
                fit: StackFit.expand,
                children: <Widget>[
                  _artwork(side),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.center,
                        colors: <Color>[
                          Colors.black.withValues(alpha: .6),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                  if (showTitle)
                    Positioned(
                      left: m.px(18),
                      right: m.px(18),
                      top: m.px(16),
                      child: Text(
                        game.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style:
                            LobbyProtoStyle.title(
                              m.px(titleSize),
                              color: LobbyProtoStyle.surface,
                              height: 1.05,
                              locale: locale,
                              letterSpacing: 0,
                            ).copyWith(
                              shadows: <Shadow>[
                                Shadow(
                                  color: Colors.black.withValues(alpha: .5),
                                  blurRadius: m.px(6),
                                  offset: Offset(0, m.px(2)),
                                ),
                              ],
                            ),
                      ),
                    ),
                  if (showPrice && (game.owned || game.price != null))
                    Positioned(
                      right: m.px(14),
                      bottom: m.px(14),
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: m.px(14),
                          vertical: m.px(6),
                        ),
                        decoration: BoxDecoration(
                          color: game.owned
                              ? LobbyProtoStyle.success
                              : LobbyProtoStyle.primary,
                          borderRadius: BorderRadius.circular(m.px(999)),
                          boxShadow: <BoxShadow>[
                            BoxShadow(
                              color: LobbyProtoStyle.ink.withValues(alpha: .25),
                              blurRadius: m.px(16),
                              offset: Offset(0, m.px(6)),
                            ),
                          ],
                        ),
                        child: Text(
                          game.owned ? PhoneStoreText.owned : game.price!,
                          style: LobbyProtoStyle.text(
                            m.px(15),
                            weight: FontWeight.w700,
                            color: LobbyProtoStyle.surface,
                            locale: locale,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          if (ring > 0)
            IgnorePointer(
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(m.px(radius)),
                  border: Border.all(
                    color: LobbyProtoStyle.surface,
                    width: m.px(ring),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _artwork(double side) {
    if (game.imageUrl.isNotEmpty) {
      return Image.network(
        game.imageUrl,
        fit: BoxFit.cover,
        errorBuilder: (context, _, _) => _fallback(side),
      );
    }
    return _fallback(side);
  }

  Widget _fallback(double side) => FittedBox(
    fit: BoxFit.cover,
    child: MosiGameCover(gameId: game.id, width: side, displayName: game.name),
  );
}

/// 구체에서 게임이 없는 자리를 채우는 빈 판입니다.
class LobbyBlankTile extends StatelessWidget {
  const LobbyBlankTile({super.key, this.radius = 28});

  final double radius;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: LobbyProtoStyle.surfaceA(.8),
        borderRadius: BorderRadius.circular(m.px(radius)),
        border: Border.all(color: LobbyProtoStyle.primaryA(.10)),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: LobbyProtoStyle.primaryA(.08),
            blurRadius: m.px(30),
            offset: Offset(0, m.px(10)),
          ),
        ],
      ),
    );
  }
}
