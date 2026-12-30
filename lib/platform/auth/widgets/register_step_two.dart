import 'package:project00/platform/theme/platform_input_style.dart';
import 'package:project00/platform/theme/platform_ui_effects.dart';
import 'package:project00/platform/theme/platform_ui_dimensions.dart';
import 'package:project00/platform/localization/platform_localizations.dart';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:game_kit/localization/game_locale.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:game_kit/core/constants/room_character.dart';
import 'package:project00/platform/auth/models/nickname_policy.dart';
import 'package:project00/platform/auth/widgets/auth_design.dart';

/// 회원가입 3단계(프로필): 캐릭터 이미지 + 닉네임.
class RegisterStepTwo extends StatelessWidget {
  const RegisterStepTwo({
    required this.nicknameController,
    required this.isLoading,
    required this.googlePhotoURL,
    required this.profileImageBytes,
    required this.onPickProfileImage,
    required this.onCheckNickname,
    this.profileCharacterId = defaultRoomCharacterId,
    this.onPickProfileCharacter,
    this.onUseAccountPhoto,
    super.key,
  });

  final TextEditingController nicknameController;
  final bool isLoading;
  final Uint8List? profileImageBytes;
  final VoidCallback onPickProfileImage;
  final VoidCallback onCheckNickname;
  final String profileCharacterId;
  final ValueChanged<String>? onPickProfileCharacter;

  /// 올린 사진을 지우고 계정(Google) 사진으로 되돌립니다.
  final VoidCallback? onUseAccountPhoto;

  final String? googlePhotoURL;

  @override
  Widget build(BuildContext context) {
    final muted = context.mosiColor(MosiColors.muted);
    final cream = context.mosiColor(MosiColors.cream);
    final ink = context.mosiColor(MosiColors.ink);
    final navy = context.mosiColor(MosiColors.navy);
    final lime = context.mosiColor(MosiColors.lime);
    final mutedStrong = context.mosiColor(MosiColors.mutedStrong);
    final character = roomCharacterById(profileCharacterId);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MosiBalancedText(
          GameLocale.select(
            ko: '계정에서 사용할 프로필 이미지와 닉네임을 정해 주세요.',
            en: 'Choose a profile image and nickname.',
            zhHans: '请选择账号头像和昵称。',
            zhHant: '請選擇帳號頭像和暱稱。',
          ),
          maxLines: 3,
          style: MosiFonts.sans(
            locale: Localizations.maybeLocaleOf(context),
            size: PlatformUiDimensions.text14,
            color: muted,
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 104,
                  height: 104,
                  decoration: BoxDecoration(
                    color: cream,
                    shape: BoxShape.circle,
                    border: Border.all(color: ink, width: 3),
                    boxShadow: [
                      BoxShadow(
                        color: navy,
                        offset: PlatformUiEffects.shadow4x4,
                      ),
                    ],
                  ),
                  child: MosiFace(characterId: character.id, size: 98),
                ),
                Positioned(
                  right: -4,
                  bottom: -2,
                  child: Semantics(
                    button: true,
                    label: context.l10n.editProfile,
                    excludeSemantics: true,
                    child: GestureDetector(
                      onTap: isLoading || onPickProfileCharacter == null
                          ? null
                          : () => onPickProfileCharacter!(profileCharacterId),
                      child: Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: lime,
                          shape: BoxShape.circle,
                          border: Border.all(color: ink, width: 3),
                        ),
                        child: Icon(Icons.edit_outlined, size: 18, color: navy),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(width: 18),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  MosiButton(
                    label: '프로필 이미지 고르기'.localized,
                    variant: MosiButtonVariant.outline,
                    foreground: navy,
                    height: PlatformUiDimensions.buttonHeight46,
                    fontSize: PlatformUiDimensions.buttonFontSize14,
                    expand: true,
                    leading: const Icon(Icons.face_retouching_natural_outlined),
                    onPressed: isLoading || onPickProfileCharacter == null
                        ? null
                        : () => onPickProfileCharacter!(profileCharacterId),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        MosiLabeledField(
          label: context.l10n.nickname,
          hint: GameLocale.select(
            ko: '최대 $nicknameMaxLength자',
            en: 'Up to $nicknameMaxLength characters',
            zhHans: '最多 $nicknameMaxLength 个字符',
            zhHant: '最多 $nicknameMaxLength 個字元',
          ),
          child: TextField(
            controller: nicknameController,
            enabled: !isLoading,
            maxLength: nicknameMaxLength,
            onSubmitted: isLoading ? null : (_) => onCheckNickname(),
            style: mosiFieldTextStyle(mosiTheme: MosiColorTheme.of(context)),
            decoration: platformInputDecoration(
              context,
              hintText: GameLocale.select(
                ko: '방장님',
                en: 'Host',
                zhHans: '房主',
                zhHant: '房主',
              ),
            ).copyWith(counterText: ''),
          ),
        ),
        const SizedBox(height: 8),
        MosiBalancedText(
          GameLocale.select(
            ko: '프로필 이미지는 나중에 언제든 바꿀 수 있어요.',
            en: 'You can change your profile image anytime.',
            zhHans: '之后可随时更换个人资料图片。',
            zhHant: '之後可隨時更換個人資料圖片。',
          ),
          maxLines: 3,
          style: MosiFonts.sans(
            locale: Localizations.maybeLocaleOf(context),
            size: PlatformUiDimensions.text12,
            color: mutedStrong,
          ),
        ),
      ],
    );
  }
}
