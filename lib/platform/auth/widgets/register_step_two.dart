import 'package:flutter/material.dart';
import 'package:game_kit/core/constants/room_character.dart';
import 'package:game_kit/localization/game_locale.dart';
import 'package:game_kit/mosi_ui/mosi_pressable.dart';
import 'package:project00/platform/auth/models/nickname_policy.dart';
import 'package:project00/platform/auth/widgets/auth_design.dart';
import 'package:project00/platform/home/newgui/common/lobby_canvas.dart';
import 'package:project00/platform/localization/platform_localizations.dart';
import 'package:project00/platform/theme/lobby_prototype_style.dart';
import 'package:project00/platform/theme/platform_input_style.dart';

/// 회원가입의 마지막 단계(프로필)입니다. 캐릭터와 닉네임을 정합니다.
class RegisterStepTwo extends StatelessWidget {
  const RegisterStepTwo({
    super.key,
    required this.nicknameController,
    required this.isLoading,
    required this.onPickProfileCharacter,
    required this.onSubmitted,
    this.profileCharacterId = defaultRoomCharacterId,
  });

  final TextEditingController nicknameController;
  final bool isLoading;
  final VoidCallback onPickProfileCharacter;
  final VoidCallback onSubmitted;
  final String profileCharacterId;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Center(child: _character(m, context.l10n.editProfile)),
        SizedBox(height: m.px(16)),
        MosiLabeledField(
          label: context.l10n.nickname,
          hint: GameLocale.select(
            ko: '최대 $nicknameMaxLength자',
            en: 'Up to $nicknameMaxLength characters',
            zhHans: '最多 $nicknameMaxLength 个字符',
            zhHant: '最多 $nicknameMaxLength 個字元',
          ),
          child: TextField(
            key: const Key('register-nickname-field'),
            controller: nicknameController,
            enabled: !isLoading,
            maxLength: nicknameMaxLength,
            onSubmitted: isLoading ? null : (_) => onSubmitted(),
            style: platformFieldTextStyle(context, scale: m.scale),
            decoration: platformInputDecoration(
              context,
              hintText: context.l10n.nickname,
              scale: m.scale,
            ).copyWith(counterText: ''),
          ),
        ),
      ],
    );
  }

  Widget _character(LobbyMetrics m, String label) => MosiPressable(
    key: const Key('register-character-button'),
    onPressed: isLoading ? null : onPickProfileCharacter,
    semanticLabel: label,
    builder: (context, pressed) => SizedBox.square(
      dimension: m.px(116),
      child: Stack(
        children: <Widget>[
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                image: DecorationImage(
                  image: AssetImage(
                    roomCharacterById(profileCharacterId).assetPath,
                  ),
                  fit: BoxFit.cover,
                ),
                boxShadow: LobbyProtoStyle.glassShadow(m.scale),
              ),
            ),
          ),
          Positioned(
            right: 0,
            bottom: 0,
            child: Container(
              width: m.px(38),
              height: m.px(38),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: LobbyProtoStyle.primary,
                border: Border.all(
                  color: LobbyProtoStyle.surface,
                  width: m.px(3),
                ),
              ),
              child: Icon(
                Icons.edit_rounded,
                size: m.px(18),
                color: LobbyProtoStyle.surface,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
