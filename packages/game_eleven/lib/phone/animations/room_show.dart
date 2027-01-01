// [room_show.dart] 는 ELEVEN 휴대폰 방에서 내 캐릭터가 언제 오고 밀고 가는지 재생하는 파일이다.
//
// - [Package] : ELEVEN
// - [Animation] : 도착 → 대기 → 끙끙 밀기 → 떠남, 그리고 끝난 화면의 시간
//
// 캐릭터는 휴대폰과 태블릿 중 한 곳에만 있다. 화면은 상태만 알려 주고(sync·push·cancelPush),
// 시간은 바깥(Ticker)이 advance로 흘린다. 그리기는 room_painter.dart가 한다.

// ========================[ import ]==========================
import 'package:flutter/widgets.dart';
import 'package:game_eleven/shared/noir/noir_motion.dart';

// ============================================================

enum ElevenRoomActor {
  /// 휴대폰에 없음(태블릿에 있거나 화면이 막 열림).
  away,

  /// 위에서 뛰어내려 받침에 선다.
  arriving,

  /// 받침에 서 있다.
  here,

  /// 카드를 밀어 태블릿으로 올려 보낸다.
  pushing,
}

/// 밀고 있는 카드 한 장입니다.
@immutable
class ElevenRoomPush {
  const ElevenRoomPush({
    required this.value,
    required this.from,
    this.auto = false,
  });

  final int value;

  /// 트레이에서 집어 든 자리.
  final Offset from;

  /// 시간 초과로 급하게 미는지.
  final bool auto;

  double get length => auto ? ElevenRoomMotion.autoPush : ElevenRoomMotion.push;
}

/// 값 없이 알리기만 하는 신호입니다.
class ElevenRoomSignal extends ChangeNotifier {
  void send() => notifyListeners();
}

class ElevenRoomShow extends ChangeNotifier {
  ElevenRoomActor _actor = ElevenRoomActor.away;
  double _time = 0;
  double _clock = 0;
  ElevenRoomPush? _push;
  double? _endTime;
  double? _introTime;

  /// 이번 차례에 이미 밀었는지. 서버 응답이 오기 전에 다시 나타나지 않게 한다.
  bool _sent = false;

  /// 인트로·내려오기·도착·밀기의 시작과 끝, 종료 화면의 마디가 바뀔 때만 알립니다(위젯 다시 그리기용).
  final ElevenRoomSignal changed = ElevenRoomSignal();

  ElevenRoomActor get actor => _actor;

  /// 지금 동작이 시작된 뒤 흐른 시간(초). 도착을 기다리는 동안은 음수입니다.
  double get time => _time;
  double get clock => _clock;
  ElevenRoomPush? get push => _push;
  bool get pushing => _actor == ElevenRoomActor.pushing;

  /// 내 차례는 왔지만 캐릭터가 아직 태블릿에서 나오는 중인지.
  bool get waiting => _actor == ElevenRoomActor.arriving && _time < 0;

  /// 캐릭터가 오는 중이라(내려오는 동안까지) 아직 카드를 밀 수 없는지.
  bool get arriving => _actor == ElevenRoomActor.arriving;

  /// 끝난 화면이 열린 뒤 흐른 시간(초). 끝나지 않았으면 null입니다.
  double? get endTime => _endTime;
  bool get endRevealed =>
      (_endTime ?? 0) >=
      ElevenRoomMotion.endReveal - ElevenRoomMotion.endRollAt;
  bool get endFooter =>
      (_endTime ?? 0) >=
      ElevenRoomMotion.endFooter - ElevenRoomMotion.endRollAt;

  /// 시작 인트로가 시작된 뒤 흐른 시간(초). 인트로가 아니면 null입니다.
  double? get introTime => _introTime;
  bool get introducing => _introTime != null;

  /// 움직이는 것이 남아 있는지. 없으면 Ticker를 멈춰도 됩니다.
  bool get moving =>
      introducing ||
      _actor != ElevenRoomActor.away ||
      (_endTime != null &&
          _endTime! < ElevenRoomMotion.end - ElevenRoomMotion.endRollAt);

