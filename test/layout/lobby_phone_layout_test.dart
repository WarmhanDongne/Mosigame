import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/core/constants/room_character.dart';
import 'package:game_kit/localization/game_locale.dart';
import 'package:game_kit/sound/providers/sound_provider.dart';
import 'package:project00/platform/auth/widgets/first_launch_guide.dart';
import 'package:project00/platform/home/collection/lobby_birthday.dart';
import 'package:project00/platform/home/collection/lobby_progress.dart';
import 'package:project00/platform/home/collection/lobby_settlement.dart';
import 'package:project00/platform/home/newgui/common/lobby_models.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_enter_button.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_game_start_loading.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_home_stage.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_room_stage.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_scanner_view.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_settings_pane.dart';
import 'package:project00/platform/home/newgui/phone/phone_room_wait_connector.dart';
import 'package:project00/platform/home/newgui/phone/phone_lobby_prototype.dart';
import 'package:project00/platform/home/newgui/phone/phone_settle_view.dart';
import 'package:project00/platform/home/phone/models/room_join_feedback.dart';
import 'package:project00/platform/home/phone/widgets/session_return_prompt.dart';
import 'package:project00/platform/localization/locale_settings.dart';
import 'package:project00/platform/home/newgui/common/game_start_gate.dart';
import 'package:project00/preview/login_preview.dart';
import 'package:project00/preview/new_gui_tablet_lobby_preview.dart';
import 'package:project00/preview/support/preview_room.dart';
import 'package:provider/provider.dart';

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
      characterId: roomCharacters[i].id,
      seat: i,
      offline: i == 2,
      isMe: i == 0,
    ),
];

Widget _lobby(
  PhoneLobbyStep step, {
  PhoneHomeView view = PhoneHomeView.home,
  bool profile = false,
  PhoneEnterStatus enter = PhoneEnterStatus.idle,
  bool failed = false,
}) => Scaffold(
  body: PhoneLobbyPrototype(
    step: step,
    view: view,
    onView: (_) {},
    games: [
      for (final game in previewLobbyGames) game.asOwned(),
      ...previewStoreGames,
    ],
    characterPrices: {
      for (final character in storeCharacters) character.id: '₩11,900',
    },
    settings: PhoneSettingsPane(
      languageCode: AppLanguage.korean.name,
      onLanguage: (_) {},
      onSaveBirthday: (_) async => LobbyBirthdaySave.done,
    ),
    nickname: profile ? '' : sweepNames.first,
    characterId: roomCharacters.first.id,
    characters: _collection.selectable,
    collection: _collection,
    languageCode: AppLanguage.korean.name,
    showProfile: profile,
    profileRequired: profile,
    profileError: failed ? roomJoinFeedbackFor('network').message : null,
    scanner: const PhoneScannerArt(),
    enterStatus: enter,
    enterError: failed ? roomJoinFeedbackFor('not-found').message : null,
    termsError: failed ? roomJoinFeedbackFor('network').message : null,
    onAgreeTerms: ({required statistics}) {},
    onTermsBack: () {},
    onSubmitCode: (_) {},
    onCodeChanged: () {},
    onCloseProfile: () {},
    onSaveProfile: (_, _, _) {},
    onLanguage: (_) {},
  ),
);

