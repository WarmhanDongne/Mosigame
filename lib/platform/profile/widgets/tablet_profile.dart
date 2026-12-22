import 'package:project00/platform/theme/platform_ui_effects.dart';
import 'package:project00/platform/theme/platform_ui_dimensions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:project00/platform/theme/seasonal_theme_art.dart';
import 'package:project00/platform/theme/special_day_theme_widgets.dart';
import 'package:game_kit/firebase/firebase_backend.dart';
import 'package:game_kit/localization/game_locale.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:project00/platform/localization/platform_localizations.dart';
import 'package:project00/platform/profile/providers/profile_update_controller.dart';
import 'package:project00/platform/profile/widgets/phone_profile_menu.dart';

/// 프로필 버튼들이 함께 쓰는 현재 계정·저장 대기 상태입니다.
class ProfileButtonState {
  const ProfileButtonState({
    required this.user,
    required this.name,
    required this.characterId,
    required this.image,
    required this.syncing,
    required this.syncFailed,
  });

  final User? user;
  final String name;
  final String characterId;
  final ImageProvider? image;
  final bool syncing;
  final bool syncFailed;

  ProfileAvatar avatar(double size) => ProfileAvatar(
    user: user,
    size: size,
    name: name,
    image: image,
    characterId: characterId,
    syncing: syncing,
    syncFailed: syncFailed,
  );
}

/// 계정 변경과 사진·닉네임 저장 상태를 들으며 [builder]를 다시 그립니다.
/// [builder]의 `open`은 누른 버튼 자리에서 프로필 말풍선을 엽니다.
class ProfileButtonScope extends StatelessWidget {
  const ProfileButtonScope({super.key, required this.builder});

  final Widget Function(
    BuildContext context,
    ProfileButtonState state,
    VoidCallback open,
  )
  builder;

  @override
  Widget build(BuildContext context) {
    final updates = ProfileUpdateController.instance;
    return AnimatedBuilder(
      animation: updates,
      builder: (context, _) => StreamBuilder<User?>(
        stream: FirebaseBackend.auth.userChanges(),
        initialData: FirebaseBackend.auth.currentUser,
        builder: (context, snapshot) {
          final user = snapshot.data;
          final characterId = updates.characterIdFor(user?.uid);
          if (user != null) updates.ensureLoaded(user.uid);
          final pending = updates.pendingFor(user?.uid);
          final state = ProfileButtonState(
            user: user,
            name: pending?.nickname ?? profileDisplayName(user),
            characterId: characterId,
            image: pending?.imageBytes == null
                ? null
                : MemoryImage(pending!.imageBytes!),
            syncing: pending != null && updates.isSaving,
            syncFailed: pending != null && updates.hasFailed,
          );
          // 휴대폰과 태블릿 모두 같은 말풍선 프로필 메뉴를 사용합니다.
          void open() => showPhoneProfileMenu(context);
          return Semantics(
            button: true,
            label: context.l10n.editProfile,
            onTap: open,
            excludeSemantics: true,
            child: builder(context, state, open),
          );
        },
      ),
    );
  }
}

/// 내 프로필 버튼입니다: 닉네임 + 동그란 얼굴.
class Profile extends StatelessWidget {
  const Profile({super.key, this.foreground = MosiColors.navy});

  final Color foreground;

  @override
  Widget build(BuildContext context) => ProfileButtonScope(
    builder: (context, state, open) {
      final resolvedForeground = MosiColors.resolve(context, foreground);
      return GestureDetector(
        onTap: open,
        child: Container(
          height: 48,
          padding: const EdgeInsets.fromLTRB(14, 0, 6, 0),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: resolvedForeground, width: 2),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 140),
                  child: Text(
                    state.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: MosiFonts.sans(
                      locale: Localizations.maybeLocaleOf(context),
                      size: PlatformUiDimensions.text15,
                      weight: FontWeight.w700,
                      color: resolvedForeground,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              state.avatar(34),
            ],
          ),
        ),
      );
    },
  );
}

/// 얼굴만 크게 보이는 프로필 버튼입니다. 바깥 고리는 [foreground] 색입니다.
///
/// 태블릿 로비 왼쪽 줄에 둡니다. 누르면 [Profile]과 같은 말풍선이
/// 이 버튼 오른쪽 옆에서 열립니다(언어 선택과 같은 방향).
class ProfileAvatarButton extends StatelessWidget {
  const ProfileAvatarButton({
    super.key,
    this.size = PlatformUiDimensions.tabletLobbyRailProfileSize,
    this.foreground = MosiColors.white,
  });

  /// 고리까지 포함한 지름입니다.
  final double size;
  final Color foreground;