  /// 시작 인트로(손전등 수색)를 처음부터 틉니다. 태블릿과 같은 시각표입니다.
  void startIntro() {
    _introTime = 0;
    _tell();
  }

  /// 인트로가 남아 있으면 바로 접습니다(벌써 뽑기가 진행된 때).
  void endIntro() {
    if (!introducing) return;
    _introTime = null;
    _tell();
  }

  /// 캐릭터가 휴대폰에 있어야 하는지([here])를 알립니다.
  void sync({
    required bool here,
    double arriveAfter = 0,
    required bool animate,
  }) {
    if (!here) {
      _sent = false;
      if (_actor == ElevenRoomActor.away || (pushing && animate)) return;
      _set(ElevenRoomActor.away);
      return;
    }
    // 화면이 꺼진 사이 다음 차례가 왔으면 지난 차례의 밀기가 남아 있을 수 있다. 새로 온다.
    if (_sent || arriving || _actor == ElevenRoomActor.here) return;
    if (animate) {
      _set(ElevenRoomActor.arriving, -arriveAfter);
    } else {
      _set(ElevenRoomActor.here);
    }
  }

  /// 라운드나 판이 바뀌었습니다. 지난 차례에 민 기록을 지웁니다.
  void newTurn() => _sent = false;

  /// 카드를 밀기 시작합니다. [animate]가 false면 바로 떠난 것으로 둡니다.
  void startPush(ElevenRoomPush push, {required bool animate}) {
    _sent = true;
    if (!animate) {
      _set(ElevenRoomActor.away);
      return;
    }
    _push = push;
    _set(ElevenRoomActor.pushing);
  }

  /// 서버가 받지 않았습니다. 캐릭터가 카드를 들고 돌아옵니다.
  void cancelPush({required bool animate}) {
    if (!_sent) return;
    _sent = false;
    _set(animate ? ElevenRoomActor.arriving : ElevenRoomActor.here);
  }

  /// 끝난 화면을 엽니다(점수 룰렛부터). [animate]가 false면 다 공개된 모습입니다.
  void startEnd({required bool animate}) {
    if (_endTime != null) return;
    _actor = ElevenRoomActor.away;
    _push = null;
    _endTime = animate ? 0 : ElevenRoomMotion.end;
    _tell();
  }

  /// 새 판이 시작되어 끝난 화면을 닫습니다.
  void clearEnd() {
    if (_endTime == null) return;
    _endTime = null;
    _tell();
  }

  /// 동작 줄이기로 바뀌면 남은 움직임을 건너뜁니다.
  void finish() {
    if (_actor == ElevenRoomActor.arriving) _set(ElevenRoomActor.here);
    if (pushing) _set(ElevenRoomActor.away);
    if (_endTime != null) _endTime = ElevenRoomMotion.end;
    _introTime = null;
    _clock = 0;
    _tell();
  }

  void advance(double seconds) {
    if (seconds <= 0) return;
    final waited = waiting;
    _clock += seconds;
    _time += seconds;
    var turned = waited && !waiting;
    if (_actor == ElevenRoomActor.arriving &&
        _time >= ElevenRoomMotion.arrive) {
      _actor = ElevenRoomActor.here;
      _time = 0;
      turned = true;
    } else if (pushing && _time >= _push!.length) {
      _actor = ElevenRoomActor.away;
      _push = null;
      _time = 0;
      turned = true;
    }
    if (_endTime case final before?) {
      final (revealed, footer) = (endRevealed, endFooter);
      _endTime = before + seconds;
      turned |= revealed != endRevealed || footer != endFooter;
    }
    if (_introTime case final before?) {
      final now = before + seconds;
      _introTime = now < ElevenIntroMotion.length ? now : null;
      turned |= _introTime == null;
    }
    if (turned) changed.send();
    notifyListeners();
  }

  void _set(ElevenRoomActor actor, [double time = 0]) {
    _actor = actor;
    _time = time;
    if (actor != ElevenRoomActor.pushing) _push = null;
    _tell();
  }

  void _tell() {
    changed.send();
    notifyListeners();
  }

  @override
  void dispose() {
    changed.dispose();
    super.dispose();
  }
}
