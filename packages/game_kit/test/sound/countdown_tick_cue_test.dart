import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/sound/app_sounds.dart';
import 'package:game_kit/sound/countdown_tick_cue.dart';
import 'package:game_kit/sound/providers/sound_provider.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  Future<_Sound> attach(WidgetTester tester, CountdownTickCue cue) async {
    final sound = _Sound();
    await tester.pumpWidget(
      ChangeNotifierProvider<SoundProvider>.value(
        value: sound,
        child: MaterialApp(
          home: Builder(
            builder: (context) {
              cue.attach(context);
              return const SizedBox.shrink();
            },
          ),
        ),
      ),
    );
    return sound;
  }

  int deadlineIn(Duration left) =>
      DateTime.now().add(left).millisecondsSinceEpoch;

  testWidgets('마감 5초 전에 정한 소리를 한 번 내고, 차례가 먼저 끝나면 멈춘다', (tester) async {
    final cue = CountdownTickCue(asset: 'game_timer.mp3');
    final sound = await attach(tester, cue);
    final deadline = deadlineIn(const Duration(seconds: 8));

    cue.schedule(deadline);
    await tester.pump(const Duration(seconds: 2));
    expect(sound.calls, isEmpty);
    await tester.pump(const Duration(milliseconds: 1100));
    expect(sound.calls, ['play game_timer.mp3']);

    // 같은 마감이 다시 와도 겹쳐 울리지 않는다.
    cue.schedule(deadline);
    cue.schedule(null);
    await tester.pump();
    expect(sound.calls, ['play game_timer.mp3', 'stop']);
  });

  testWidgets('소리를 정하지 않으면 공용 초읽기를 쓴다', (tester) async {
    final cue = CountdownTickCue();
    final sound = await attach(tester, cue);
    cue.schedule(deadlineIn(const Duration(milliseconds: 5200)));
    await tester.pump(const Duration(milliseconds: 300));
    expect(sound.calls, ['play ${AppSounds.timer}']);
    cue.stop();
  });
}

class _Sound extends SoundProvider {
  _Sound() : super(preferences: _Preferences());

  final calls = <String>[];

  @override
  Future<void> playSustainedEffect(String assetPath, {Duration? window}) async {
    calls.add('play $assetPath');
  }

  @override
  Future<void> stopSustainedEffect() async => calls.add('stop');
}

class _Preferences extends Fake implements SharedPreferencesAsync {}
