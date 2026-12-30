import 'dart:async';

import 'package:flutter/material.dart';
import 'package:game_kit/core/constants/room_character.dart';
import 'package:game_kit/localization/game_locale.dart';
import 'package:project00/generated/l10n/app_localizations.dart';
import 'package:project00/platform/auth/widgets/first_launch_guide.dart';
import 'package:project00/platform/home/collection/lobby_birthday.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_my_games_sheet.dart';
import 'package:project00/platform/home/newgui/phone/phone_birthday_screen.dart';
import 'package:project00/platform/home/collection/lobby_progress.dart';
import 'package:project00/platform/home/newgui/common/lobby_models.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_challenge_sheet.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_enter_button.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_scanner_view.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_store_sheet.dart';
import 'package:project00/platform/home/newgui/phone/phone_lobby_prototype.dart';
import 'package:project00/platform/home/phone/models/room_join_feedback.dart';
import 'package:project00/platform/localization/locale_settings.dart';
import 'package:project00/platform/theme/lobby_enter_button_tokens.dart';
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
  PhoneEnterStatus _enter = PhoneEnterStatus.idle;
  bool _enterFailed = false;
  bool _enterCheckCode = true;
  String _nickname = '';
  LobbyBirthday? _birthday;
  bool _guide = true;
  LobbyGameView? _guideGame;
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
    _step = PhoneLobbyStep.terms;
  }

  /// 오늘을 생일로 고르면 선물 화면까지 봅니다.
  Future<void> _celebrate(BuildContext context) async {
    if (!(_birthday?.isToday(DateTime.now()) ?? false)) return;
    await showPhoneBirthday(
      context,
      nickname: _nickname,
      characterId: _character,
      gift: LobbyBirthdayGift(gameId: previewStoreGames.first.id),
      game: previewStoreGames.first,
    );
  }

  @override
  void dispose() {
    _collection.dispose();
    _storeGames.dispose();
    super.dispose();
  }

  void _go(PhoneLobbyStep step) => setState(() => _step = step);

  /// 입장하기 버튼의 상태를 차례로 보여 줍니다. X로 시작하는 코드는 없는 방,
  /// N으로 시작하는 코드는 연결 실패입니다.
  Future<void> _submitCode(String code) async {
    Future<bool> show(PhoneEnterStatus status, Duration hold) async {
      if (!mounted) return false;
      setState(() => _enter = status);
      await Future<void>.delayed(hold);
      return mounted;
    }

    const wait = Duration(milliseconds: 1200);
    setState(() => _enterFailed = false);
    if (!await show(PhoneEnterStatus.finding, wait)) return;
    if (code.startsWith(RegExp('[XN]'))) {
      setState(() {
        _enterFailed = true;
        _enterCheckCode = code.startsWith('X');
      });
      if (!await show(PhoneEnterStatus.error, LobbyEnterButtonSpec.errorHold)) {
        return;
      }
      setState(() => _enter = PhoneEnterStatus.idle);
      return;
    }
    if (!await show(PhoneEnterStatus.joining, wait)) return;
    if (!await show(
      PhoneEnterStatus.success,
      LobbyEnterButtonSpec.successHold,
    )) {
      return;
    }
    _go(PhoneLobbyStep.wait);
    setState(() => _enter = PhoneEnterStatus.idle);
  }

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
        body: _guide
            ? FirstLaunchGuide(
                forTablet: false,
                onFinished: () => setState(() => _guide = false),
              )
            : Builder(
                builder: (context) => ValueListenableBuilder<LobbyCollection>(
                  valueListenable: _collection,
                  builder: (context, collection, _) =>
                      _lobby(context, collection),
                ),
              ),
      ),
    );
  }

  Widget _lobby(BuildContext context, LobbyCollection collection) =>
      PhoneLobbyPrototype(
        step: _step,
        players: previewPhonePlayers(
          _nickname,
          _character,
          birthday: _birthday?.isToday(DateTime.now()) ?? false,
        ),
        roomCode: 'K7M2Q',
        watchingGame: previewLobbyGames.first,
        selectedGame: previewLobbyGames.first,
        myGames: previewLobbyGames,
        onOpenMyGames: () => unawaited(
          showPhoneMyGamesSheet(
            context: context,
            collection: _collection,
            games: ValueNotifier<List<LobbyGameView>>(<LobbyGameView>[
              ...previewLobbyGames.map((game) => game.asOwned()),
              ...previewStoreGames,
            ]),
            onMore: (_) => unawaited(_openStore(context)),
          ),
        ),
        birthday: _birthday,
        guideGame: _guideGame,
        onCloseGuide: () => setState(() => _guideGame = null),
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
        onAgreeTerms: ({required statistics}) {
          _go(PhoneLobbyStep.home);
          setState(() => _profile = true);
        },
        onTermsBack: () => _go(PhoneLobbyStep.boot),
        // 카메라 대신 그림을 두고, 누르면 QR을 읽은 것처럼 대기실로 갑니다.
        scanner: GestureDetector(
          onTap: () => _go(PhoneLobbyStep.wait),
          child: const PhoneScannerArt(),
        ),
        onOpenCode: () => _go(PhoneLobbyStep.code),
        onBackToScan: () => _go(PhoneLobbyStep.home),
        enterStatus: _enter,
        enterCheckCode: _enterCheckCode,
        enterError: _enterFailed
            ? roomJoinFeedbackFor(
                _enterCheckCode ? 'not-found' : 'network',
              ).message
            : null,
        onSubmitCode: (code) => unawaited(_submitCode(code)),
        onCodeChanged: () => setState(() => _enterFailed = false),
        onTapWaitCard: () =>
            setState(() => _guideGame = previewLobbyGames.first),
        onLeave: () => _go(PhoneLobbyStep.home),
        onOpenProfile: () => setState(() => _profile = true),
        onCloseProfile: () => setState(() => _profile = false),
        onSaveProfile: (nickname, character, birthday) {
          setState(() {
            _nickname = nickname;
            _character = character;
            _birthday = birthday;
            _profile = false;
          });
          unawaited(_celebrate(context));
        },
        onLanguage: (option) => setState(() => _language = option.language),
      );
}

/// 미리보기용 참여자입니다. 내 프로필은 지금 고른 값을 따라갑니다.
List<LobbyPlayerView> previewPhonePlayers(
  String nickname,
  String character, {
  bool birthday = false,
}) {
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
      birthday: birthday,
    ),
  ];
}
