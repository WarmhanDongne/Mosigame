import 'dart:async';

/// 한 소스의 최신 값(명시적인 null 포함)을 공유합니다. 마지막 구독 해제 시
/// 원본 구독과 캐시를 함께 버려 다음 세션에 이전 값을 재생하지 않습니다.
class SharedValueStreams<K, V> {
  final _channels = <K, _ValueChannel<V>>{};

  Stream<V> watch(K key, Stream<V> Function() createSource) =>
      Stream<V>.multi((listener) {
        final channel = _channels.putIfAbsent(
          key,
          () => _ValueChannel<V>(createSource, () => _channels.remove(key)),
        );
        channel.attach(listener);
      }, isBroadcast: true);
}

class _ValueChannel<T> {
  _ValueChannel(this.createSource, this.onIdle);
  final Stream<T> Function() createSource;
  final void Function() onIdle;
  final _listeners = <MultiStreamController<T>>{};
  StreamSubscription<T>? _source;
  T? _latest;
  bool _hasValue = false;
  bool _closed = false;

  void attach(MultiStreamController<T> listener) {
    _listeners.add(listener);
    if (_hasValue) listener.add(_latest as T);
    listener.onCancel = () async {
      _listeners.remove(listener);
      if (_listeners.isEmpty && !_closed) {
        _closed = true;
        onIdle();
        await _source?.cancel();
      }
    };
    if (_source != null) return;
    try {
      _source = createSource().listen(
        (value) {
          if (_closed) return;
          _latest = value;
          _hasValue = true;
          for (final target in _listeners.toList()) {
            target.add(value);
          }
        },
        onError: (Object error, StackTrace stack) {
          if (_closed) return;
          for (final target in _listeners.toList()) {
            target.addError(error, stack);
          }
        },
        onDone: () {
          if (_closed) return;
          _closed = true;
          onIdle();
          for (final target in _listeners.toList()) {
            target.close();
          }
          _listeners.clear();
        },
      );
    } catch (error, stack) {
      _closed = true;
      onIdle();
      for (final target in _listeners.toList()) {
        target.addError(error, stack);
        target.close();
      }
      _listeners.clear();
    }
  }
}
