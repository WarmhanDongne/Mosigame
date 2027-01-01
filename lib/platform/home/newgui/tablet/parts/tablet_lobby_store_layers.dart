import 'package:flutter/material.dart';
import 'package:game_kit/mosi_ui/mosi_text.dart';
import 'package:project00/platform/home/newgui/common/lobby_canvas.dart';
import 'package:project00/platform/home/newgui/common/lobby_collection_strings.dart';
import 'package:project00/platform/home/newgui/common/lobby_controls.dart';
import 'package:project00/platform/home/newgui/common/lobby_models.dart';
import 'package:project00/platform/home/newgui/common/lobby_strings.dart';
import 'package:project00/platform/theme/lobby_prototype_style.dart';

/// 상점 화면의 제목과 아래 요약입니다. 표지는 구 위에 놓입니다.
class TabletLobbyStoreLayer extends StatelessWidget {
  const TabletLobbyStoreLayer({
    super.key,
    required this.game,
    required this.onBuy,
    required this.onDetail,
    required this.onBack,
  });

  final LobbyGameView game;
  final VoidCallback onBuy;
  final VoidCallback onDetail;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    final locale = Localizations.maybeLocaleOf(context);
    return Stack(
      children: <Widget>[
        Positioned(
          left: m.px(48),
          top: m.px(32),
          child: Row(
            children: <Widget>[
              MosiText(
                TabletLobbyText.storeTitle,
                style: LobbyProtoStyle.text(
                  m.px(28),
                  weight: FontWeight.w900,
                  letterSpacing: m.px(-.6),
                  locale: locale,
                ),
              ),
              SizedBox(width: m.px(18)),
              MosiText(
                TabletLobbyText.onSale,
                style: LobbyProtoStyle.text(
                  m.px(16),
                  color: LobbyProtoStyle.textMuted,
                  locale: locale,
                ),
              ),
            ],
          ),
        ),
        Positioned(
          right: m.px(40),
          bottom: m.px(34),
          child: LobbyGlassPanel(
            radius: 32,
            shadow: LobbyProtoStyle.floatShadow(m.scale),
            padding: EdgeInsets.fromLTRB(
              m.px(28),
              m.px(16),
              m.px(16),
              m.px(16),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    MosiText(
                      TabletLobbyText.picked,
                      style: LobbyProtoStyle.text(
                        m.px(15),
                        color: LobbyProtoStyle.textSubtle,
                        locale: locale,
                      ),
                    ),
                    SizedBox(height: m.px(2)),
                    MosiText(
                      game.name,
                      style: LobbyProtoStyle.title(m.px(52), locale: locale),
                    ),
                    SizedBox(height: m.px(4)),
                    MosiText(
                      game.owned
                          ? PhoneStoreText.owned
                          : game.price ?? PhoneStoreText.comingSoon,
                      style: LobbyProtoStyle.text(
                        m.px(game.owned || game.price == null ? 26 : 40),
                        weight: FontWeight.w900,
                        color: game.owned
                            ? LobbyProtoStyle.successText
                            : LobbyProtoStyle.primary,
                        height: 1.15,
                        locale: locale,
                      ),
                    ),
                  ],
                ),
                SizedBox(width: m.px(20)),
                IntrinsicWidth(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      // 이미 가진 게임은 살 수 없으므로 설명 보기만 둡니다.
                      if (!game.owned) ...<Widget>[
                        LobbyPrimaryButton(
                          key: const ValueKey('lobby-store-buy'),
                          label: TabletLobbyText.buy,
                          onPressed: game.price == null ? null : onBuy,
                          height: 80,
                          radius: 26,
                          fontSize: 30,
                          horizontalPadding: 28,
                          letterSpacing: 1,
                          fontWeight: FontWeight.w900,
                          icon: Icon(
                            Icons.shopping_bag_outlined,
                            size: m.px(28),
                            color: LobbyProtoStyle.surface,
                          ),
                        ),
                        SizedBox(height: m.px(8)),
                      ],
                      LobbyGhostButton(
                        label: TabletLobbyText.seeInfo,
                        semanticLabel: TabletLobbyText.infoLabel(game.name),
                        onPressed: onDetail,
                        radius: 18,
                        fontSize: 16,
                        icon: Icon(
                          Icons.menu_book_outlined,
                          size: m.px(18),
                          color: LobbyProtoStyle.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        Positioned(
          left: m.px(48),
          bottom: m.px(40),
          child: LobbyPrimaryButton(
            key: const ValueKey('lobby-store-back'),
            label: TabletLobbyText.back,
            onPressed: onBack,
            horizontalPadding: 24,
            icon: Icon(
              Icons.chevron_left_rounded,
              size: m.px(20),
              color: LobbyProtoStyle.surface,
            ),
          ),
        ),
      ],
    );
  }
}
