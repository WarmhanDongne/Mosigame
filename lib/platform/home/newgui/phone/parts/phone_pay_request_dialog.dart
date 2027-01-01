import 'package:game_kit/sound/app_sounds.dart';
import 'package:flutter/material.dart';
import 'package:game_kit/mosi_ui/mosi_text.dart';
import 'package:project00/platform/home/newgui/common/lobby_canvas.dart';
import 'package:project00/platform/home/newgui/common/lobby_collection_strings.dart';
import 'package:project00/platform/home/newgui/common/lobby_game_cover.dart';
import 'package:project00/platform/home/newgui/common/lobby_modal.dart';
import 'package:project00/platform/home/newgui/common/lobby_models.dart';
import 'package:project00/platform/home/newgui/common/lobby_strings.dart';
import 'package:project00/platform/theme/lobby_prototype_style.dart';

/// 태블릿이 보낸 결제 요청을 휴대폰에 띄웁니다. 결제하겠다고 하면 true입니다.
///
/// 결제 수단은 받지 않습니다. 실제 결제는 앱스토어 결제창이 맡습니다.
Future<bool> showPhonePayRequest(
  BuildContext context, {
  required LobbyGameView game,
}) async =>
    await showLobbyModal<bool>(
      context: context,
      builder: (_) => PhonePayRequestDialog(game: game),
      barrierDismissible: false,
      openSound: AppSounds.notify,
    ) ??
    false;

class PhonePayRequestDialog extends StatelessWidget {
  const PhonePayRequestDialog({super.key, required this.game});

  final LobbyGameView game;

  @override
  Widget build(BuildContext context) {
    final price = game.price;
    return LobbyModalCard(
      semanticLabel: LobbyPayerText.requestTitle,
      child: Builder(
        builder: (context) {
          final m = LobbyMetrics.of(context);
          final locale = Localizations.maybeLocaleOf(context);
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              LobbyGameCover(game: game, size: 148, radius: 26, titleSize: 24),
              SizedBox(height: m.px(18)),
              LobbyModalHeading(
                title: LobbyPayerText.requestTitle,
                message: LobbyPayerText.requestSub,
              ),
              SizedBox(height: m.px(14)),
              MosiText(
                price == null ? game.name : '${game.name} · $price',
                textAlign: TextAlign.center,
                style: LobbyProtoStyle.text(
                  m.px(19),
                  weight: FontWeight.w900,
                  color: LobbyProtoStyle.primary,
                  locale: locale,
                ),
              ),
              LobbyModalActions(
                primaryKey: const ValueKey('phone-pay-request-accept'),
                primaryLabel: TabletLobbyText.payTitle,
                onPrimary: () => Navigator.of(context).pop(true),
                secondaryKey: const ValueKey('phone-pay-request-later'),
                secondaryLabel: LobbyPayerText.later,
                onSecondary: () => Navigator.of(context).pop(false),
              ),
            ],
          );
        },
      ),
    );
  }
}
