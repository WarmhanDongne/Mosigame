import 'dart:async';

import 'package:flutter/material.dart';
import 'package:game_kit/core/constants/room_character.dart';
import 'package:game_kit/localization/game_locale.dart';
import 'package:project00/generated/l10n/app_localizations.dart';
import 'package:project00/platform/analytics/analytics_consent.dart';
import 'package:project00/platform/home/collection/lobby_progress.dart';
import 'package:project00/platform/home/newgui/common/lobby_models.dart';
import 'package:project00/platform/home/newgui/common/lobby_strings.dart';
import 'package:project00/platform/home/newgui/tablet/parts/tablet_lobby_privacy_dialog.dart';
import 'package:project00/platform/home/newgui/tablet/tablet_lobby_prototype.dart';
import 'package:project00/platform/localization/locale_settings.dart';
import 'package:project00/platform/theme/platform_theme.dart';

/// 새 태블릿 로비(시안) 미리보기입니다.
///
/// ```bash
/// flutter run -t lib/preview/new_gui_tablet_lobby_preview.dart
/// ```
void main() => runApp(const NewGuiTabletLobbyPreview());

/// 실제 계정과 섞이지 않는 미리보기 전용 동의 기록입니다.
final _privacyStore = AnalyticsConsentStore(
  accountScope: () => 'tablet-lobby-preview',
);
final _privacyTracker = MosigameAnalytics(
  store: _privacyStore,
  useFirebase: false,
);

class NewGuiTabletLobbyPreview extends StatefulWidget {
  const NewGuiTabletLobbyPreview({super.key});

  @override
  State<NewGuiTabletLobbyPreview> createState() =>
      _NewGuiTabletLobbyPreviewState();
}

class _NewGuiTabletLobbyPreviewState extends State<NewGuiTabletLobbyPreview> {
  AppLanguage _language = AppLanguage.korean;
  final _players = [...previewLobbyPlayers];
  String _selectedId = previewLobbyGames.first.id;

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
          builder: (context) => TabletLobbyPrototype(
            games: previewLobbyGames,
            storeGames: previewStoreGames,
            players: List.of(_players),
            roomCode: 'K7M2Q',
            selectedGameId: _selectedId,
            languageCode: _language.name,
            demoSeating: true,
            // 실제 앱처럼 참여자를 모두 내보내면 안내 문구가 뜹니다.
            onOpenTutorial: (game) => ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(
                SnackBar(
                  content: Text(
                    _players.isEmpty
                        ? TabletLobbyText.guideNeedsPlayers
                        : '${game.name} · ${TabletLobbyText.fullGuide}',
                  ),
                ),
              ),
            onSelectGame: (game) => setState(() => _selectedId = game.id),
            onRemovePlayer: (target) =>
                setState(() => _players.removeWhere((p) => p.id == target.id)),
            onLanguage: (option) => setState(() => _language = option.language),
            onRequestPayment: (_, _) => _previewPayment(),
            onPrivacy: () => unawaited(
              showTabletLobbyPrivacy(
                context,
                store: _privacyStore,
                tracker: _privacyTracker,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 요청 보냄 → 휴대폰에서 결제 중 → 구매 완료를 흉내 냅니다.
Stream<LobbyPayRequestStatus> _previewPayment() async* {
  yield LobbyPayRequestStatus.sent;
  await Future<void>.delayed(const Duration(milliseconds: 1600));
  yield LobbyPayRequestStatus.paying;
  await Future<void>.delayed(const Duration(milliseconds: 2200));
  yield LobbyPayRequestStatus.done;
}

/// 미리보기용 가짜 게임입니다. 실제 화면과 같은 위젯에 넣습니다.
final List<LobbyGameView> previewLobbyGames = <LobbyGameView>[
  const LobbyGameView(
    id: 'final_call',
    name: '파이널콜',
    players: '2–6',
    playTime: 15,
    description: '팀과 함께 마지막까지 하트를 지키세요!',
    hasTutorial: true,
  ),
  const LobbyGameView(
    id: 'liars_poker',
    name: '라이어스',
    players: '2–6',
    playTime: 15,
    description: '속이거나 간파하거나, 마지막 한 명이 남을 때까지.',
    hasTutorial: true,
  ),
  const LobbyGameView(
    id: 'russian_roulette',
    name: '러시안 룰렛',
    coverTitle: '러시안\n룰렛',
    players: '2–6',
    playTime: 10,
    description: '한 발의 운을 걸고 차례를 넘기세요.',
    hasTutorial: true,
  ),
  const LobbyGameView(
    id: 'holdem',
    name: '텍사스 홀덤',
    coverTitle: '텍사스\n홀덤',
    players: '2–8',
    playTime: 20,
    description: '두 장의 손패로 판을 읽는 고전 포커.',
  ),
  const LobbyGameView(
    id: 'mafia',
    name: '마피아',
    players: '5–11',
    playTime: 20,
    description: '밤과 낮을 오가며 거짓말쟁이를 찾습니다.',
  ),
  const LobbyGameView(
    id: 'yut',
    name: '윷놀이',
    players: '2–4',
    playTime: 20,
    description: '윷을 던져 말을 옮기는 명절 놀이.',
  ),
];

/// 미리보기용 상점 목록입니다.
final List<LobbyGameView> previewStoreGames = <LobbyGameView>[
  const LobbyGameView(
    id: 'holdem',
    name: '텍사스 홀덤',
    coverTitle: '텍사스\n홀덤',
    players: '2–8',
    playTime: 20,
    price: '₩5,900',
  ),
  const LobbyGameView(
    id: 'mafia',
    name: '마피아',
    players: '5–11',
    playTime: 20,
    price: '₩4,900',
  ),
  const LobbyGameView(
    id: 'yut',
    name: '윷놀이',
    players: '2–4',
    playTime: 20,
    price: '₩3,900',
    owned: true,
  ),
  const LobbyGameView(
    id: 'eleven',
    name: '일레븐',
    players: '2–4',
    playTime: 15,
    price: '₩6,900',
  ),
];

/// 미리보기용 참여자입니다.
final List<LobbyPlayerView> previewLobbyPlayers = <LobbyPlayerView>[
  LobbyPlayerView(
    id: 'mj',
    name: '민준',
    characterAsset: roomCharacters[5].assetPath,
    floatAsset: roomCharacters[5].floatAssetPath,
  ),
  LobbyPlayerView(
    id: 'jw',
    name: '지우',
    characterAsset: roomCharacters[1].assetPath,
    floatAsset: roomCharacters[1].floatAssetPath,
    offline: true,
  ),
  LobbyPlayerView(
    id: 'hs',
    name: '현서',
    characterAsset: roomCharacters[0].assetPath,
    floatAsset: roomCharacters[0].floatAssetPath,
    isMe: true,
    canRemove: false,
  ),
];
