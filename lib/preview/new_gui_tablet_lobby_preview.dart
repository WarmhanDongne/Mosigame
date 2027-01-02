import 'dart:async';

import 'package:flutter/material.dart';
import 'package:game_kit/core/constants/room_character.dart';
import 'package:game_kit/localization/game_locale.dart';
import 'package:game_kit/mosi_ui/mosi_focusable.dart';
import 'package:project00/generated/l10n/app_localizations.dart';
import 'package:project00/platform/home/collection/lobby_progress.dart';
import 'package:project00/platform/home/newgui/common/lobby_models.dart';
import 'package:project00/platform/home/newgui/common/lobby_strings.dart';
import 'package:project00/platform/home/newgui/tablet/tablet_lobby_prototype.dart';
import 'package:project00/platform/localization/locale_settings.dart';
import 'package:project00/platform/theme/lobby_season.dart';
import 'package:project00/platform/theme/platform_theme.dart';

/// 새 태블릿 로비(시안) 미리보기입니다. 방향키·Enter·Esc로 TV 리모컨 조작도 확인합니다.
///
/// ```bash
/// flutter run -t lib/preview/new_gui_tablet_lobby_preview.dart
/// ```
void main() => runApp(const NewGuiTabletLobbyPreview());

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

  /// 행사 색으로 바로 보려면 `--dart-define=SEASON=christmas`처럼 실행합니다.
  /// (christmas·new-year·seollal·spring·chuseok·halloween)
  static const _season = String.fromEnvironment('SEASON');

  @override
  Widget build(BuildContext context) {
    GameLocale.current = _language.locale;
    LobbySeason.current = LobbySeason.of(_season);
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      locale: _language.locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: PlatformTheme.light(),
      builder: (context, child) => MosiRemoteControl(child: child!),
      home: Scaffold(
        // 생일인 사람이 들어오면 색종이와 노래가 나옵니다. 다시 누르면 나갑니다.
        floatingActionButton: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            FloatingActionButton.small(
              heroTag: 'people',
              tooltip: '한 사람 입장·퇴장',
              onPressed: () => setState(() {
                if (_players.any((player) => player.id == 'guest')) {
                  _players.removeWhere((player) => player.id == 'guest');
                  return;
                }
                _players.add(
                  LobbyPlayerView(
                    id: 'guest',
                    name: '하린',
                    characterAsset: roomCharacters[3].assetPath,
                    floatAsset: roomCharacters[3].floatAssetPath,
                    moodAsset: roomCharacters[3].moodAssetPath,
                  ),
                );
              }),
              child: const Icon(Icons.person_add_rounded),
            ),
            const SizedBox(width: 8),
            FloatingActionButton.small(
              heroTag: 'birthday',
              tooltip: '생일인 사람 입장',
              onPressed: () => setState(() {
                if (_players.any((player) => player.birthday)) {
                  _players.removeWhere((player) => player.birthday);
                  return;
                }
                _players.add(
                  LobbyPlayerView(
                    id: 'birthday',
                    name: '하준',
                    characterAsset: roomCharacters[4].assetPath,
                    floatAsset: roomCharacters[4].floatAssetPath,
                    moodAsset: roomCharacters[4].moodAssetPath,
                    birthday: true,
                  ),
                );
              }),
              child: const Icon(Icons.cake_rounded),
            ),
          ],
        ),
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
    moodAsset: roomCharacters[5].moodAssetPath,
  ),
  LobbyPlayerView(
    id: 'jw',
    name: '지우',
    characterAsset: roomCharacters[1].assetPath,
    floatAsset: roomCharacters[1].floatAssetPath,
    moodAsset: roomCharacters[1].moodAssetPath,
    offline: true,
  ),
  LobbyPlayerView(
    id: 'hs',
    name: '현서',
    characterAsset: roomCharacters[0].assetPath,
    floatAsset: roomCharacters[0].floatAssetPath,
    moodAsset: roomCharacters[0].moodAssetPath,
    isMe: true,
    canRemove: false,
  ),
];
