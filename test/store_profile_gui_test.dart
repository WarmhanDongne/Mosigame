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
    await tester.tap(find.text('모두 끄기'));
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
    ('russian_roulette', '러시안 룰렛'),
    ('eleven', '일레븐'),
    ('strategy_yut', '전략 윷놀이'),
    // 이름을 바꿔도 같은 창입니다.
    ('eleven', '한밤의 숫자'),
  ]) {
    testWidgets('$name 설정은 표지 없는 공용 창으로 열린다', (tester) async {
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

      expect(find.byType(MosiGameCover), findsNothing);
      for (final label in [
        '설정',
        '소리',
        '모두 끄기',
        '함께하는 사람',
        '다시 시작',
        '게임 끝내기',
        '계속하기',
      ]) {
        expect(find.text(label), findsOneWidget, reason: label);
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
