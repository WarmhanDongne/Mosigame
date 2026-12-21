import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/services/shared_value_streams.dart';

void main() {
  test(
    'source setup failure closes consumers and permits a fresh subscription',
    () async {
      final shared = SharedValueStreams<String, String>();
      await expectLater(
        shared.watch('room', () => throw StateError('setup')),
        emitsInOrder([emitsError(isA<StateError>()), emitsDone]),
      );
      await expectLater(
        shared.watch('room', () => Stream.value('ready')),
        emitsInOrder(['ready', emitsDone]),
      );
    },
  );
  test(
    'listeners share one source, replay null, and release the last listener',
    () async {
      final shared = SharedValueStreams<String, String?>();
      var starts = 0;
      var stops = 0;
      late StreamController<String?> source;
      Stream<String?> create() {
        starts++;
        source = StreamController<String?>(
          onCancel: () {
            stops++;
          },
        );
        return source.stream;
      }

      final values = <String?>[];
      final first = shared.watch('room', create).listen(values.add);
      source.add(null);
      await Future<void>.delayed(Duration.zero);
      final lateValues = <String?>[];
      final second = shared.watch('room', create).listen(lateValues.add);
      await Future<void>.delayed(Duration.zero);
      expect(starts, 1);
      expect(lateValues, [null]);
      await first.cancel();
      expect(stops, 0);
      source.add('playing');
      await Future<void>.delayed(Duration.zero);
      expect(lateValues, [null, 'playing']);
      await second.cancel();
      expect(stops, 1);
      final fresh = <String?>[];
      final third = shared.watch('room', create).listen(fresh.add);
      await Future<void>.delayed(Duration.zero);
      expect(starts, 2);
      expect(fresh, isEmpty);
      await third.cancel();
    },
  );

  test('room errors remain errors and rooms do not share data', () async {
    final shared = SharedValueStreams<String, String>();
    final a = StreamController<String>();
    final b = StreamController<String>();
    final errors = <Object>[];
    final values = <String>[];
    final one = shared
        .watch('a', () => a.stream)
        .listen((_) {}, onError: errors.add);
    final two = shared.watch('b', () => b.stream).listen(values.add);
    a.addError(StateError('denied'));
    b.add('waiting');
    await Future<void>.delayed(Duration.zero);
    expect(errors.single, isA<StateError>());
    expect(values, ['waiting']);
    await one.cancel();
    await two.cancel();
  });
}
