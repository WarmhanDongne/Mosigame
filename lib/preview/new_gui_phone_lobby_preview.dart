import 'dart:async';

import 'package:flutter/material.dart';
import 'package:game_kit/core/constants/room_character.dart';
import 'package:game_kit/localization/game_locale.dart';
import 'package:project00/generated/l10n/app_localizations.dart';
import 'package:project00/platform/home/collection/lobby_progress.dart';
import 'package:project00/platform/home/newgui/common/lobby_models.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_challenge_sheet.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_store_sheet.dart';
import 'package:project00/platform/home/newgui/phone/phone_lobby_prototype.dart';
import 'package:project00/platform/localization/locale_settings.dart';
import 'package:project00/platform/theme/platform_theme.dart';
import 'package:project00/preview/new_gui_tablet_lobby_preview.dart';

/// 새 휴대폰 화면(시안) 미리보기입니다.
///
/// ```bash
/// flutter run -t lib/preview/new_gui_phone_lobby_preview.dart
/// ```
void main() => runApp(const NewGuiPhoneLobbyPreview());

class NewGuiPhoneLobbyPreview extends StatefulWidget {
  const NewGuiPhoneLobbyPreview({super.key});

  @override
  State<NewGuiPhoneLobbyPreview> createState() =>
      _NewGuiPhoneLobbyPreviewState();
}

class _NewGuiPhoneLobbyPreviewState extends State<NewGuiPhoneLobbyPreview> {
  AppLanguage _language = AppLanguage.korean;
  PhoneLobbyStep _step = PhoneLobbyStep.boot;
  bool _profile = false;
  String _nickname = '현서';
  String _character = roomCharacters.first.id;

  /// 시안과 같은 예시 기록입니다. 하나는 바로 풀 수 있는 상태입니다.
  final ValueNotifier<LobbyCollection> _collection =
      ValueNotifier<LobbyCollection>(
        const LobbyCollection(
          record: LobbyPlayRecord(
            plays: 48,
            wins: 23,
            bestStreak: 3,
            friends: 17,
            gamesWon: 4,
          ),
          unlocked: <String>{'icepop', 'pudding'},
        ),
      );
  final ValueNotifier<List<LobbyGameView>> _storeGames =
      ValueNotifier<List<LobbyGameView>>(previewStoreGames);

  @override
  void initState() {
    super.initState();
    Future<void>.delayed(const Duration(milliseconds: 1600), () {
      if (mounted) setState(() => _step = PhoneLobbyStep.terms);
    });
  }

  @override
  void dispose() {
    _collection.dispose();
    _storeGames.dispose();
    super.dispose();
  }

  void _go(PhoneLobbyStep step) => setState(() => _step = step);

  Future<void> _openChallenges(BuildContext context) => showPhoneChallengeSheet(
    context: context,
    collection: _collection,
    characterId: _character,
    onClaim: (challenge) async {
      _collection.value = _collection.value.copyWith(
        unlocked: <String>{
          ..._collection.value.unlocked,
          challenge.characterId,
        },
      );
      return LobbyCollectionResult.done;
    },
    onUse: (id) => setState(() => _character = id),
  );

  Future<void> _openStore(BuildContext context) => showPhoneStoreSheet(
    context: context,
    collection: _collection,
    games: _storeGames,
    characterId: _character,
    characterPrices: <String, String>{
      for (final character in storeCharacters) character.id: '₩1,900',
    },
    onBuyCharacter: (id) async {
      _collection.value = _collection.value.copyWith(
        owned: <String>{..._collection.value.owned, id},
      );
      return LobbyCollectionResult.done;
    },
    onBuyGame: (game) async => LobbyCollectionResult.unavailable,
    onUse: (id) => setState(() => _character = id),
  );

  @override
  Widget build(BuildContext context) {
    GameLocale.current = _language.locale;
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      locale: _language.locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: PlatformTheme.light(),
      home: Scaffold(
        body: Builder(
          builder: (context) => ValueListenableBuilder<LobbyCollection>(
            valueListenable: _collection,
            builder: (context, collection, _) => _lobby(context, collection),
          ),
        ),
      ),
    );
  }

  Widget _lobby(BuildContext context, LobbyCollection collection) =>
      PhoneLobbyPrototype(
        step: _step,
        players: previewPhonePlayers(_nickname, _character),
        roomCode: 'K7M2Q',
        watchingGame: previewLobbyGames.first,
        selectedGame: previewLobbyGames.first,
        sideGames: previewLobbyGames.sublist(1, 3),
        nickname: _nickname,
        characterId: _character,
        characters: collection.selectable,
        collection: collection,
        onOpenChallenges: () => unawaited(_openChallenges(context)),
        onOpenStore: () => unawaited(_openStore(context)),
        languageCode: _language.name,
        showProfile: _profile,
        profileRequired: _nickname.isEmpty,
        onAgreeTerms: () => _go(PhoneLobbyStep.home),
        onScan: () => _go(PhoneLobbyStep.wait),
        onOpenCode: () => _go(PhoneLobbyStep.code),
        onBackToScan: () => _go(PhoneLobbyStep.home),
        onSubmitCode: (_) => _go(PhoneLobbyStep.wait),
        onTapWaitCard: () => _go(PhoneLobbyStep.seat),
        onLeave: () => _go(PhoneLobbyStep.home),
        onOpenProfile: () => setState(() => _profile = true),
        onCloseProfile: () => setState(() => _profile = false),
        onSaveProfile: (nickname, character) => setState(() {
          _nickname = nickname;
          _character = character;
          _profile = false;
        }),
        onLanguage: (option) => setState(() => _language = option.language),
      );
}

/// 미리보기용 참여자입니다. 내 프로필은 지금 고른 값을 따라갑니다.
List<LobbyPlayerView> previewPhonePlayers(String nickname, String character) {
  final me = roomCharacterById(character);
  return <LobbyPlayerView>[
    LobbyPlayerView(
      id: 'mj',
      name: '민준',
      characterAsset: roomCharacters[5].assetPath,
    ),
    LobbyPlayerView(
      id: 'jw',
      name: '지우',
      characterAsset: roomCharacters[1].assetPath,
      offline: true,
    ),
    LobbyPlayerView(
      id: 'me',
      name: nickname,
      characterAsset: me.assetPath,
      isMe: true,
    ),
  ];
}
