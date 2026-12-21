import 'package:flutter/material.dart';
import 'package:project00/generated/l10n/app_localizations.dart';
import 'package:project00/platform/home/gamelist/models/game_info.dart';
import 'package:project00/platform/home/gamelist/service/game_list_service.dart';
import 'package:project00/platform/home/room/providers/room_provider.dart';
import 'package:project00/platform/home/room/services/room_service.dart';
import 'package:project00/platform/home/tablet/screens/tablet_game_detail.dart';
import 'package:project00/platform/home/tablet/widgets/tablet_game_detail_header.dart';
import 'package:project00/platform/theme/platform_theme.dart';
import 'package:game_kit/mosi_ui/mosi_game_art.dart';

void main() => runApp(const TabletGameDetailHeaderPreview());

/// 실제 태블릿 게임 상세에서 현지화 제목과 메타데이터 배치를 확인합니다.
class TabletGameDetailHeaderPreview extends StatefulWidget {
  const TabletGameDetailHeaderPreview({super.key});

  @override
  State<TabletGameDetailHeaderPreview> createState() =>
      _TabletGameDetailHeaderPreviewState();
}

class _TabletGameDetailHeaderPreviewState
    extends State<TabletGameDetailHeaderPreview> {
  static final _games = [
    GameInfo.fromJson({
      'id': 'liars_poker',
      'name': '라이어스',
      'localizedNames': {'en': 'Liars'},
      'description': '카드를 내고, 거짓말이다 싶으면 LIAR를 외치세요.',
      'minPlayers': 2,
      'maxPlayers': 6,
      'playTime': 10,
    }),
    GameInfo.fromJson({
      'id': 'final_call',
      'name': '파이널콜',
      'localizedNames': {'en': 'Final Call'},
      'description': '카드를 바꾸거나 콜하고 마지막까지 살아남으세요.',
      'minPlayers': 2,
      'maxPlayers': 8,
      'playTime': 15,
    }),
  ];

  late final RoomProvider _room = RoomProvider(
    service: _PreviewRoomService(),
    gameService: _PreviewGameService(),
  )..roomCode = 'ABCDE';
  var _gameIndex = 0;
  var _locale = const Locale('ko');
  var _backTapCount = 0;

  @override
  void dispose() {
    _room.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    locale: _locale,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    theme: PlatformTheme.light(),
    home: Scaffold(
      body: Builder(
        builder: (context) {
          final game = _games[_gameIndex];
          final theme = MosiGameArt.of(
            game.id,
            fallbackName: game.name,
          ).detailTheme.resolve(context);
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 12,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      DropdownButton<int>(
                        value: _gameIndex,
                        items: [
                          for (var index = 0; index < _games.length; index++)
                            DropdownMenuItem(
                              value: index,
                              child: Text(_games[index].name),
                            ),
                        ],
                        onChanged: (value) =>
                            setState(() => _gameIndex = value!),
                      ),
                      SegmentedButton<Locale>(
                        segments: const [
                          ButtonSegment(
                            value: Locale('ko'),
                            label: Text('한국어'),
                          ),
                          ButtonSegment(
                            value: Locale('en'),
                            label: Text('English'),
                          ),
                        ],
                        selected: {_locale},
                        onSelectionChanged: (value) =>
                            setState(() => _locale = value.single),
                      ),
                      Text('선반 버튼 탭: $_backTapCount'),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TabletGameDetailHeader(
                    theme: theme,
                    onBack: () => setState(() => _backTapCount++),
                  ),
                  Expanded(
                    child: TabletGameDetailContent(
                      game: game,
                      roomProvider: _room,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    ),
  );
}

class _PreviewRoomService implements RoomService {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _PreviewGameService implements GameService {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
