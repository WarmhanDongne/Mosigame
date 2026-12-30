import 'package:flutter/material.dart';
import 'package:game_kit/mosi_ui/mosi_game_art.dart';
import 'package:project00/generated/l10n/app_localizations.dart';
import 'package:project00/games/game_registry.dart';
import 'package:project00/platform/home/gamelist/models/game_info.dart';
import 'package:project00/platform/home/gamelist/provider/game_list_provider.dart';
import 'package:project00/platform/home/gamelist/service/game_list_service.dart';
import 'package:project00/platform/home/room/models/room_player.dart';
import 'package:project00/platform/home/room/providers/room_provider.dart';
import 'package:project00/platform/home/room/services/room_service.dart';
import 'package:project00/platform/home/tablet/widgets/tablet_game_shelf.dart';
import 'package:project00/platform/home/tablet/widgets/tablet_room_panel.dart';
import 'package:project00/platform/theme/platform_theme.dart';
import 'package:project00/platform/theme/seasonal_theme_schedule.dart';
import 'package:project00/platform/theme/special_day_theme.dart';
import 'package:project00/platform/theme/special_day_theme_widgets.dart';

void main() => runApp(const TabletGameShelfThemePreview());

/// 실제 태블릿 게임 선반을 외부 서비스 없이 그려 중앙 배치·시즌 버튼·인원 안내를 봅니다.
class TabletGameShelfThemePreview extends StatefulWidget {
  const TabletGameShelfThemePreview({super.key});

  @override
  State<TabletGameShelfThemePreview> createState() =>
      _TabletGameShelfThemePreviewState();
}

class _TabletGameShelfThemePreviewState
    extends State<TabletGameShelfThemePreview> {
  static final _liars = GameInfo.fromJson({
    'id': 'liars_poker',
    'name': '라이어스',
    'description': '카드를 내고, 거짓말이다 싶으면 LIAR를 외치세요.',
    'minPlayers': 2,
    'maxPlayers': 6,
    'playTime': 10,
  });
  static final _finalCall = GameInfo.fromJson({
    'id': 'final_call',
    'name': '파이널콜',
    'description': '카드를 바꾸거나 콜하고 마지막까지 살아남으세요.',
    'minPlayers': 2,
    'maxPlayers': 8,
    'playTime': 15,
  });
  static final _roulette = GameInfo.fromJson({
    'id': 'russian_roulette',
    'name': '러시안 룰렛',
    'description': '행동을 비공개로 고르고 총의 방향을 바꾸며 마지막 생존자를 가리는 파티 생존 게임입니다.',
    'minPlayers': 2,
    'maxPlayers': 8,
    'playTime': 5,
  });
  static final _books = [_liars, _finalCall, _roulette];

  late final RoomProvider _room =
      RoomProvider(
          service: _PreviewRoomService(),
          gameService: _PreviewGameService(),
          gameCatalog: const GameRegistry(),
        )
        ..roomCode = 'ABCDE'
        ..groupGames = _books
        ..groupGamesLoadStatus = RoomDataLoadStatus.loaded;
  late final GameProvider _games = GameProvider(service: _PreviewGameService())
    ..games = _books;
  String _selectedGameId = _liars.id;
  String _themeId = 'christmas';
  bool _twoPlayers = false;
  bool _onlyPlayable = false;

  @override
  void dispose() {
    _room.dispose();
    _games.dispose();
    super.dispose();
  }

  void _togglePlayers() {
    setState(() => _twoPlayers = !_twoPlayers);
    _room.players = _twoPlayers
        ? [
            for (final uid in ['one', 'two'])
              RoomPlayer(
                uid: uid,
                nickname: uid,
                characterId: 'kindbear',
                seatIndex: -1,
                isConnected: true,
                role: 'player',
                status: 'active',
                penaltyAttemptCount: 0,
              ),
          ]
        : [];
    _room.notifyListeners();
  }

  @override
  Widget build(BuildContext context) {
    final season = _themeId == 'none'
        ? SpecialDayThemeData.none
        : SpecialDayThemeData.fromMap({
            'id': _themeId,
            'enabled': true,
            'colors': SeasonalThemeSchedule.palette[_themeId],
          });
    return SpecialDayThemeScope(
      data: season,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        locale: const Locale('ko'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: PlatformTheme.light(specialDayTheme: season),
        home: Scaffold(
          body: SeasonalScene(
            scene: 'lobby',
            child: SafeArea(
              child: Stack(
                children: [
                  Positioned.fill(
                    child: Builder(
                      builder: (context) {
                        final shelfTheme = MosiGameArt.of(
                          _selectedGameId,
                        ).shelfTheme.resolve(context);
                        final actionColors = resolveTabletLobbyActionColors(
                          context,
                          shelfTheme,
                        );
                        return Row(
                          children: [
                            Expanded(
                              child: TabletGameShelf(
                                gameProvider: _games,
                                roomProvider: _room,
                                selectedGameId: _selectedGameId,
                                onSelect: (game) =>
                                    setState(() => _selectedGameId = game.id),
                                onOpenDetail: (_) {},
                                theme: shelfTheme,
                                onlyPlayable: _onlyPlayable,
                                onOnlyPlayableChanged: (value) =>
                                    setState(() => _onlyPlayable = value),
                              ),
                            ),
                            const SizedBox(width: 24),
                            SizedBox(
                              width: 360,
                              child: TabletRoomPanel(
                                provider: _room,
                                deep: shelfTheme.deep,
                                coverGemColor: shelfTheme.ground,
                                startBackground: actionColors.background,
                                startForeground: actionColors.foreground,
                                onStart: () {},
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                  Positioned(
                    right: 12,
                    top: 12,
                    child: Material(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          TextButton(
                            onPressed: _togglePlayers,
                            child: Text(_twoPlayers ? '2명' : '0명'),
                          ),
                          PopupMenuButton<String>(
                            tooltip: '테마 선택',
                            onSelected: (id) => setState(() => _themeId = id),
                            itemBuilder: (_) => const [
                              PopupMenuItem(
                                value: 'christmas',
                                child: Text('크리스마스'),
                              ),
                              PopupMenuItem(
                                value: 'new-year',
                                child: Text('새해'),
                              ),
                              PopupMenuItem(value: 'none', child: Text('기본')),
                            ],
                            child: const Padding(
                              padding: EdgeInsets.all(12),
                              child: Icon(Icons.palette_outlined),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PreviewRoomService implements RoomService {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _PreviewGameService implements GameService {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
