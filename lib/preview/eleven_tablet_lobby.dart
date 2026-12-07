import 'package:flutter/material.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:game_kit/mosi_ui/mosi_game_art.dart';
import 'package:project00/platform/home/gamelist/models/game_info.dart';
import 'package:project00/platform/home/gamelist/provider/game_list_provider.dart';
import 'package:project00/platform/home/gamelist/service/game_list_service.dart';
import 'package:project00/platform/home/room/models/room_player.dart';
import 'package:project00/platform/home/room/providers/room_provider.dart';
import 'package:project00/platform/home/room/services/room_common.dart';
import 'package:project00/platform/home/room/services/room_service.dart';
import 'package:project00/platform/home/store/services/game_bundle_service.dart';
import 'package:project00/platform/home/tablet/screens/tablet_game_detail.dart';
import 'package:project00/platform/home/tablet/widgets/tablet_game_shelf.dart';
import 'package:project00/platform/home/tablet/widgets/tablet_home_header.dart';
import 'package:project00/platform/home/tablet/widgets/tablet_lobby_content_transition.dart';
import 'package:project00/platform/home/tablet/widgets/tablet_lobby_layout.dart';
import 'package:project00/platform/home/tablet/widgets/tablet_room_panel.dart';
import 'package:project00/preview/support/preview_chrome.dart';

/// ELEVEN이 선택된 태블릿 로비(크림 바탕 · 검정 버튼) Preview입니다.
///
/// 실제 로비와 같은 헤더·선반·상세·방 패널 위젯을 쓰고, 색 연결도
/// tablet_home.dart와 같은 규칙(선반은 shelfTheme, 상세는 lobbyDetailTheme)을 씁니다.
/// Firebase 대신 가짜 방·게임 목록을 넣고, 프로필만 Firebase 로그인 없이
/// 같은 모양의 알약으로 대신합니다.
void main() => runApp(buildElevenTabletLobbyPreview());

Widget buildElevenTabletLobbyPreview() => const MosigamePreviewApp(
  title: 'ELEVEN 태블릿 로비 Preview',
  home: _ElevenTabletLobbyPreview(),
);

enum _StartState { auto, loading }

class _ElevenTabletLobbyPreview extends StatefulWidget {
  const _ElevenTabletLobbyPreview();

  @override
  State<_ElevenTabletLobbyPreview> createState() =>
      _ElevenTabletLobbyPreviewState();
}

class _ElevenTabletLobbyPreviewState extends State<_ElevenTabletLobbyPreview> {
  static final _games = [
    GameInfo.fromJson({
      'id': 'liars_poker',
      'name': '라이어스 포커',
      'description': '거짓말과 눈치로 이기는 카드 게임',
      'minPlayers': 2,
      'maxPlayers': 6,
      'playTime': 15,
    }),
    GameInfo.fromJson({
      'id': 'final_call',
      'name': '파이널콜',
      'description': '마지막까지 부르는 숫자 게임',
      'minPlayers': 2,
      'maxPlayers': 8,
      'playTime': 10,
    }),
    GameInfo.fromJson({
      'id': 'eleven',
      'name': '일레븐',
      'description': '숫자 타일을 이어 11을 만드는 두 사람의 머리싸움',
      'minPlayers': 2,
      'maxPlayers': 2,
      'playTime': 15,
    }),
    GameInfo.fromJson({
      'id': 'russian_roulette',
      'name': '러시안 룰렛',
      'description': '운과 배짱으로 버티는 게임',
      'minPlayers': 2,
      'maxPlayers': 6,
      'playTime': 10,
    }),
  ];

  static final _players = [
    _player('p1', '물안경', 'kindbear'),
    _player('p2', '양동이', 'whale'),
  ];

  late final _PreviewRoomProvider _room = _PreviewRoomProvider(_games)
    ..roomCode = 'ABCDE'
    ..players = _players;
  late final GameProvider _gameProvider = GameProvider(
    service: _PreviewGameService(_games),
    bundleService: _PreviewBundleService(),
  )..games = _games;

  String _selectedGameId = 'eleven';
  bool _detailOpen = false;
  bool _onlyPlayable = false;
  _StartState _start = _StartState.auto;
  int _feedback = 0;

  @override
  void dispose() {
    _room.dispose();
    _gameProvider.dispose();
    super.dispose();
  }

  GameInfo get _selected => _games.firstWhere((g) => g.id == _selectedGameId);

