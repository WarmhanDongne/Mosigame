import 'dart:async';

import 'package:flutter/material.dart';
import 'package:game_kit/core/constants/room_character.dart';
import 'package:game_kit/mosi_ui/mosi_alert.dart';
import 'package:game_kit/mosi_ui/mosi_text.dart';
import 'package:game_kit/sound/app_sounds.dart';
import 'package:game_kit/sound/sound_effects.dart';
import 'package:project00/platform/home/collection/lobby_progress.dart';
import 'package:project00/platform/home/newgui/common/lobby_canvas.dart';
import 'package:project00/platform/home/newgui/common/lobby_collection_parts.dart';
import 'package:project00/platform/home/newgui/common/lobby_collection_strings.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_stage_parts.dart';
import 'package:project00/platform/theme/lobby_collection_tokens.dart';
import 'package:project00/platform/theme/lobby_phone_tokens.dart';
import 'package:project00/platform/theme/lobby_prototype_style.dart';

/// 구매 결과를 알림으로 보여 줍니다. 캐릭터와 게임이 함께 씁니다.
void sayPhoneBuyResult(BuildContext context, LobbyCollectionResult result) {
  void say(String message, MosiAlertKind kind) =>
      MosiAlert.show(context, message, kind: kind);
  switch (result) {
    case LobbyCollectionResult.done:
      SoundEffects.play(context, AppSounds.buy);
      say(PhoneStoreText.bought, MosiAlertKind.done);
    case LobbyCollectionResult.unavailable:
      say(PhoneStoreText.buyLater, MosiAlertKind.news);
    case LobbyCollectionResult.failed:
      say(PhoneStoreText.buyFailed, MosiAlertKind.failed);
    case LobbyCollectionResult.canceled:
      break;
  }
}

/// 상점에서 파는 캐릭터 여덟입니다. 게임은 '게임'에서 삽니다.
class PhoneStorePane extends StatefulWidget {
  const PhoneStorePane({
    super.key,
    required this.collection,
    required this.characterId,
    required this.onBuy,
    required this.onUse,
    this.prices = const <String, String>{},
  });

  final LobbyCollection collection;

  /// 지금 프로필로 쓰는 캐릭터입니다.
  final String characterId;
  final Future<LobbyCollectionResult> Function(String characterId)? onBuy;
  final ValueChanged<String>? onUse;

  /// 스토어에서 읽은 가격 표기입니다. 없으면 '준비 중'으로 보입니다.
  final Map<String, String> prices;

  @override
  State<PhoneStorePane> createState() => _PhoneStorePaneState();
}

class _PhoneStorePaneState extends State<PhoneStorePane> {
  String? _buying;

  Future<void> _buy(String id) async {
    final buy = widget.onBuy;
    if (_buying != null || buy == null) return;
    setState(() => _buying = id);
    final result = await buy(id);
    if (!mounted) return;
    setState(() => _buying = null);
    sayPhoneBuyResult(context, result);
  }

  void _use(String id) {
    widget.onUse?.call(id);
    MosiAlert.show(
      context,
      PhoneStoreText.profileChanged,
      kind: MosiAlertKind.done,
    );
  }

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    return Column(
      children: <Widget>[
        for (var i = 0; i < storeCharacters.length; i += 2)
          Padding(
            padding: EdgeInsets.only(bottom: m.px(14)),
            child: PhoneRise(
              index: i ~/ 2,
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Expanded(child: _card(m, i)),
                    SizedBox(width: m.px(14)),
                    Expanded(child: _card(m, i + 1)),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _card(LobbyMetrics m, int index) {
    final locale = Localizations.maybeLocaleOf(context);
    final character = storeCharacters[index];
    final price = widget.prices[character.id];
    final owned = widget.collection.owned.contains(character.id);
    final using = owned && character.id == widget.characterId;
    return Container(
      key: ValueKey<String>('phone-store-${character.id}'),
      padding: EdgeInsets.all(m.px(10)),
      decoration: BoxDecoration(
        color: PhoneLobbySpec.card,
        borderRadius: BorderRadius.circular(m.px(PhoneLobbySpec.cardRadius)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Container(
            height: m.px(134),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: LobbyCollectionSpec.tint(character.id),
              borderRadius: BorderRadius.circular(m.px(20)),
            ),
            child: LobbyCharacterFace(character: character, diameter: 128),
          ),
          SizedBox(height: m.px(9)),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: m.px(6)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                MosiText(
                  character.localizedLabel,
                  style: LobbyProtoStyle.text(
                    m.px(17),
                    weight: FontWeight.w700,
                    locale: locale,
                  ),
                ),
                MosiText(
                  PhoneStoreText.traits[index],
                  style: LobbyProtoStyle.text(
                    m.px(14),
                    color: LobbyProtoStyle.textBody,
                    height: 1.4,
                    locale: locale,
                  ),
                ),
              ],
            ),
          ),
          const Spacer(),
          SizedBox(height: m.px(9)),
          if (using)
            PhonePill(
              label: LobbyChallengeText.using,
              onPressed: null,
              height: 46,
              fontSize: PhoneLobbySpec.buttonTextSmall,
              padding: 10,
              background: LobbyProtoStyle.successSoft,
              foreground: LobbyProtoStyle.successText,
            )
          else if (owned)
            PhonePill(
              key: ValueKey<String>('phone-store-use-${character.id}'),
              label: PhoneStoreText.use,
              onPressed: () => _use(character.id),
              height: 46,
              fontSize: PhoneLobbySpec.buttonTextSmall,
              padding: 10,
              background: LobbyProtoStyle.surface,
              foreground: LobbyProtoStyle.primaryDeep,
            )
          else
            PhonePill(
              key: ValueKey<String>('phone-store-buy-${character.id}'),
              label: price ?? PhoneStoreText.comingSoon,
              semanticLabel: price == null
                  ? null
                  : '${character.localizedLabel} ${PhoneStoreText.buy} $price',
              onPressed: price == null || _buying != null
                  ? null
                  : () => unawaited(_buy(character.id)),
              height: 46,
              fontSize: PhoneLobbySpec.buttonTextSmall,
              padding: 10,
              background: price == null
                  ? LobbyProtoStyle.surface
                  : LobbyProtoStyle.primary,
              foreground: price == null
                  ? LobbyProtoStyle.textMuted
                  : LobbyProtoStyle.surface,
            ),
        ],
      ),
    );
  }
}
