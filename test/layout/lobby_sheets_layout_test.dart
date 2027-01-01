import 'dart:async';

import 'package:flutter/material.dart';
import 'package:game_kit/core/constants/room_character.dart';
import 'package:game_kit/phone/widgets/exit_modal.dart';
import 'package:game_kit/tablet/widgets/game_settings_dialog.dart';
import 'package:project00/platform/analytics/widgets/analytics_consent_ui.dart';
import 'package:project00/platform/announcements/models/platform_announcement.dart';
import 'package:project00/platform/announcements/widgets/platform_announcement_dialog.dart';
import 'package:project00/platform/home/collection/lobby_birthday.dart';
import 'package:project00/platform/home/collection/lobby_progress.dart';
import 'package:project00/platform/home/newgui/common/lobby_modal.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_account_sheet.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_camera_permission_dialog.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_challenge_sheet.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_my_games_sheet.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_pay_request_dialog.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_store_sheet.dart';
import 'package:project00/platform/home/newgui/phone/phone_birthday_screen.dart';
import 'package:project00/platform/widgets/platform_confirm_dialog.dart';
import 'package:project00/preview/new_gui_tablet_lobby_preview.dart';
import 'package:project00/preview/support/preview_room.dart';

import 'layout_sweep.dart';

final _collection = ValueNotifier(
  const LobbyCollection(
    record: LobbyPlayRecord(
      plays: 1248,
      wins: 623,
      bestStreak: 13,
      friends: 117,
      gamesWon: 8,
    ),
    unlocked: {'icepop', 'pudding'},
  ),
);

/// 화면을 띄우자마자 [open]으로 창을 엽니다.
class _Opener extends StatefulWidget {
  const _Opener(this.open);
  final FutureOr<Object?> Function(BuildContext context) open;

  @override
  State<_Opener> createState() => _OpenerState();
}

class _OpenerState extends State<_Opener> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => unawaited(Future.sync(() => widget.open(context))),
    );
  }

  @override
  Widget build(BuildContext context) => const Scaffold(body: SizedBox.expand());
}

PlatformAnnouncement _notice(PlatformAnnouncementKind kind) =>
    PlatformAnnouncement(
      kind: kind,
      active: true,
      showStoreButton: kind == PlatformAnnouncementKind.notice,
      localized: const {
        'ko': PlatformAnnouncementCopy(
          title: '새해 맞이 새로운 게임 두 가지를 소개해요',
          body: '무거운 13과 마피아가 새로 나왔어요. 친구와 함께 태블릿 앞에 모여 즐겨 보세요.',
        ),
      },
      maintenancePeriod: kind == PlatformAnnouncementKind.maintenance
          ? '15:00 – 16:00'
          : '',
    );

Map<String, LayoutScene> _dialogs() => {
  for (final MapEntry(key: name, value: open)
      in <String, FutureOr<Object?> Function(BuildContext)>{
        '나가기 확인': (context) => showPlatformConfirmDialog(
          context: context,
          badge: LobbyModalBadge.avatar(
            assetPath: roomCharacterById(null).assetPath,
          ),
          title: '그룹에서 나갈까요?',
          message: '나가면 태블릿의 참여자 목록에서 빠져요.',
          cancelLabel: '머무르기',
          confirmLabel: '나가기',
          pendingTitle: '그룹에서 나가는 중이에요',
          pendingMessage: '끝나면 홈으로 돌아가요',
          onConfirm: () async => false,
        ),
        '결제 요청': (context) =>
            showPhonePayRequest(context, game: previewStoreGames.first),
        '카메라 권한': showPhoneCameraPermissionDialog,
        '공지': (context) => showPlatformAnnouncementDialog(
          context: context,
          announcement: _notice(PlatformAnnouncementKind.notice),
          onOpenStore: () {},
        ),
        '점검': (context) => showPlatformAnnouncementDialog(
          context: context,
          announcement: _notice(PlatformAnnouncementKind.maintenance),
        ),
        '통계 동의': (context) => showLobbyModal<bool>(
          context: context,
          builder: (_) => const AnalyticsConsentDialog(),
        ),
      }.entries)
    name: LayoutScene(() => _Opener(open), settle: const [50, 400, 900]),
};

void main() {
  setUpLayoutSweep();
  sweepLayouts(
    '로비 창 휴대폰',
    // 상점은 옆으로 넘기는 표지의 일부만 보입니다.
    allow: RegExp('상점 . 버튼이 밖으로 나감'),
    devices: sweepPhones,
    scenes: () => {
      ..._dialogs(),
      for (final MapEntry(key: name, value: open)
          in <String, FutureOr<Object?> Function(BuildContext)>{
            '내 정보': showPhoneAccountSheet,
            '내 게임': (context) => showPhoneMyGamesSheet(
              context: context,
              collection: _collection,
              games: ValueNotifier([
                ...previewLobbyGames.map((game) => game.asOwned()),
                ...previewStoreGames,
              ]),
              onMore: (_) {},
            ),
            '도전과제': (context) => showPhoneChallengeSheet(
              context: context,
              collection: _collection,
              characterId: roomCharacters.first.id,
              onClaim: (_) async => LobbyCollectionResult.done,
              onUse: (_) {},
            ),
            '상점': (context) => showPhoneStoreSheet(
              context: context,
              collection: _collection,
              games: ValueNotifier(previewStoreGames),
              characterId: roomCharacters.first.id,
              characterPrices: {
                for (final character in storeCharacters)
                  character.id: '₩11,900',
              },
              onBuyCharacter: (_) async => LobbyCollectionResult.done,
              onBuyGame: (_) async => LobbyCollectionResult.unavailable,
              onUse: (_) {},
            ),
            '생일': (context) => showPhoneBirthday(
              context,
              nickname: sweepNames.first,
              characterId: 'cat',
              gift: LobbyBirthdayGift(gameId: previewStoreGames.first.id),
              game: previewStoreGames.first,
            ),
            '게임 나가기': (context) => SharedPhoneExitModal.show(
              context,
              characterId: 'frog',
              roomCode: 'K7M2Q',
            ),
          }.entries)
        name: LayoutScene(
          () => _Opener(open),
          settle: const [50, 400, 900, 900],
        ),
    },
  );
  sweepLayouts(
    '로비 창 태블릿',
    devices: sweepTablets,
    scenes: () => {
      ..._dialogs(),
      '게임 설정': LayoutScene(
        () => Scaffold(
          body: TabletGameSettingsDialog(
            provider: PreviewRoom(
              people: [
                for (final (i, name) in sweepNames.indexed)
                  PreviewPlayer('p$i', name, 'cat', i, isConnected: i != 1),
              ],
            ),
            onRestartGame: () {},
            onEndGame: () {},
          ),
        ),
      ),
    },
  );
}
