import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/sound/game_background_music.dart';
import 'package:game_kit/sound/providers/sound_provider.dart';
import 'package:game_kit/widgets/game_exit_route.dart';
import 'package:project00/platform/sound/lobby_music.dart';
import 'package:project00/platform/theme/special_day_theme.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('안내와 자리 배치 route 동안 로비 곡이 끊기지 않고 게임 진입 때 멈춘다', (tester) async {
    final sound = _Sound();
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      ChangeNotifierProvider<SoundProvider>.value(
        value: sound,
        child: MaterialApp(
          navigatorKey: navigator,
          home: LobbyMusic(
            track: LobbyTracks.lobby,
            child: Builder(
              builder: (context) => Scaffold(
                body: TextButton(
                  onPressed: () => LobbyMusic.keepPlayingDuringRoute(
                    context,
                    () => Navigator.of(context).push<void>(
                      MaterialPageRoute<void>(
                        builder: (_) => const Scaffold(body: Text('자리 배치')),
                      ),
                    ),
                  ),
                  child: const Text('안내 열기'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(sound.calls, ['play ${LobbyTracks.lobby}']);

    await tester.tap(find.text('안내 열기'));
    await tester.pumpAndSettle();
    expect(sound.calls, ['play ${LobbyTracks.lobby}']);
    navigator.currentState!.pop();
    await tester.pumpAndSettle();
    expect(sound.calls, ['play ${LobbyTracks.lobby}']);

    await tester.tap(find.text('안내 열기'));
    await tester.pumpAndSettle();
    expect(sound.calls, ['play ${LobbyTracks.lobby}']);
    navigator.currentState!.pushReplacement<void, void>(
      MaterialPageRoute<void>(builder: (_) => const Scaffold(body: Text('게임'))),
    );
    await tester.pumpAndSettle();
    expect(sound.calls, [
      'play ${LobbyTracks.lobby}',
      'stop ${LobbyTracks.lobby}',
    ]);
  });

  test('시즌 로비·상점·폭죽 음악 파일이 앱 자산에 포함된다', () async {
    final lobby = await rootBundle.load(LobbyTracks.christmasLobby);
    final newYearLobby = await rootBundle.load(LobbyTracks.newYearLobby);
    final fireworks = await rootBundle.load(LobbyTracks.newYearFireworks);
    final store = await rootBundle.load(LobbyTracks.christmasStore);
    expect(lobby.lengthInBytes, greaterThan(0));
    expect(newYearLobby.lengthInBytes, greaterThan(0));
    expect(fireworks.lengthInBytes, greaterThan(0));
    expect(store.lengthInBytes, greaterThan(0));
  });

  test('시즌별 로비 음악과 새해 폭죽 효과음을 선택한다', () {
    expect(
      LobbyTracks.lobbyForSeason(SpecialDayThemeData.none),
      LobbyTracks.lobby,
    );
    expect(
      LobbyTracks.lobbyForSeason(
        const SpecialDayThemeData(id: 'christmas', enabled: true),
      ),
      LobbyTracks.christmasLobby,
    );
    expect(
      LobbyTracks.lobbyForSeason(
        const SpecialDayThemeData(id: 'new-year', enabled: true),
      ),
      LobbyTracks.newYearLobby,
    );
    expect(
      LobbyTracks.lobbyEffectForSeason(
        const SpecialDayThemeData(id: 'new-year', enabled: true),
      ),
      LobbyTracks.newYearFireworks,
    );
    expect(
      LobbyTracks.lobbyEffectForSeason(
        const SpecialDayThemeData(id: 'christmas', enabled: true),
      ),
      isNull,
    );
    expect(
      LobbyTracks.storeForSeason(SpecialDayThemeData.none),
      LobbyTracks.store,
    );
    expect(
      LobbyTracks.storeForSeason(
        const SpecialDayThemeData(id: 'christmas', enabled: true),
      ),
      LobbyTracks.christmasStore,
    );
    expect(
      LobbyTracks.storeForSeason(const SpecialDayThemeData(id: 'christmas')),
      LobbyTracks.store,
    );
    expect(
      LobbyTracks.storeForSeason(
        const SpecialDayThemeData(id: 'new-year', enabled: true),
      ),
      LobbyTracks.store,
    );
  });

  testWidgets('시즌 로비 음악을 교체하고 해제하면 기본곡으로 돌아온다', (tester) async {
    final sound = _Sound();
    Future<void> showSeason(SpecialDayThemeData season) async {
      await tester.pumpWidget(
        ChangeNotifierProvider<SoundProvider>.value(
          value: sound,
          child: MaterialApp(
            home: LobbyMusic(
              track: LobbyTracks.lobbyForSeason(season),
              child: const Scaffold(body: Text('로비')),
            ),
          ),
        ),
      );
      await tester.pump();
    }

    await showSeason(SpecialDayThemeData.none);
    expect(sound.calls.last, 'play ${LobbyTracks.lobby}');
    await showSeason(const SpecialDayThemeData(id: 'christmas', enabled: true));
    expect(sound.calls.last, 'play ${LobbyTracks.christmasLobby}');
    await showSeason(const SpecialDayThemeData(id: 'christmas'));
    expect(sound.calls.last, 'play ${LobbyTracks.lobby}');
    await showSeason(const SpecialDayThemeData(id: 'new-year', enabled: true));
    expect(sound.calls.last, 'play ${LobbyTracks.newYearLobby}');
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets('새해 로비에서는 BGM과 폭죽 효과음을 함께 시작한다', (tester) async {
    final sound = _Sound();
    await tester.pumpWidget(
      ChangeNotifierProvider<SoundProvider>.value(
        value: sound,
        child: const MaterialApp(
          home: LobbyMusic(
            track: LobbyTracks.newYearLobby,
            ambientEffect: LobbyTracks.newYearFireworks,
            child: Scaffold(body: Text('새해 로비')),
          ),
        ),
      ),
    );
    for (var i = 0; i < 3; i++) {
      await tester.pump();
    }

    expect(sound.calls, contains('play ${LobbyTracks.newYearLobby}'));
    expect(
      sound.calls,
      contains('play ambient ${LobbyTracks.newYearFireworks}'),
    );

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    expect(sound.calls, contains('stop ambient'));
  });

  testWidgets('로비 곡은 상점에서 상점 곡으로 바뀌고 게임 화면에서는 멈췄다가 돌아오면 다시 흐른다', (
    tester,
  ) async {
    final sound = _Sound();
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      ChangeNotifierProvider<SoundProvider>.value(
        value: sound,
        child: MaterialApp(
          navigatorKey: navigator,
          home: const LobbyMusic(
            track: LobbyTracks.lobby,
            child: Scaffold(body: Text('로비')),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(sound.calls, ['play ${LobbyTracks.lobby}']);

    // 설정 같은 모달이 떠도 곡은 그대로입니다.
    showDialog<void>(
      context: navigator.currentContext!,
      builder: (_) => const AlertDialog(content: Text('설정')),
    );
    await tester.pumpAndSettle();
    expect(sound.calls, ['play ${LobbyTracks.lobby}']);
    navigator.currentState!.pop();
    await tester.pumpAndSettle();

    navigator.currentState!.push(
      MaterialPageRoute<void>(
        builder: (_) => const LobbyMusic(
          track: LobbyTracks.store,
          child: Scaffold(body: Text('상점')),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(sound.calls.last, 'play ${LobbyTracks.store}');
    navigator.currentState!.pop();
    await tester.pumpAndSettle();
    expect(sound.calls.last, 'play ${LobbyTracks.lobby}');

    sound.calls.clear();
    navigator.currentState!.push(
      MaterialPageRoute<void>(builder: (_) => const Scaffold(body: Text('게임'))),
    );
    await tester.pumpAndSettle();
    expect(sound.calls, ['stop ${LobbyTracks.lobby}']);
    navigator.currentState!.pop();
    await tester.pumpAndSettle();
    expect(sound.calls, [
      'stop ${LobbyTracks.lobby}',
      'play ${LobbyTracks.lobby}',
    ]);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    expect(sound.calls.last, 'stop ${LobbyTracks.lobby}');
  });

  testWidgets('게임이 끝나거나 진행 중에 나와도 로비 곡이 계속 흐른다', (tester) async {
    final sound = _Channel();
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      ChangeNotifierProvider<SoundProvider>.value(
        value: sound,
        child: MaterialApp(
          navigatorKey: navigator,
          home: const LobbyMusic(
            track: LobbyTracks.lobby,
            child: Scaffold(body: Text('로비')),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(sound.current, LobbyTracks.lobby);

    navigator.currentState!.push(
      GameCoverEntryPageRoute<void>(
        pageBuilder: (_, _, _) => const _Game(),
        cover: (_) => const SizedBox.expand(),
      ),
    );
    await tester.pumpAndSettle();
    expect(sound.current, _Game.track);

    // 로비는 게임이 걷히기 시작할 때 곡을 틀고, 게임은 다 걷힌 뒤에 정리됩니다.
    navigator.currentState!.pop();
    await tester.pumpAndSettle();
    expect(find.byType(_Game), findsNothing);
    expect(sound.current, LobbyTracks.lobby);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    expect(sound.current, isNull);
  });

  testWidgets('앱이 백그라운드로 가면 멈추고 돌아오면 다시 재생한다', (tester) async {
    final sound = _Sound();
    await tester.pumpWidget(
      ChangeNotifierProvider<SoundProvider>.value(
        value: sound,
        child: const MaterialApp(
          home: LobbyMusic(
            track: LobbyTracks.lobby,
            child: Scaffold(body: Text('로비')),
          ),
        ),
      ),
    );
    await tester.pump();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    expect(sound.calls.last, 'stop ${LobbyTracks.lobby}');
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    expect(sound.calls.last, 'play ${LobbyTracks.lobby}');
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });
}

class _Sound extends SoundProvider {
  _Sound() : super(preferences: _Preferences());

  final calls = <String>[];

  @override
  Future<void> playBgm(String assetPath) async => calls.add('play $assetPath');

  @override
  Future<void> stopBgm() async => calls.add('stop');

  @override
  Future<void> stopBgmIfCurrent(String assetPath) async {
    calls.add('stop $assetPath');
  }

  @override
  Future<void> playSustainedEffect(String assetPath, {Duration? window}) async {
    calls.add('play ambient $assetPath');
  }

  @override
  Future<void> stopSustainedEffect() async {
    calls.add('stop ambient');
  }
}

/// 실제 앱처럼 곡이 하나만 나오는 채널입니다.
class _Channel extends _Sound {
  String? current;

  @override
  Future<void> playBgm(String assetPath) async => current = assetPath;

  @override
  Future<void> stopBgm() async => current = null;

  @override
  Future<void> stopBgmIfCurrent(String assetPath) async {
    if (current == assetPath) current = null;
  }
}

class _Game extends StatefulWidget {
  const _Game();
  static const track = 'game.mp3';

  @override
  State<_Game> createState() => _GameState();
}

class _GameState extends State<_Game> {
  final _music = GameBackgroundMusic();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _music
      ..attach(context)
      ..start(_Game.track);
  }

  @override
  void dispose() {
    _music.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => const Scaffold(body: Text('게임'));
}

class _Preferences implements SharedPreferencesAsync {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
