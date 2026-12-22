import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/core/layout/app_orientation.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('방향 전환은 이전 네이티브 요청이 끝난 뒤 순서대로 실행된다', () async {
    final calls = <MethodCall>[];
    final completions = <Completer<void>>[];
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) {
      if (call.method != 'SystemChrome.setPreferredOrientations') {
        return Future<void>.value();
      }
      calls.add(call);
      final completion = Completer<void>();
      completions.add(completion);
      return completion.future;
    });
    addTearDown(() {
      messenger.setMockMethodCallHandler(SystemChannels.platform, null);
      AppOrientation.resetForTesting();
    });

    final first = AppOrientation.lockPlatformLandscape();
    await Future<void>.delayed(Duration.zero);
    expect(calls, hasLength(1));

    final second = AppOrientation.lockPlatformPortrait();
    await Future<void>.delayed(Duration.zero);
    expect(calls, hasLength(1));

    completions[0].complete();
    await Future<void>.delayed(Duration.zero);
    expect(calls, hasLength(2));

    final third = AppOrientation.lockPlatformLandscape();
    await Future<void>.delayed(Duration.zero);
    expect(calls, hasLength(2));

    completions[1].complete();
    await Future<void>.delayed(Duration.zero);
    expect(calls, hasLength(3));

    completions[2].complete();
    await Future.wait([first, second, third]);

    expect(calls.map((call) => call.arguments), [
      ['DeviceOrientation.landscapeLeft', 'DeviceOrientation.landscapeRight'],
      ['DeviceOrientation.portraitUp'],
      ['DeviceOrientation.landscapeLeft', 'DeviceOrientation.landscapeRight'],
    ]);
  });
}