  @override
  Widget build(BuildContext context) {
    final art = MosiGameArt.of(_selectedGameId);
    // tablet_home.dart와 같은 규칙입니다.
    final theme = _detailOpen ? art.lobbyDetailTheme : art.shelfTheme;
    return Scaffold(
      body: Column(
        children: [
          PreviewControlBar(
            title: 'eleven_tablet_lobby.dart',
            child: Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                for (final count in [0, 1, 2])
                  FilledButton.tonal(
                    onPressed: () => _room.showPlayers(_players.take(count)),
                    child: Text('방 인원 $count명'),
                  ),
                FilledButton.tonal(
                  onPressed: () => setState(
                    () => _start = _start == _StartState.auto
                        ? _StartState.loading
                        : _StartState.auto,
                  ),
                  child: Text(
                    _start == _StartState.loading ? '시작: 게임 준비 중' : '시작: 기본',
                  ),
                ),
                FilledButton.tonal(
                  onPressed: () => setState(() => _feedback++),
                  child: const Text('인원 부족 효과'),
                ),
                FilledButton.tonal(
                  onPressed: () => setState(() {
                    _detailOpen = false;
                    _selectedGameId = _selectedGameId == 'eleven'
                        ? 'liars_poker'
                        : 'eleven';
                  }),
                  child: Text(
                    _selectedGameId == 'eleven' ? '다른 게임 선택' : '일레븐 선택',
                  ),
                ),
                FilledButton.tonal(
                  onPressed: () => setState(() => _detailOpen = !_detailOpen),
                  child: Text(_detailOpen ? '상세 닫기' : '설명 보기 상세 열기'),
                ),
              ],
            ),
          ),
          Expanded(
            child: TweenAnimationBuilder<Color?>(
              // 실제 로비와 같은 450ms 바탕 전환입니다.
              tween: ColorTween(end: theme.ground),
              duration: const Duration(milliseconds: 450),
              curve: Curves.easeOut,
              builder: (context, ground, child) => ColoredBox(
                key: const Key('lobby-ground'),
                color: ground!,
                child: child,
              ),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: TabletLobbyLayout(
                  header: TabletHomeHeader(
                    theme: theme,
                    onOpenStore: () {},
                    onBack: _detailOpen
                        ? () => setState(() => _detailOpen = false)
                        : null,
                    profile: _PreviewProfile(foreground: theme.fg),
                  ),
                  content: TabletLobbyContentTransition(
                    child: _detailOpen
                        ? TabletGameDetailContent(
                            key: ValueKey('lobby-detail-$_selectedGameId'),
                            game: _selected,
                            roomProvider: _room,
                          )
                        : TabletGameShelf(
                            key: const ValueKey('lobby-shelf'),
                            gameProvider: _gameProvider,
                            roomProvider: _room,
                            selectedGameId: _selectedGameId,
                            theme: theme,
                            onlyPlayable: _onlyPlayable,
                            onOnlyPlayableChanged: (value) =>
                                setState(() => _onlyPlayable = value),
                            onSelect: (game) =>
                                setState(() => _selectedGameId = game.id),
                            onOpenDetail: (_) =>
                                setState(() => _detailOpen = true),
                          ),
                  ),
                  roomPanel: TabletRoomPanel(
                    provider: _room,
                    deep: theme.deep,
                    coverGemColor: tabletRoomCoverGemColor(art.id, theme),
                    startBackground: theme.btnBg,
                    startForeground: theme.btnFg,
                    cardColor: theme.panel ?? MosiColors.white,
                    buttonShadow: theme.btnShadow,
                    maxSlots: _detailOpen ? _selected.maxPlayers : null,
                    startLoading: _start == _StartState.loading,
                    insufficientPlayersFeedback: _feedback,
                    onStart: () => setState(() => _feedback++),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 실제 [Profile]은 Firebase 로그인 사용자를 읽으므로 Preview에서는
/// 같은 크기·테두리(투명 바탕 + 글자색 테두리)의 알약으로 대신합니다.
class _PreviewProfile extends StatelessWidget {
  const _PreviewProfile({required this.foreground});

  final Color foreground;

  @override
  Widget build(BuildContext context) => Container(
    height: 48,
    padding: const EdgeInsets.fromLTRB(14, 0, 6, 0),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(999),
      border: Border.all(color: foreground, width: 2),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '모시겜진행',
          style: MosiFonts.sans(
            size: 15,
            weight: FontWeight.w700,
            color: foreground,
          ),
        ),
        const SizedBox(width: 10),
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: MosiColors.sun,
            shape: BoxShape.circle,
            border: Border.all(color: MosiColors.ink, width: 2),
          ),
        ),
      ],
    ),
  );
}

RoomPlayer _player(String uid, String nickname, String characterId) =>
    RoomPlayer(
      uid: uid,
      nickname: nickname,
      characterId: characterId,
      isConnected: true,
      seatIndex: -1,
      role: 'player',
      status: 'active',
      penaltyAttemptCount: 0,
    );

class _PreviewRoomProvider extends RoomProvider {
  // Preview는 Firebase Auth 대신 고정된 진행자 UID를 사용합니다.
  _PreviewRoomProvider(List<GameInfo> games)
    : super(
        service: _PreviewRoomService(),
        gameService: _PreviewGameService(games),
        // ignore: invalid_use_of_visible_for_testing_member
        currentUidReader: () => 'preview-controller',
      ) {
    groupGames = games;
    groupGamesLoadStatus = RoomDataLoadStatus.loaded;
  }

  void showPlayers(Iterable<RoomPlayer> value) {
    players = value.toList();
    notifyListeners();
  }

  @override
  Future<void> createRoom() async {
    roomCode = 'ABCDE';
    notifyListeners();
  }

  @override
  Future<void> closeRoom() async => showPlayers(const []);

  @override
  Future<bool> removePlayer(String uid) async {
    players = players.where((player) => player.uid != uid).toList();
    notifyListeners();
    return true;
  }
}

class _PreviewRoomService implements RoomService {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _PreviewGameService implements GameService {
  _PreviewGameService(this.games);

  final List<GameInfo> games;

  @override
  Future<List<GameInfo>> fetchGames() async => games;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _PreviewBundleService implements GameBundleService {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
