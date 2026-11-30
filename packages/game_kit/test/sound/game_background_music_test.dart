import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/sound/game_background_music.dart';
import 'package:game_kit/sound/providers/sound_provider.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('게임 BGM은 백그라운드에서 멈추고 복귀하면 이어서 재생한다', (tester) async {
    final sound = _Sound();
    final music = GameBackgroundMusic();
    await tester.pumpWidget(
      ChangeNotifierProvider<SoundProvider>.value(
        value: sound,
        child: MaterialApp(
          home: Builder(
            builder: (context) {
              music.attach(context);
              return const SizedBox.shrink();
            },
          ),
        ),
      ),
    );

    music.start('game.m4a');
    await tester.pump();
    expect(sound.calls, ['play game.m4a']);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    expect(sound.calls.last, 'pause');

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(sound.calls.last, 'resume');

    music.dispose();
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('연출 BGM 배율은 누적되지 않고 완료와 dispose에서 복원된다', (tester) async {
    final sound = _Sound();
    final music = GameBackgroundMusic();
    await tester.pumpWidget(
      ChangeNotifierProvider<SoundProvider>.value(
        value: sound,
        child: MaterialApp(
          home: Builder(
            builder: (context) {
              music.attach(context);
              return const SizedBox.shrink();
            },
          ),
        ),
      ),
    );

    music.fadePlaybackMultiplier(
      .5,
      duration: const Duration(milliseconds: 400),
    );
    music.fadePlaybackMultiplier(
      .5,
      duration: const Duration(milliseconds: 400),
    );
    music.restorePlaybackVolume(duration: const Duration(milliseconds: 600));
    music.fadePlaybackMultiplier(
      .5,
      duration: const Duration(milliseconds: 400),
    );
    music.dispose();
    await tester.pump();

    expect(sound.calls, [
      'fade 0.5 400',
      'fade 1.0 600',
      'fade 0.5 400',
      'multiplier 1.0',
    ]);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}

class _Sound extends SoundProvider {
  _Sound() : super(preferences: _Preferences());

  final calls = <String>[];

  @override
  Future<void> playBgm(String assetPath) async => calls.add('play $assetPath');

  @override
  Future<void> pauseBgm() async => calls.add('pause');

  @override
  Future<void> resumeBgm() async => calls.add('resume');

  @override
  Future<void> stopBgm() async => calls.add('stop');

  @override
  Future<void> setBgmPlaybackMultiplier(double multiplier) async {
    calls.add('multiplier $multiplier');
  }

  @override
  Future<void> fadeBgmPlaybackMultiplier(
    double multiplier, {
    required Duration duration,
  }) async {
    calls.add('fade $multiplier ${duration.inMilliseconds}');
  }
}

class _Preferences implements SharedPreferencesAsync {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
