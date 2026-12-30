// [profile_character_sheet.dart] 프로필 사진 대신 방 캐릭터 8종 중 하나를 고르는 시트입니다.
//
// UI만 담당합니다. 저장은 호출한 프로필 메뉴가 담당하고, 시트는 고른
// 프로필 이미지 ID만 돌려줍니다.
// 디자인: Claude Design '프로필 캐릭터 선택 모달' (최종 시안: 아바타 위치에서 펼침,
// 고르지 않은 캐릭터는 흐리게, 고른 캐릭터는 노란 테두리와 체크 점).

import 'package:flutter/material.dart';
import 'package:game_kit/core/constants/room_character.dart';
import 'package:game_kit/core/constants/room_character_skin.dart';
import 'package:game_kit/localization/game_locale.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:game_kit/mosi_ui/mosi_text.dart';
import 'package:project00/platform/theme/platform_paints.dart';
import 'package:project00/platform/localization/platform_localizations.dart';

/// 프로필 캐릭터 시트를 엽니다. 저장하면 고른 캐릭터 ID를, 취소하면 null을 돌려줍니다.
Future<String?> showProfileCharacterSheet(
  BuildContext context, {
  required String currentId,
}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: MosiColors.scrim,
    builder: (_) => ProfileCharacterSheet(currentId: currentId),
  );
}

class ProfileCharacterSheet extends StatefulWidget {
  const ProfileCharacterSheet({super.key, required this.currentId});

  final String currentId;

  @override
  State<ProfileCharacterSheet> createState() => _ProfileCharacterSheetState();
}

class _ProfileCharacterSheetState extends State<ProfileCharacterSheet> {
  late String _picked = _validId(widget.currentId);

  static String _validId(String id) =>
      roomCharacters.any((c) => c.id == id) ? id : roomCharacters.first.id;

