import 'dart:async';

import 'package:flutter/material.dart';
import 'package:project00/generated/l10n/app_localizations.dart';
import 'package:project00/platform/home/collection/lobby_progress.dart';
import 'package:project00/platform/home/newgui/common/lobby_models.dart';
import 'package:project00/platform/home/newgui/common/lobby_welcome_strings.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_scanner_view.dart';
import 'package:project00/platform/home/newgui/phone/phone_lobby_prototype.dart';
import 'package:project00/platform/localization/locale_settings.dart';
import 'package:project00/platform/theme/platform_theme.dart';
import 'package:project00/preview/new_gui_tablet_lobby_preview.dart';

/// 첫 실행 휴대폰 프로필 설정과 '내 게임' 카드의 Preview입니다.
///
/// 실제 로비 화면을 쓰고 서버만 메모리로 대신합니다. 닉네임에 '포니'를 넣으면
/// 이미 쓰는 이름, '연결'을 넣으면 확인 실패이고, 나머지는 쓸 수 있습니다. 설정을
/// 마친 뒤 '내 게임'을 누르면 게임을 읽기 전과 읽은 뒤가 번갈아 보입니다. 오른쪽 위
/// 얼굴을 누르면 설정을 처음부터 다시 합니다.
///
/// ```bash
/// flutter run -t lib/preview/phone_profile_setup_preview.dart
/// ```
void main() => runApp(const PhoneProfileSetupPreview());

class PhoneProfileSetupPreview extends StatefulWidget {
  const PhoneProfileSetupPreview({super.key});

  @override
  State<PhoneProfileSetupPreview> createState() =>
      _PhoneProfileSetupPreviewState();
}

class _PhoneProfileSetupPreviewState extends State<PhoneProfileSetupPreview> {
  AppLanguage _language = AppLanguage.korean;
  bool _setup = true;
  bool _gamesLoaded = false;
  String _characterId = '';

  Future<String?> _check(String nickname) async {
    await Future<void>.delayed(const Duration(milliseconds: 900));
    return switch (nickname) {
      '포니' => PhoneNicknameText.taken,
      '연결' => PhoneNicknameText.unreachable,
      _ => null,
    };
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    locale: _language.locale,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    theme: PlatformTheme.light(),
    home: Scaffold(
      body: PhoneLobbyPrototype(
        step: PhoneLobbyStep.home,
        players: const <LobbyPlayerView>[],
        scanner: const PhoneScannerArt(),
        characterId: _characterId,
        languageCode: _language.name,
        onLanguage: (option) => setState(() => _language = option.language),
        showProfile: _setup,
        profileRequired: _setup,
        onCheckNickname: _check,
        onSaveProfile: (nickname, characterId, birthday) => setState(() {
          _characterId = characterId;
          _setup = false;
        }),
        onOpenProfile: () => setState(() => _setup = true),
        collection: const LobbyCollection(),
        onOpenChallenges: () {},
        myGames: _gamesLoaded
            ? <LobbyGameView>[
                for (final game in previewLobbyGames) game.asOwned(),
              ]
            : const <LobbyGameView>[],
        onOpenMyGames: () => setState(() => _gamesLoaded = !_gamesLoaded),
      ),
    ),
  );
}
