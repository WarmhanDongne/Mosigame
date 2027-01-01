import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/sound/app_sounds.dart';
import 'package:game_kit/sound/providers/sound_provider.dart';
import 'package:project00/platform/home/newgui/common/lobby_modal.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late _Sound sound;
  late BuildContext screen;

  Future<void> pump(WidgetTester tester, {Widget? over}) => tester.pumpWidget(
    ChangeNotifierProvider<SoundProvider>.value(
      value: sound,
      child: MaterialApp(
        home: Stack(
          children: [
            Builder(
              builder: (context) {
                screen = context;
                return const SizedBox.expand();
              },
            ),
            ?over,
          ],
        ),
      ),
    ),
  );

  setUp(() {
    // 재생기는 기기에만 있어 부른 것만 적습니다.
    TestWidgetsFlutterBinding.ensureInitialized();
    for (final name in const [
      'xyz.luan/audioplayers',
      'xyz.luan/audioplayers.global',
      'xyz.luan/audioplayers.global/events',
    ]) {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(MethodChannel(name), (_) async => null);
    }
    sound = _Sound();
  });
  tearDown(() => sound.dispose());

  testWidgets('로비 창은 열고 닫을 때 정해진 소리를 낸다', (tester) async {
    await pump(tester);
    for (final (show, open) in [
      (
        () => showLobbyModal<void>(
          context: screen,
          builder: (_) => const SizedBox(),
        ),
        AppSounds.open,
      ),
      (
        () => showLobbySheet<void>(
          context: screen,
          builder: (_) => const SizedBox(),
        ),
        AppSounds.open,
      ),
      (
        () => showLobbyModal<void>(
          context: screen,
          builder: (_) => const SizedBox(),
          openSound: AppSounds.notify,
        ),
        AppSounds.notify,
      ),
    ]) {
      sound.played.clear();
      show().ignore();
      await tester.pumpAndSettle();
      expect(sound.played, [open]);
      Navigator.of(screen, rootNavigator: true).pop();
      await tester.pumpAndSettle();
      expect(sound.played, [open, AppSounds.close]);
    }
  });

  testWidgets('로비 안 창은 보일 때와 사라질 때 한 번씩만 소리를 낸다', (tester) async {
    Widget modal(bool visible, {bool sounds = true}) => LobbyModalPresence(
      visible: visible,
      sounds: sounds,
      child: const SizedBox(),
    );
    await pump(tester, over: modal(false));
    await pump(tester, over: modal(true));
    await pump(tester, over: modal(true));
    await tester.pumpAndSettle();
    await pump(tester, over: modal(false));
    await tester.pumpAndSettle();
    expect(sound.played, [AppSounds.open, AppSounds.close]);

    sound.played.clear();
    await pump(tester, over: modal(true, sounds: false));
    await tester.pumpAndSettle();
    expect(sound.played, isEmpty);
  });
}

class _Sound extends SoundProvider {
  _Sound() : super(preferences: _Preferences());

  final List<String> played = [];

  @override
  Future<void> playEffect(String assetPath) async => played.add(assetPath);
}

class _Preferences implements SharedPreferencesAsync {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