  @override
  Widget build(BuildContext context) => ProfileButtonScope(
    builder: (context, state, open) {
      const ring = PlatformUiDimensions.tabletLobbyRailProfileRingWidth;
      const gap = PlatformUiDimensions.tabletLobbyRailProfileRingGap;
      return MosiPressSink(
        child: GestureDetector(
          key: const ValueKey('profile-avatar-button'),
          onTap: open,
          child: Container(
            width: size,
            height: size,
            padding: const EdgeInsets.all(gap),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: MosiColors.resolve(context, foreground),
                width: ring,
              ),
            ),
            child: state.avatar(size - (ring + gap) * 2),
          ),
        ),
      );
    },
  );
}

/// 계정 닉네임입니다. 없으면 이메일 앞부분을 씁니다.
String profileDisplayName(User? user) {
  final nickname = user?.displayName?.trim();
  if (nickname != null && nickname.isNotEmpty) return nickname;
  return user?.email?.split('@').first ??
      GameLocale.select(ko: '사용자', en: 'User', zhHans: '用户', zhHant: '使用者');
}

/// 프로필 사진이 있으면 사진, 없으면 이니셜을 [color] 원 위에 그립니다.
class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar({
    super.key,
    required this.user,
    required this.size,
    this.color = MosiColors.lime,
    this.name,
    this.shadow = false,
    this.image,
    this.characterId,
    this.placeholder,
    this.syncing = false,
    this.syncFailed = false,
  });

  final User? user;
  final double size;
  final Color color;

  /// 계정 사진 대신 보여 줄 그림입니다(예: 막 고른 사진 미리보기).
  final ImageProvider? image;

  /// 앱에서 고른 8종 프로필 이미지입니다. 지정하면 계정 제공자 사진 대신
  /// 게임과 동일한 캐릭터 이미지를 사용합니다.
  final String? characterId;

  /// 사진이 없을 때 이니셜 대신 그릴 위젯입니다.
  final Widget? placeholder;
  final bool syncing;
  final bool syncFailed;

  /// 이니셜을 만들 이름입니다. null이면 계정 닉네임을 씁니다.
  final String? name;
  final bool shadow;

  @override
  Widget build(BuildContext context) {
    final seasonal = SpecialDayThemeScope.of(context);
    final resolvedColor = seasonal.enabled
        ? color
        : MosiColors.resolve(context, color);
    final ink = MosiColors.resolve(context, MosiColors.ink);
    final navy = MosiColors.resolve(context, MosiColors.navy);
    final lime = MosiColors.resolve(context, MosiColors.lime);
    final sun = MosiColors.resolve(context, MosiColors.sun);
    final photoUrl = characterId == null ? user?.photoURL : null;
    final ImageProvider? photo =
        image ??
        (photoUrl != null && photoUrl.isNotEmpty
            ? NetworkImage(photoUrl)
            : null);
    final hasPhoto = photo != null;
    final label = (name ?? profileDisplayName(user)).trim();
    final initial = label.isEmpty
        ? '?'
        : String.fromCharCode(label.runes.first);
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: size,
            height: size,
            clipBehavior: Clip.antiAlias,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: resolvedColor,
              shape: BoxShape.circle,
              border: Border.all(color: ink, width: size > 60 ? 3 : 2.5),
              boxShadow: shadow
                  ? [
                      BoxShadow(
                        color: navy,
                        offset: PlatformUiEffects.shadow5x5,
                      ),
                    ]
                  : null,
              image: hasPhoto
                  ? DecorationImage(image: photo, fit: BoxFit.cover)
                  : null,
            ),
            child: hasPhoto
                ? null
                : placeholder ??
                      (characterId != null
                          ? MosiFace(characterId: characterId, size: size)
                          : null) ??
                      Text(
                        initial,
                        style: MosiFonts.sans(
                          locale: Localizations.maybeLocaleOf(context),
                          size: size * 0.41,
                          weight: FontWeight.w700,
                          color: ink,
                        ),
                      ),
          ),
          if (seasonal.enabled && seasonal.id == 'christmas')
            Positioned(
              key: const ValueKey('profile-santa-hat'),
              top: size * SeasonalThemeArt.santaHatTopFactor,
              left: size * SeasonalThemeArt.santaHatLeftFactor,
              width: size * SeasonalThemeArt.santaHatWidthFactor,
              height: size * SeasonalThemeArt.santaHatHeightFactor,
              child: IgnorePointer(
                child: SvgPicture.asset(SeasonalThemeArt.santaHat),
              ),
            ),
          if (syncing)
            Positioned.fill(
              key: const Key('profile-syncing-indicator'),
              child: CircularProgressIndicator(
                strokeWidth: size > 50 ? 3 : 2.5,
                color: lime,
                backgroundColor: navy.withValues(alpha: .32),
              ),
            ),
          if (syncFailed)
            Positioned(
              key: const Key('profile-sync-failed-indicator'),
              right: -2,
              bottom: -2,
              child: Container(
                width: size * .34,
                height: size * .34,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: sun,
                  shape: BoxShape.circle,
                  border: Border.all(color: ink, width: 2),
                ),
                child: Text(
                  '!',
                  style: MosiFonts.sans(
                    size: size * .22,
                    weight: FontWeight.w900,
                    color: ink,
                    height: 1,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
