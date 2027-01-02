import 'dart:async';

import 'package:flutter/material.dart';
import 'package:game_kit/core/constants/room_character.dart';
import 'package:game_kit/localization/game_locale.dart';
import 'package:project00/generated/l10n/app_localizations.dart';
import 'package:project00/platform/auth/widgets/first_launch_guide.dart';
import 'package:project00/platform/home/collection/lobby_birthday.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_games_pane.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_home_stage.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_settings_pane.dart';
import 'package:project00/platform/home/phone/widgets/phone_flow_transition.dart';
import 'package:project00/platform/home/newgui/phone/phone_birthday_screen.dart';
import 'package:project00/platform/home/collection/lobby_progress.dart';
import 'package:project00/platform/home/newgui/common/lobby_models.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_enter_button.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_scanner_view.dart';
import 'package:project00/platform/home/newgui/phone/phone_lobby_prototype.dart';
import 'package:project00/platform/home/phone/models/room_join_feedback.dart';
import 'package:project00/platform/localization/locale_settings.dart';
import 'package:project00/platform/theme/lobby_enter_button_tokens.dart';
import 'package:project00/platform/theme/lobby_phone_tokens.dart';
import 'package:project00/platform/theme/platform_theme.dart';
import 'package:project00/preview/new_gui_phone_room_preview.dart';
import 'package:project00/preview/new_gui_tablet_lobby_preview.dart';

/// 휴대폰 로비(디자인 캔버스 '휴대폰 로비 2안') 미리보기입니다.
///
/// 상점·도전과제·게임·설정·캐릭터·입장이 창 없이 한 화면에서 바뀝니다. 입장에서
/// 카메라 그림을 누르면 QR을 읽은 것처럼 방(`new_gui_phone_room_preview.dart`)으로
/// 이어집니다.
///
/// ```bash
/// flutter run -t lib/preview/new_gui_phone_lobby_preview.dart
/// ```
void main() => runApp(const NewGuiPhoneLobbyPreview());

class NewGuiPhoneLobbyPreview extends StatefulWidget {
  const NewGuiPhoneLobbyPreview({super.key, this.startAt});

  /// 있으면 첫 안내와 프로필 설정을 건너뛰고 이 모습부터 보여 줍니다.
  final PhoneHomeView? startAt;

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
  static const String _sampleName = '진성';
  LobbyBirthday? _birthday;
  bool _guide = true;
  PhoneHomeView _view = PhoneHomeView.home;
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
      ValueNotifier<List<LobbyGameView>>(<LobbyGameView>[
        for (final game in previewLobbyGames) game.asOwned(),
        ...previewStoreGames,
      ]);

  @override
  void initState() {
    super.initState();
    _step = PhoneLobbyStep.terms;
    if (widget.startAt case final view?) {
      _step = PhoneLobbyStep.home;
      _view = view;
      _guide = false;
      _nickname = _sampleName;
    }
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
    await _enterRoom();
  }

  /// 입장 칸이 화면을 채운 뒤 방으로 갑니다. 나가면 로비로 돌아옵니다.
  Future<void> _enterRoom() async {
    setState(() => _enter = PhoneEnterStatus.success);
    await Future<void>.delayed(PhoneLobbySpec.fly);
    final navigator = _navigator.currentState;
    if (!mounted || navigator == null) return;
    await navigator.push(
      PhoneFlowRoute<void>(
        builder: (_) => PhoneRoomPreviewBody(
          nickname: _nickname,
          characterId: _character,
          onLeave: navigator.pop,
        ),
      ),
    );
    if (!mounted) return;
    setState(() {
      _enter = PhoneEnterStatus.idle;
      _view = PhoneHomeView.home;
    });
  }

  final GlobalKey<NavigatorState> _navigator = GlobalKey<NavigatorState>();

  PhoneHomeActions get _actions => PhoneHomeActions(
    onClaim: (challenge) async {
      _collection.value = _collection.value.copyWith(
        unlocked: <String>{
          ..._collection.value.unlocked,
          challenge.characterId,
        },
      );
      return LobbyCollectionResult.done;
    },
    onBuyCharacter: (id) async {
      _collection.value = _collection.value.copyWith(
        owned: <String>{..._collection.value.owned, id},
      );
      return LobbyCollectionResult.done;
    },
    onBuyGame: (game) async => LobbyCollectionResult.unavailable,
    onUseCharacter: (id) => setState(() => _character = id),
  );

  @override
  Widget build(BuildContext context) {
    GameLocale.current = _language.locale;
    return MaterialApp(
      navigatorKey: _navigator,
      debugShowCheckedModeBanner: false,
      locale: _language.locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: PlatformTheme.light(),
      home: Scaffold(
        resizeToAvoidBottomInset: false,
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
        view: _view,
        onView: (view) => setState(() {
          _view = view;
          _enterFailed = false;
        }),
        games: PhoneMyGames(collection, _storeGames.value).all,
        birthday: _birthday,
        nickname: _nickname,
        characterId: _character,
        characters: collection.selectable,
        collection: collection,
        characterPrices: <String, String>{
          for (final character in storeCharacters) character.id: '₩1,900',
        },
        actions: _actions,
        // 로그인이 없는 미리보기라 게스트로 보입니다.
        settings: PhoneSettingsPane(
          languageCode: _language.name,
          onLanguage: (option) => setState(() => _language = option.language),
          birthday: _birthday,
          onSaveBirthday: (birthday) async {
            setState(() => _birthday = birthday);
            return LobbyBirthdaySave.done;
          },
        ),
        languageCode: _language.name,
        showProfile: _profile,
        profileRequired: _nickname.isEmpty,
        onAgreeTerms: ({required statistics}) {
          _go(PhoneLobbyStep.home);
          setState(() => _profile = true);
        },
        onTermsBack: () => _go(PhoneLobbyStep.boot),
        // 카메라 대신 그림을 두고, 누르면 QR을 읽은 것처럼 방으로 갑니다.
        scanner: GestureDetector(
          onTap: () => unawaited(_enterRoom()),
          child: const PhoneScannerArt(),
        ),
        enterStatus: _enter,
        enterCheckCode: _enterCheckCode,
        enterError: _enterFailed
            ? roomJoinFeedbackFor(
                _enterCheckCode ? 'not-found' : 'network',
              ).message
            : null,
        onSubmitCode: (code) => unawaited(_submitCode(code)),
        onCodeChanged: () => setState(() => _enterFailed = false),
        onSaveCharacter: (nickname, character) async {
          await Future<void>.delayed(const Duration(milliseconds: 400));
          if (mounted) {
            setState(() {
              _nickname = nickname;
              _character = character;
            });
          }
          return null;
        },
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
