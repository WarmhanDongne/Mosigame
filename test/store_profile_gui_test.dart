// ignore: depend_on_referenced_packages
import 'package:firebase_core_platform_interface/test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/mosi_ui/mosi_game_art.dart';
import 'package:game_kit/mosi_ui/mosi_game_modal.dart';
import 'package:game_kit/models/game_room_context.dart';
import 'package:game_kit/sound/providers/sound_provider.dart';
import 'package:game_kit/tablet/widgets/game_settings_dialog.dart';
import 'package:project00/platform/home/gamelist/models/game_info.dart';
import 'package:project00/platform/profile/providers/profile_update_controller.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'support/firebase_test_bootstrap.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  TestFirebaseCoreHostApi.setUp(_FirebaseCore());
  setUpAll(initializeFirebaseAppsForTest);
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    ProfileUpdateController.instance.resetForTest();
  });

  testWidgets('음소거 후 설정을 닫았다 열어도 이전 음량으로 복원한다', (tester) async {
    tester.view.physicalSize = const Size(1194, 834);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final sound = _Sound();
    final room = _Room();
    addTearDown(sound.dispose);
    addTearDown(room.dispose);
    await tester.pumpWidget(
      ChangeNotifierProvider<SoundProvider>.value(
        value: sound,
        child: MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showDialog<void>(
                  context: context,
                  builder: (_) => TabletGameSettingsDialog(provider: room),
                ),
                child: const Text('설정 열기'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('설정 열기'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('모두 음소거'));
    await tester.pump();
    expect(sound.masterVolume, 0);
    // 공용 설정판에는 오른쪽 위 X가 없고 '계속하기'로 닫습니다.
    expect(find.byType(MosiSquareCloseButton), findsNothing);
    await tester.tap(find.text('계속하기'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('설정 열기'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('소리 다시 켜기'));
    await tester.pump();
    expect(sound.masterVolume, 30);
    expect(tester.takeException(), isNull);
  });

  for (final (id, name) in [
    ('liars_poker', '라이어스 포커'),
    ('final_call', '파이널콜'),
    ('mafia', '마피아'),
    ('holdem', '텍사스 홀덤'),
    ('russian_roulette', '러시안 룰렛'),
    ('eleven', '일레븐'),
    ('strategy_yut', '전략 윷놀이'),
    // 이름을 바꿔도 ID로 표지를 찾습니다.
    ('mafia', '한밤의 마을'),
  ]) {
    testWidgets('$name 설정에 책 커버를 게임 포스터로 표시한다', (tester) async {
      tester.view.physicalSize = const Size(1194, 834);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final sound = _Sound();
      final room = _Room(game: GameInfo.fromJson({'id': id, 'name': name}));
      addTearDown(sound.dispose);
      addTearDown(room.dispose);
      await tester.pumpWidget(
        ChangeNotifierProvider<SoundProvider>.value(
          value: sound,
          child: MaterialApp(
            home: Scaffold(body: TabletGameSettingsDialog(provider: room)),
          ),
        ),
      );

      final cover = tester.widget<MosiGameCover>(find.byType(MosiGameCover));
      expect(cover.gameId, id);
      expect(cover.width, 170);
      expect(find.text(MosiGameArt.of(id).koreanName), findsWidgets);
      if (id == 'holdem') {
        // 표지는 그림 파일 없이 코드로 그립니다.
        final art = find.byKey(const Key('holdem-cardbox-cover'));
        expect(art, findsOneWidget);
        expect(
          find.descendant(of: art, matching: find.byType(Image)),
          findsNothing,
        );
        expect(
          find.descendant(of: art, matching: find.byType(CustomPaint)),
          findsWidgets,
        );
      }
      expect(tester.takeException(), isNull);
    });
  }
}

class _FirebaseCore extends FirebaseTestCore {
  @override
  Future<List<CoreInitializeResponse>> initializeCore() async {
    final apps = await super.initializeCore();
    apps.single.options.storageBucket = 'test.appspot.com';
    return apps;
  }
}

class _Sound extends SoundProvider {
  _Sound() : super(preferences: _Preferences());
  double volume = 30;
  @override
  double get masterVolume => volume;
  @override
  void setMasterVolume(double value) {
    volume = value;
    notifyListeners();
  }
}

class _Room extends GameRoomContext {
  _Room({this.game});

  final GameRoomMetadata? game;

  @override
  String? get roomCode => null;
  @override
  GameRoomMetadata? get selectedGame => game;
  @override
  List<GameRoomPlayer> get players => [];
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Preferences implements SharedPreferencesAsync {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