Widget _room(
  PhoneRoomPhase phase, {
  int count = 8,
  bool guide = false,
  bool picked = true,
}) => Builder(
  builder: (context) {
    final landscape =
        MediaQuery.orientationOf(context) == Orientation.landscape;
    return PhoneRoomSurface(
      landscape: landscape,
      child: PhoneRoomStage(
        players: _people.take(count).toList(),
        roomCode: 'K7M2Q',
        phase: phase,
        game: picked ? previewLobbyGames.first : null,
        guideOpen: guide,
        onOpenGuide: () {},
        onCloseGuide: () {},
        onFindMe: () {},
        onLeave: (_) {},
        landscape: landscape,
      ),
    );
  },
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

  testWidgets('캐릭터 줄은 어느 기기에서나 여덟 명이 잘리지 않고 보인다', (tester) async {
    addTearDown(tester.view.reset);
    final rail = find.byKey(const ValueKey('phone-pick-rail'));
    // 고른 캐릭터의 테두리까지 다 보여야 온전한 한 명입니다.
    void expectWhole(String where) {
      final view = tester.getRect(rail);
      final step = view.height / 8;
      final faces = [
        for (final character in _collection.selectable)
          tester.getRect(
            find.byKey(ValueKey<String>('phone-pick-${character.id}')),
          ),
      ];
      final shown = faces.where((face) => face.overlaps(view)).toList();
      expect(shown, hasLength(8), reason: where);
      for (final face in shown) {
        final ring = (step - face.height) / 2 - .5;
        expect(face.top - ring, greaterThanOrEqualTo(view.top), reason: where);
        expect(
          face.bottom + ring,
          lessThanOrEqualTo(view.bottom),
          reason: where,
        );
      }
    }

    for (final device in sweepPhones) {
      applySweepDevice(tester, device);
      await tester.pumpWidget(
        ChangeNotifierProvider<SoundProvider>.value(
          value: PreviewSoundProvider(),
          child: MaterialApp(
            home: _lobby(PhoneLobbyStep.home, view: PhoneHomeView.character),
          ),
        ),
      );
      for (var i = 0; i < 4; i++) {
        await tester.pump(const Duration(milliseconds: 700));
      }
      expectWhole('$device 처음');
      // 한 명 반쯤 밀어도 한 명 단위로 멈춥니다.
      final step = tester.getSize(rail).height / 8;
      await tester.timedDrag(
        rail,
        Offset(0, -step * 1.4 - 20),
        const Duration(seconds: 2),
      );
      for (var i = 0; i < 4; i++) {
        await tester.pump(const Duration(milliseconds: 700));
      }
      expect(
        tester
            .state<ScrollableState>(
              find.descendant(of: rail, matching: find.byType(Scrollable)),
            )
            .position
            .pixels,
        greaterThan(0),
        reason: '$device 밀림',
      );
      expectWhole('$device 민 뒤');
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
    }
  });

  const settle = [100, 600, 900, 900];
  sweepLayouts(
    '로비 휴대폰',
    devices: sweepPhones,
    // 목록은 아래의 입장 칸 뒤로 지나가고, 이름표는 발을 살짝 덮습니다. 일부러 겹친 그림입니다.
    allow: RegExp(
      '로비 (store|challenges|games|settings) . (버튼|판|글자)|'
      '(로비 scan|찍기 실패) . (버튼끼리|판이 버튼)',
    ),
    scenes: () => {
      for (final step in PhoneLobbyStep.values)
        step.name: LayoutScene(() => _lobby(step), settle: settle),
      for (final view in PhoneHomeView.values)
        '로비 ${view.name}': LayoutScene(
          () => _lobby(PhoneLobbyStep.home, view: view),
          settle: settle,
        ),
      for (final count in const [1, 4, 5, 7, 8])
        for (final phase in PhoneRoomPhase.values)
          '방 ${phase.name} $count명': LayoutScene(
            () => _room(phase, count: count),
            settle: settle,
          ),
      '게임 고르는 중': LayoutScene(
        () => _room(PhoneRoomPhase.wait, picked: false),
        settle: settle,
      ),
      '방 게임 설명': LayoutScene(
        () => _room(PhoneRoomPhase.wait, guide: true),
        settle: settle,
      ),
      '약관 실패': LayoutScene(
        () => _lobby(PhoneLobbyStep.terms, failed: true),
        settle: settle,
      ),
      '찍기 실패': LayoutScene(
        () =>
            _lobby(PhoneLobbyStep.home, view: PhoneHomeView.scan, failed: true),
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
      for (final status in PhoneEnterStatus.values)
        '입장 ${status.name}': LayoutScene(
          () => _lobby(
            PhoneLobbyStep.home,
            view: PhoneHomeView.code,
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
