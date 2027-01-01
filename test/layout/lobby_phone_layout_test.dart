import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/core/constants/room_character.dart';
import 'package:game_kit/localization/game_locale.dart';
import 'package:project00/platform/auth/widgets/first_launch_guide.dart';
import 'package:project00/platform/home/collection/lobby_progress.dart';
import 'package:project00/platform/home/collection/lobby_settlement.dart';
import 'package:project00/platform/home/newgui/common/lobby_models.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_enter_button.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_game_start_loading.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_scanner_view.dart';
import 'package:project00/platform/home/newgui/phone/phone_lobby_prototype.dart';
import 'package:project00/platform/home/newgui/phone/phone_settle_view.dart';
import 'package:project00/platform/home/phone/models/room_join_feedback.dart';
import 'package:project00/platform/home/phone/widgets/session_return_prompt.dart';
import 'package:project00/platform/localization/locale_settings.dart';
import 'package:project00/platform/home/newgui/common/game_start_gate.dart';
import 'package:project00/preview/login_preview.dart';
import 'package:project00/preview/new_gui_tablet_lobby_preview.dart';
import 'package:project00/preview/support/preview_room.dart';

import 'layout_sweep.dart';

const _collection = LobbyCollection(
  record: LobbyPlayRecord(
    plays: 1248,
    wins: 623,
    bestStreak: 13,
    friends: 117,
    gamesWon: 8,
  ),
  unlocked: {'icepop', 'pudding'},
);

final _people = [
  for (final (i, name) in sweepNames.indexed)
    LobbyPlayerView(
      id: 'p$i',
      name: name,
      characterAsset: roomCharacters[i].assetPath,
      offline: i == 2,
      isMe: i == 0,
    ),
];

Widget _lobby(
  PhoneLobbyStep step, {
  bool profile = false,
  PhoneEnterStatus enter = PhoneEnterStatus.idle,
  bool failed = false,
  bool guide = false,
  int count = 8,
}) => Scaffold(
  body: PhoneLobbyPrototype(
    step: step,
    players: _people.take(count).toList(),
    roomCode: 'K7M2Q',
    watchingGame: previewLobbyGames.first,
    selectedGame: previewLobbyGames.first,
    sideGames: previewLobbyGames.sublist(1, 3),
    myGames: previewLobbyGames,
    onOpenMyGames: () {},
    nickname: profile ? '' : sweepNames.first,
    characterId: roomCharacters.first.id,
    characters: _collection.selectable,
    collection: _collection,
    onOpenChallenges: () {},
    onOpenStore: () {},
    languageCode: AppLanguage.korean.name,
    showProfile: profile,
    profileRequired: profile,
    profileError: failed ? roomJoinFeedbackFor('network').message : null,
    scanner: const PhoneScannerArt(),
    enterStatus: enter,
    enterError: failed ? roomJoinFeedbackFor('not-found').message : null,
    termsError: failed ? roomJoinFeedbackFor('network').message : null,
    guideGame: guide ? previewLobbyGames.first : null,
    onCloseGuide: () {},
    onAgreeTerms: ({required statistics}) {},
    onTermsBack: () {},
    onOpenCode: () {},
    onBackToScan: () {},
    onSubmitCode: (_) {},
    onCodeChanged: () {},
    onTapWaitCard: () {},
    onLeave: () {},
    onOpenProfile: () {},
    onCloseProfile: () {},
    onSaveProfile: (_, _, _) {},
    onLanguage: (_) {},
  ),
);

Widget _settle(LobbyGameOutcome outcome) => PhoneSettleView(
  characterId: 'cat',
  settlement: LobbySettlement(
    gameName: previewLobbyGames.first.name,
    outcome: outcome,
    before: const LobbyPlayRecord(plays: 1247, wins: 622),
    after: _collection.record,
    streakBefore: 12,
    streakAfter: outcome == LobbyGameOutcome.win ? 13 : 0,
  ),
  collection: _collection,
  onDone: () {},
  onUnlock: (_) {},
);

void main() {
  setUpLayoutSweep();
  const settle = [100, 600, 900, 900];
  sweepLayouts(
    '로비 휴대폰',
    devices: sweepPhones,
    scenes: () => {
      for (final step in PhoneLobbyStep.values)
        step.name: LayoutScene(() => _lobby(step), settle: settle),
      '혼자 기다림': LayoutScene(
        () => _lobby(PhoneLobbyStep.wait, count: 1),
        settle: settle,
      ),
      '약관 실패': LayoutScene(
        () => _lobby(PhoneLobbyStep.terms, failed: true),
        settle: settle,
      ),
      '찍기 실패': LayoutScene(
        () => _lobby(PhoneLobbyStep.home, failed: true),
        settle: settle,
      ),
      '프로필': LayoutScene(
        () => _lobby(PhoneLobbyStep.home, profile: true),
        settle: settle,
      ),
      '프로필 2단계': LayoutScene(
        () => _lobby(PhoneLobbyStep.home, profile: true),
        settle: settle,
        act: (tester) async {
          await tester.enterText(
            find.byKey(const ValueKey('phone-profile-nickname')),
            sweepNames.first,
          );
          await tester.pump();
          await tester.tap(
            find.byKey(const ValueKey('phone-profile-next')),
            warnIfMissed: false,
          );
          for (final ms in settle) {
            await tester.pump(Duration(milliseconds: ms));
          }
        },
      ),
      '프로필 실패': LayoutScene(
        () => _lobby(PhoneLobbyStep.home, profile: true, failed: true),
        settle: settle,
      ),
      '게임 설명': LayoutScene(
        () => _lobby(PhoneLobbyStep.wait, guide: true),
        settle: settle,
      ),
      for (final status in PhoneEnterStatus.values)
        '입장 ${status.name}': LayoutScene(
          () => _lobby(
            PhoneLobbyStep.code,
            enter: status,
            failed: status == PhoneEnterStatus.error,
          ),
          settle: settle,
        ),
      for (final outcome in LobbyGameOutcome.values)
        '정산 ${outcome.name}': LayoutScene(
          () => _settle(outcome),
          settle: const [100, 900, 900, 900, 900, 900, 900],
        ),
      '첫 안내': LayoutScene(
        () => Scaffold(
          body: FirstLaunchGuide(forTablet: false, onFinished: () {}),
        ),
        settle: settle,
      ),
      '돌아가기': LayoutScene(
        () => SessionReturnPrompt(
          isBusy: false,
          roomCode: 'K7M2Q',
          characterId: 'cat',
          onReturn: () {},
          onDecline: () {},
        ),
        settle: settle,
      ),
      for (final state in LoginPreviewState.values)
        '로그인 ${state.name}': LayoutScene(
          () => LoginPreview(initial: state, locale: GameLocale.current),
          settle: settle,
          home: true,
        ),
      for (final stage in GameStartStage.values)
        '시작 ${stage.name}': LayoutScene(
          () => PhoneGameStartLoading(
            game: previewLobbyGames.first,
            room: PreviewRoom(
              people: [
                for (final (i, name) in sweepNames.indexed)
                  PreviewPlayer('p$i', name, 'cat', i, isConnected: i != 1),
              ],
            ),
            uid: 'p0',
            stage: stage,
          ),
          settle: settle,
        ),
    },
  );
}