  RoomCharacter get _pickedCharacter =>
      roomCharacters.firstWhere((c) => c.id == _picked);

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.sizeOf(context).height * 0.82;
    final skin = RoomCharacterSkinScope.of(context);
    final navy = context.mosiColor(MosiColors.navy);
    final white = context.mosiColor(MosiColors.white);
    final lilac = context.mosiColor(MosiColors.lilac);
    final ink = context.mosiColor(MosiColors.ink);
    final colors = MosiColorTheme.of(context);
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: navy,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        border: Border(top: BorderSide(color: ink, width: 3)),
      ),
      padding: EdgeInsets.fromLTRB(
        20,
        14,
        20,
        MediaQuery.paddingOf(context).bottom + 20,
      ),
      child: SafeArea(
        top: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 44,
                height: 5,
                decoration: BoxDecoration(
                  color: white.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
            const SizedBox(height: 14),
            MosiText(
              GameLocale.select(
                ko: '프로필 이미지',
                en: 'Profile image',
                zhHans: '个人头像',
                zhHant: '個人頭像',
              ),
              style: MosiFonts.sans(
                size: 22,
                weight: FontWeight.w900,
                color: white,
              ),
            ),
            const SizedBox(height: 4),
            MosiText(
              GameLocale.select(
                ko: '고른 이미지가 내 프로필과 게임 안에서 함께 보여요',
                en: 'Your chosen image appears on your profile and in games',
                zhHans: '选择的头像会显示在个人资料和游戏中',
                zhHant: '選擇的頭像會顯示在個人資料和遊戲中',
              ),
              style: MosiFonts.sans(
                size: 13,
                weight: FontWeight.w600,
                color: lilac,
              ),
            ),
            const SizedBox(height: 16),
            _PickedCard(character: _pickedCharacter, skin: skin),
            const SizedBox(height: 16),
            Expanded(
              child: GridView.count(
                crossAxisCount: 4,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                childAspectRatio: 0.72,
                children: [
                  for (final c in roomCharacters)
                    _CharacterCell(
                      character: c,
                      skin: skin,
                      selected: c.id == _picked,
                      onTap: () => setState(() => _picked = c.id),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _SheetButton(
                    label: context.l10n.cancel,
                    background: white,
                    foreground: ink,
                    onTap: () => Navigator.of(context).pop(),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: _SheetButton(
                    label: context.l10n.save,
                    background: colors.primary,
                    foreground: colors.onPrimary,
                    onTap: () => Navigator.of(context).pop(_picked),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PickedCard extends StatelessWidget {
  const _PickedCard({required this.character, required this.skin});

  final RoomCharacter character;
  final String? skin;

  @override
  Widget build(BuildContext context) {
    final label = character.localizedLabelFor(skin);
    final white = context.mosiColor(MosiColors.white);
    final ink = context.mosiColor(MosiColors.ink);
    final navy = context.mosiColor(MosiColors.navy);
    final muted = context.mosiColor(MosiColors.muted);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: ink, width: 3),
        boxShadow: [
          BoxShadow(
            color: context.mosiColor(MosiColors.navyDeepest),
            offset: const Offset(4, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          _Avatar(assetPath: character.assetPathFor(skin), size: 64),
          const SizedBox(width: 14),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              MosiText(
                GameLocale.select(
                  ko: '선택한 프로필 이미지',
                  en: 'Selected profile image',
                  zhHans: '已选择的头像',
                  zhHant: '已選擇的頭像',
                ),
                style: MosiFonts.sans(
                  size: 12,
                  weight: FontWeight.w700,
                  color: muted,
                ),
              ),
              const SizedBox(height: 3),
              MosiText(
                label,
                style: MosiFonts.sans(
                  size: 18,
                  weight: FontWeight.w900,
                  color: navy,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CharacterCell extends StatelessWidget {
  const _CharacterCell({
    required this.character,
    required this.skin,
    required this.selected,
    required this.onTap,
  });

  final RoomCharacter character;
  final String? skin;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final label = character.localizedLabelFor(skin);
    final sun = context.mosiColor(MosiColors.sun);
    final white = context.mosiColor(MosiColors.white);
    final ink = context.mosiColor(MosiColors.ink);
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: GestureDetector(
        onTap: onTap,
        child: Column(
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Opacity(
                  opacity: selected ? 1 : 0.42,
                  child: _Avatar(
                    assetPath: character.assetPathFor(skin),
                    size: double.infinity,
                    ring: selected,
                  ),
                ),
                if (selected)
                  Positioned(
                    right: -2,
                    top: -2,
                    child: Container(
                      width: 16,
                      height: 16,
                      decoration: BoxDecoration(
                        color: sun,
                        shape: BoxShape.circle,
                        border: Border.all(color: ink, width: 2.5),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 5),
            MosiText(
              label,
              maxLines: 2,
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
              style: MosiFonts.sans(
                size: 11,
                weight: FontWeight.w700,
                color: selected ? sun : white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 원형 아바타. size가 무한대이면 가로 칸 너비에 맞춥니다.
class _Avatar extends StatelessWidget {
  const _Avatar({
    required this.assetPath,
    required this.size,
    this.ring = false,
  });

  final String assetPath;
  final double size;
  final bool ring;

  @override
  Widget build(BuildContext context) {
    final ink = context.mosiColor(MosiColors.ink);
    final sun = context.mosiColor(MosiColors.sun);
    final image = Container(
      decoration: BoxDecoration(
        color: PlatformPaints.profileAvatarFrame,
        shape: BoxShape.circle,
        border: Border.all(color: ink, width: 3),
        boxShadow: ring
            ? [
                BoxShadow(color: ink, spreadRadius: 0),
                BoxShadow(color: sun, spreadRadius: 3),
              ]
            : null,
      ),
      padding: const EdgeInsets.all(6),
      child: ClipOval(
        child: Image.asset(
          assetPath,
          fit: BoxFit.contain,
          errorBuilder: (_, _, _) => const SizedBox.shrink(),
        ),
      ),
    );
    if (size.isInfinite) return AspectRatio(aspectRatio: 1, child: image);
    return SizedBox(width: size, height: size, child: image);
  }
}

class _SheetButton extends StatelessWidget {
  const _SheetButton({
    required this.label,
    required this.background,
    required this.foreground,
    required this.onTap,
  });

  final String label;
  final Color background;
  final Color foreground;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ink = context.mosiColor(MosiColors.ink);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 50,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: ink, width: 3),
          boxShadow: [
            BoxShadow(
              color: context.mosiColor(MosiColors.navyDeepest),
              offset: const Offset(4, 4),
            ),
          ],
        ),
        child: MosiText(
          label,
          style: MosiFonts.sans(
            size: 16,
            weight: FontWeight.w900,
            color: foreground,
          ),
        ),
      ),
    );
  }
}
