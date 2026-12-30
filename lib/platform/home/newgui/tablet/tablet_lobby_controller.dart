import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:flutter/scheduler.dart';
import 'package:project00/platform/home/newgui/common/lobby_sphere.dart';

/// 태블릿 로비가 지금 보여 주는 화면입니다.
///
/// `to*`/`from*`은 구가 도는 동안의 중간 상태입니다. 그동안에는 어떤 화면도
/// 완전히 보이지 않고, 구만 돌아갑니다.
enum TabletLobbyPhase {
  boot,
  join,
  toJoin,
  fromJoin,
  lobby,
  toStore,
  store,
  fromStore,
  toLang,
  lang,
  fromLang,
  toSeat,
  seat,
  fromSeat,
  toDetail,
  detail,
  fromDetail,
  toStoreDetail,
  storeDetail,
  fromStoreDetail,
  pay;

  bool get isDetail =>
      this == TabletLobbyPhase.detail || this == TabletLobbyPhase.storeDetail;
}

/// 자리 배치에서 사람 카드를 놓는 방식입니다.
enum SeatArrangement { side, corner }

/// 구를 돌리는 모든 움직임을 한곳에서 관리합니다.
///
/// 시안의 애니메이션(회전·줌·사라짐·되돌아오기)을 같은 시간·같은 곡선으로
/// 옮겼습니다. 화면 위젯은 이 컨트롤러가 들려주는 [motion]만 그립니다.
class TabletLobbyController extends ChangeNotifier {
  TabletLobbyController({
    required TickerProvider vsync,
    this.reduceMotion = false,
    bool startFromBoot = true,
    this.slotCount = 6,
    this.storeCount = 4,
  }) {
    _ticker = vsync.createTicker(_onTick);
    if (startFromBoot) {
      _boot = _Boot(
        start: Duration.zero,
        duration: const Duration(milliseconds: 2800),
      );
      _zoom = -1.6;
      _rotationY = -140;
      _rotationX = 14;
      _phase = TabletLobbyPhase.boot;
    } else {
      _phase = TabletLobbyPhase.lobby;
      _blank = false;
    }
    _syncTicker();
  }

  /// 움직임을 줄이는 설정이 켜져 있으면 회전을 건너뛰고 결과만 보여 줍니다.
  final bool reduceMotion;

  /// 구에 놓을 게임 표지 수입니다.
  int slotCount;

  /// 상점 표지 수입니다. 목록을 늦게 읽어 와도 화면이 맞춰 바꿉니다.
  int storeCount;

  late final Ticker _ticker;

  /// 시계를 다시 켤 때마다 0부터 세므로, 멈춘 시각을 더해 이어 갑니다.
  Duration _startedAt = Duration.zero;
  Duration _now = Duration.zero;

  TabletLobbyPhase _phase = TabletLobbyPhase.boot;
  double _rotationX = 0;
  double _rotationY = 0;
  double _zoom = 0;
  double _latitude = 0;
  double _dip = 1;
  double _fade = 0;
  bool _blank = true;
  bool _store = false;
  double _storeX = 0;
  double _storeY = 0;
  _Point? _storeTarget;
  bool _bootDone = false;

  int _selected = 0;
  int _storeSelected = 0;
  SeatArrangement _seatMode = SeatArrangement.corner;

  _Spin? _spin;
  _SeatAnim? _seatAnim;
  _Target? _target;
  _Boot? _boot;

  double _home = 0;
  double _languageBase = 0;
  double _joinHomeRotationY = 0;
  double _joinHomeLatitude = 0;

  /// 입장 화면에서 QR 칸이 놓이는 경도입니다. 구가 굴러 멈추면 이 칸이
  /// 정면 가운데에 옵니다.
  double _joinLongitude = 0;

  bool _dragging = false;
  Offset _dragStart = Offset.zero;
  double _dragRotationX = 0;

  /// 끌기 시작할 때의 (줄, 칸) 회전입니다. 로비와 상점이 함께 씁니다.
  _Point _dragFrom = const _Point(0, 0);

  /// 손을 뗀 뒤 미끄러지는 빠르기(초당 도)입니다.
  _Point? _glide;

  /// 가운데에 게임이 없이 멈춰 있으면 가장 가까운 게임을 데려오는 시계입니다.
  Timer? _settleTimer;

  TabletLobbyPhase get phase => _phase;
  int get selected => _selected;
  int get storeSelected => _storeSelected;
  SeatArrangement get seatMode => _seatMode;
  bool get bootFinished => _bootDone;
  bool get isBusy => _spin != null || _seatAnim != null;
  bool get dragging => _dragging;

  /// 구 말고 다른 화면까지 다시 그려야 하는 상태입니다. 구가 돌기만 하는
  /// 동안에는 같은 값입니다.
  Object get screen => (_phase, _selected, _storeSelected, _seatMode, _store);

  /// 지금 구가 놓인 모습입니다.
  LobbySphereMotion get motion => LobbySphereMotion(
    rotationX: _rotationX,
    rotationY: _rotationY,
    zoom: _zoom,
    latitude: _latitude,
    dip: _dip,
    fade: _fade,
    store: _store,
    storeX: _storeX,
    storeY: _storeY,
    blank: _blank,
  );

  /// 입장 화면 QR 칸의 경도입니다.
  double get joinLongitude => _joinLongitude;

  /// 언어판이 놓인 경도입니다.
  double get languageLongitude => _languageBase;

  @override
  void dispose() {
    _settleTimer?.cancel();
    _ticker.dispose();
    super.dispose();
  }

  //=======================[ 시간 흐름 ]==============================

  /// 움직일 것이 있는지입니다. 손으로 돌리는 동안에는 손가락이 움직입니다.
  bool get _moving =>
      _boot != null ||
      _seatAnim != null ||
      _spin != null ||
      _storeTarget != null ||
      _glide != null ||
      (_target != null && !_dragging);

  /// 움직일 것이 있을 때만 시계를 돌립니다. 켜 둔 태블릿이 가만히 있는 로비를
  /// 매 프레임 다시 그리지 않게 합니다.
  void _syncTicker() {
    if (_moving == _ticker.isActive) return;
    if (_ticker.isActive) {
      _ticker.stop();
      return;
    }
    _startedAt = _now;
    unawaited(_ticker.start());
  }

  /// 움직임은 모두 이 알림으로 끝나므로 시계도 여기서만 켜고 끕니다.
  @override
  void notifyListeners() {
    _syncTicker();
    super.notifyListeners();
  }

  void _onTick(Duration elapsed) {
    final previous = _now;
    _now = _startedAt + elapsed;
    final dt = (_now - previous).inMicroseconds / 1000000;
    var changed = false;

    final boot = _boot;
    final seat = _seatAnim;
    final spin = _spin;
    if (boot != null) {
      changed = _tickBoot(boot);
    } else if (seat != null) {
      changed = _tickSeat(seat);
    } else if (spin != null) {
      changed = _tickSpin(spin);
    } else if (_storeTarget != null) {
      changed = _tickStoreTarget(dt);
    } else if (_target != null && !_dragging) {
      changed = _tickTarget(dt);
    } else if (_glide case final glide?) {
      changed = _tickGlide(glide, dt);
    }
    if (changed) notifyListeners();
  }

  double get _seconds => _now.inMicroseconds / 1000000;

  double _progress(double start, double duration) {
    if (reduceMotion) return 1;
    return math.min(1, (_seconds - start) / (duration / 1000));
  }

  static double _easeInOutCubic(double p) =>
      p < 0.5 ? 4 * p * p * p : 1 - math.pow(-2 * p + 2, 3).toDouble() / 2;

  /// 프레임 수가 달라도 같은 속도로 따라가게 만든 보간 계수입니다.
  double _follow(double dt) =>
      reduceMotion ? 1 : 1 - math.pow(1 - 0.12, dt * 60).toDouble();

  bool _tickBoot(_Boot boot) {
    final p = _progress(
      boot.startSeconds,
      boot.duration.inMilliseconds.toDouble(),
    );
    final q = math.max(0.0, (p - 0.08) / 0.92);
    final e = 1 - math.pow(1 - q, 3).toDouble();
    _zoom = -1.6 * (1 - e);
    _rotationY = -140 * (1 - e);
    _rotationX = 14 * (1 - e);
    if (p >= 0.7 && !boot.fading) {
      boot.fading = true;
      _bootDone = true;
    }
    if (p >= 1) {
      _boot = null;
      _zoom = 0;
      _rotationY = 0;
      _rotationX = 0;
      _joinLongitude = 0;
      _bootDone = true;
      _phase = TabletLobbyPhase.join;
    }
    return true;
  }

  bool _tickSeat(_SeatAnim anim) {
    final p = _progress(anim.startSeconds, anim.duration);
    final e = _easeInOutCubic(p);
    _rotationX =
        anim.rotationXFrom + (anim.rotationXTo - anim.rotationXFrom) * e;
    _rotationY =
        anim.rotationYFrom + (anim.rotationYTo - anim.rotationYFrom) * e;
    _fade = anim.fadeFrom + (anim.fadeTo - anim.fadeFrom) * e;
    final zoomTo = anim.zoomTo;
    if (zoomTo != null) _zoom = anim.zoomFrom + (zoomTo - anim.zoomFrom) * e;
    final latTo = anim.latitudeTo;
    if (latTo != null) {
      _latitude = anim.latitudeFrom + (latTo - anim.latitudeFrom) * e;
    }
    if (p >= 1) {
      _seatAnim = null;
      anim.done();
    }
    return true;
  }

  bool _tickSpin(_Spin spin) {
    final p = _progress(spin.startSeconds, spin.duration);
    final e = _easeInOutCubic(p);
    _rotationY = spin.from + (spin.to - spin.from) * e;
    _zoom = spin.zoomFrom + (spin.zoomTo - spin.zoomFrom) * e;
    final rotationXTo = spin.rotationXTo;
    if (rotationXTo != null) {
      _rotationX = spin.rotationXFrom + (rotationXTo - spin.rotationXFrom) * e;
      _dip = 1 - 0.9 * math.exp(-math.pow((p - 0.5) / 0.12, 2).toDouble());
    } else if (spin.rotationXDecay != null) {
      _rotationX = spin.rotationXDecay! * (1 - e);
    }
    if (p >= 0.5 && !spin.halfDone) {
      spin.halfDone = true;
      spin.onHalf?.call();
    }
    if (p >= 0.7 && !spin.lateDone) {
      spin.lateDone = true;
      spin.onLate?.call();
    }
    if (p >= 1) {
      _spin = null;
      _rotationY = spin.end;
      _zoom = spin.zoomTo;
      if (rotationXTo != null) {
        _rotationX = rotationXTo % 360;
        _dip = 1;
      }
    }
    return true;
  }

  bool _tickStoreTarget(double dt) {
    final target = _storeTarget!;
    final k = _follow(dt);
    _storeX += (target.x - _storeX) * k;
    _storeY += (target.y - _storeY) * k;
    if ((target.x - _storeX).abs() < 0.05 &&
        (target.y - _storeY).abs() < 0.05) {
      _storeX = target.x;
      _storeY = target.y;
      _storeTarget = null;
    }
    return true;
  }

  bool _tickTarget(double dt) {
    final target = _target!;
    final k = _follow(dt);
    final latitude = target.latitude ?? _latitude;
    _rotationX += (target.rotationX - _rotationX) * k;
    _rotationY += (target.rotationY - _rotationY) * k;
    _latitude += (latitude - _latitude) * k;
    if ((target.rotationX - _rotationX).abs() < 0.05 &&
        (target.rotationY - _rotationY).abs() < 0.05 &&
        (latitude - _latitude).abs() < 0.05) {
      _rotationX = target.rotationX;
      _rotationY = target.rotationY;
      _latitude = latitude;
      _target = null;
    }
    return true;
  }

  //=======================[ 화면 사이 이동 ]==============================

  /// 구를 한 바퀴 돌리면서 다른 화면으로 넘어갑니다.
  void _startSpin({
    required double duration,
    required double from,
    required double to,
    required double end,
    required double zoomFrom,
    required double zoomTo,
    double? rotationXFrom,
    double? rotationXTo,
    double? rotationXDecay,
    VoidCallback? onHalf,
    VoidCallback? onLate,
  }) {
    _stopGlide();
    _target = null;
    _spin = _Spin(
      startSeconds: _seconds,
      duration: duration,
      from: from,
      to: to,
      end: end,
      zoomFrom: zoomFrom,
      zoomTo: zoomTo,
      rotationXFrom: rotationXFrom ?? _rotationX,
      rotationXTo: rotationXTo,
      rotationXDecay: rotationXDecay,
      onHalf: onHalf,
      onLate: onLate,
    );
    if (reduceMotion) {
      _tickSpin(_spin!);
      _spin = null;
    }
    notifyListeners();
  }

  void _startSeatAnim({
    required double duration,
    required double rotationYTo,
    required double fadeTo,
    double? rotationXTo,
    double? zoomTo,
    double? latitudeTo,
    required VoidCallback done,
  }) {
    _stopGlide();
    _target = null;
    _seatAnim = _SeatAnim(
      startSeconds: _seconds,
      duration: duration,
      rotationXFrom: _rotationX,
      rotationXTo: rotationXTo ?? _rotationX,
      rotationYFrom: _rotationY,
      rotationYTo: rotationYTo,
      fadeFrom: _fade,
      fadeTo: fadeTo,
      zoomFrom: _zoom,
      zoomTo: zoomTo,
      latitudeFrom: _latitude,
      latitudeTo: latitudeTo,
      done: done,
    );
    if (reduceMotion) {
      _tickSeat(_seatAnim!);
      _seatAnim = null;
    }
    notifyListeners();
  }

  void _setPhase(TabletLobbyPhase phase) {
    _phase = phase;
    notifyListeners();
  }

  /// 지금 각도에서 가장 가까운 방향으로 도는 목표 각도입니다.
  double _nearest(double longitude) {
    var target = -longitude;
    while (target - _rotationY > 180) {
      target -= 360;
    }
    while (target - _rotationY < -180) {
      target += 360;
    }
    return target;
  }

  /// 첫 화면(부팅)을 건너뜁니다.
  void skipBoot() {
    if (_boot == null) return;
    _boot = null;
    _zoom = 0;
    _rotationX = 0;
    _rotationY = 0;
    _joinLongitude = 0;
    _bootDone = true;
    _setPhase(TabletLobbyPhase.join);
  }

  void openJoin() {
    if (isBusy || _phase != TabletLobbyPhase.lobby) return;
    final current = _rotationY;
    _joinHomeRotationY = current;
    _joinHomeLatitude = _latitude;
    final aligned = LobbySphereGeometry.alignToGrid(current);
    _joinLongitude = -aligned;
    _setPhase(TabletLobbyPhase.toJoin);
    _startSpin(
      duration: 1000,
      from: current,
      to: aligned + 360,
      end: aligned,
      zoomFrom: _zoom,
      zoomTo: 0,
      rotationXDecay: _rotationX,
      onHalf: () {
        _blank = true;
        _latitude = 0;
      },
      onLate: () => _setPhase(TabletLobbyPhase.join),
    );
  }

  void closeJoin() {
    if (isBusy || _phase != TabletLobbyPhase.join) return;
    final current = _rotationY;
    _setPhase(TabletLobbyPhase.fromJoin);
    _startSpin(
      duration: 1000,
      from: current,
      to: _joinHomeRotationY - 360,
      end: _joinHomeRotationY,
      zoomFrom: 0,
      zoomTo: 0,
      onHalf: () {
        _blank = false;
        _latitude = _joinHomeLatitude;
      },
      onLate: () => _setPhase(TabletLobbyPhase.lobby),
    );
  }

  void openStore() {
    if (isBusy || _phase != TabletLobbyPhase.lobby) return;
    final current = _rotationY;
    _storeX = 0;
    _storeY = 0;
    _storeTarget = null;
    _setPhase(TabletLobbyPhase.toStore);
    _startSpin(
      duration: 1000,
      from: current,
      to: current,
      end: current,
      zoomFrom: _zoom,
      zoomTo: 0,
      rotationXTo: -90,
      onHalf: () {
        final angle = LobbySphereGeometry.storeAngles[_storeSelected];
        _storeX = -angle[0];
        _storeY = -angle[1];
        _storeTarget = null;
        _store = true;
      },
      onLate: () => _setPhase(TabletLobbyPhase.store),
    );
  }

  void closeStore() {
    if (isBusy || _phase != TabletLobbyPhase.store) return;
    final current = _rotationY;
    _setPhase(TabletLobbyPhase.fromStore);
    _startSpin(
      duration: 1000,
      from: current,
      to: current,
      end: current,
      zoomFrom: 0,
      zoomTo: 0,
      rotationXTo: 0,
      onHalf: () {
        _storeX = 0;
        _storeY = 0;
        _storeTarget = null;
        _store = false;
      },
      onLate: () => _setPhase(TabletLobbyPhase.lobby),
    );
  }

  void pickStore(int index) {
    if (index < 0 || index >= storeCount) return;
    if (index == _storeSelected) {
      openStoreDetail();
      return;
    }
    _stopGlide();
    final angle = LobbySphereGeometry.storeAngles[index];
    _storeSelected = index;
    _storeTarget = _Point(-angle[0], _nearestStoreColumn(angle[1]));
    if (reduceMotion) _tickStoreTarget(1);
    notifyListeners();
  }

  /// 자유롭게 돌린 상점에서 가장 짧게 도는 칸 회전입니다.
  double _nearestStoreColumn(double longitude) =>
      -longitude + ((_storeY + longitude) / 360).roundToDouble() * 360;

  void openLang() {
    if (isBusy || _phase != TabletLobbyPhase.lobby) return;
    final current = _rotationY;
    _home = current;
    _languageBase = (-current / 18).roundToDouble() * 18;
    _setPhase(TabletLobbyPhase.toLang);
    _startSpin(
      duration: 1100,
      from: current,
      to: -_languageBase,
      end: -_languageBase,
      zoomFrom: _zoom,
      zoomTo: 1.6,
      rotationXTo: 360,
      onHalf: () => _blank = true,
      onLate: () => _setPhase(TabletLobbyPhase.lang),
    );
  }

  void closeLang() {
    if (isBusy || _phase != TabletLobbyPhase.lang) return;
    _setPhase(TabletLobbyPhase.fromLang);
    _startSpin(
      duration: 1100,
      from: _rotationY,
      to: _home,
      end: _home,
      zoomFrom: _zoom,
      zoomTo: 0,
      rotationXTo: 0,
      onHalf: () => _blank = false,
      onLate: () => _setPhase(TabletLobbyPhase.lobby),
    );
  }

  void openSeat() {
    if (isBusy || _phase != TabletLobbyPhase.lobby) return;
    final angle = LobbySphereGeometry.slotAngle(_selected);
    _home = _rotationY;
    _setPhase(TabletLobbyPhase.toSeat);
    _startSeatAnim(
      duration: 700,
      rotationXTo: 0,
      rotationYTo: _nearest(angle[1]),
      latitudeTo: -angle[0],
      fadeTo: 1,
      done: () => _setPhase(TabletLobbyPhase.seat),
    );
  }

  void closeSeat() {
    if (isBusy || _phase != TabletLobbyPhase.seat) return;
    _setPhase(TabletLobbyPhase.fromSeat);
    _startSeatAnim(
      duration: 600,
      rotationYTo: _rotationY,
      fadeTo: 0,
      done: () => _setPhase(TabletLobbyPhase.lobby),
    );
  }

  void setSeatMode(SeatArrangement mode) {
    if (_seatMode == mode) return;
    _seatMode = mode;
    notifyListeners();
  }

  void openDetail() {
    if (isBusy || _phase != TabletLobbyPhase.lobby) return;
    final angle = LobbySphereGeometry.slotAngle(_selected);
    _setPhase(TabletLobbyPhase.toDetail);
    _startSeatAnim(
      duration: 750,
      rotationXTo: 0,
      rotationYTo: _nearest(angle[1]),
      latitudeTo: -angle[0],
      fadeTo: 1,
      zoomTo: 1.9,
      done: () => _setPhase(TabletLobbyPhase.detail),
    );
  }

  void openStoreDetail() {
    if (isBusy || _phase != TabletLobbyPhase.store) return;
    final angle = LobbySphereGeometry.storeAngles[_storeSelected];
    _stopGlide();
    _storeX = -angle[0];
    _storeY = -angle[1];
    _storeTarget = null;
    _setPhase(TabletLobbyPhase.toStoreDetail);
    _startSeatAnim(
      duration: 750,
      rotationYTo: _rotationY,
      fadeTo: 1,
      zoomTo: 1.9,
      done: () => _setPhase(TabletLobbyPhase.storeDetail),
    );
  }

  void closeDetail() {
    if (isBusy || !_phase.isDetail) return;
    final back = _phase == TabletLobbyPhase.storeDetail
        ? TabletLobbyPhase.store
        : TabletLobbyPhase.lobby;
    _setPhase(
      back == TabletLobbyPhase.store
          ? TabletLobbyPhase.fromStoreDetail
          : TabletLobbyPhase.fromDetail,
    );
    _startSeatAnim(
      duration: 650,
      rotationYTo: _rotationY,
      fadeTo: 0,
      zoomTo: 0,
      done: () => _setPhase(back),
    );
  }

  /// 설명 화면에서 옆 게임으로 넘깁니다.
  void stepDetail(int direction) {
    if (isBusy) return;
    if (_phase == TabletLobbyPhase.detail) {
      if (slotCount <= 1) return;
      final next = (_selected + direction) % slotCount;
      _goDetail(next < 0 ? next + slotCount : next);
    } else if (_phase == TabletLobbyPhase.storeDetail) {
      if (storeCount <= 1) return;
      var next = (_storeSelected + direction) % storeCount;
      if (next < 0) next += storeCount;
      final angle = LobbySphereGeometry.storeAngles[next];
      _storeSelected = next;
      _storeTarget = _Point(-angle[0], -angle[1]);
      if (reduceMotion) _tickStoreTarget(1);
      notifyListeners();
    }
  }

  void _goDetail(int index) {
    if (index == _selected) return;
    final angle = LobbySphereGeometry.slotAngle(index);
    _selected = index;
    final zoom = _zoom;
    _startSeatAnim(
      duration: 600,
      rotationXTo: 0,
      rotationYTo: _nearest(angle[1]),
      latitudeTo: -angle[0],
      fadeTo: 1,
      zoomTo: zoom,
      done: () {},
    );
  }

  /// 구에서 표지를 눌렀을 때입니다.
  void pickGame(int index) {
    if (index < 0 || index >= slotCount) return;
    if (_phase == TabletLobbyPhase.detail) {
      _goDetail(index);
      return;
    }
    if (_phase != TabletLobbyPhase.lobby) return;
    if (index == _selected) {
      openDetail();
      return;
    }
    select(index);
  }

  /// 표지를 가운데로 가져옵니다.
  void select(int index) {
    if (index < 0 || index >= slotCount) return;
    final angle = LobbySphereGeometry.slotAngle(index);
    _stopGlide();
    _selected = index;
    _target = _Target(
      rotationX: 0,
      rotationY: _nearest(angle[1]),
      latitude: -angle[0],
    );
    if (reduceMotion) _tickTarget(1);
    notifyListeners();
  }

  //=======================[ 손으로 돌리기 ]==============================

  /// 1px 끌면 구가 도는 각도입니다.
  static const double _degreesPerPixel = .12;

  /// 손을 뗐을 때 가장 빠르게 미끄러지는 정도(초당 도)와, 빠르기가 1/e로 줄 때까지의
  /// 시간(초)입니다.
  static const double _maxGlide = 420;
  static const double _glideTime = .43;

  /// 가운데에 게임이 없는 채로 이만큼 지나면 가장 가까운 게임이 옵니다.
  static const Duration _settleAfter = Duration(seconds: 5);

  bool get _swipeable =>
      !isBusy &&
      (_phase == TabletLobbyPhase.lobby || _phase == TabletLobbyPhase.store);

  /// 지금 화면(로비 또는 상점)이 놓인 (줄, 칸) 회전입니다.
  _Point get _position =>
      _store ? _Point(_storeX, _storeY) : _Point(_latitude, _rotationY);

  /// 위아래로는 게임이 있는 줄 언저리까지만 밀립니다.
  void _moveTo(double row, double column) {
    if (_store) {
      _storeX = row.clamp(-26, 26);
      _storeY = column;
    } else {
      _latitude = row.clamp(-20, 38);
      _rotationY = column;
    }
  }

  void dragStart(Offset at) {
    if (!_swipeable) return;
    _stopGlide();
    _dragging = true;
    _target = null;
    _storeTarget = null;
    _dragStart = at;
    _dragFrom = _position;
    _dragRotationX = _rotationX;
    notifyListeners();
  }

  void dragUpdate(Offset at) {
    if (!_dragging) return;
    final moved = at - _dragStart;
    _moveTo(
      _dragFrom.x - moved.dy * _degreesPerPixel,
      _dragFrom.y + moved.dx * _degreesPerPixel,
    );
    if (!_store) {
      _rotationX = _dragRotationX * math.max(0, 1 - moved.distance / 150);
    }
    notifyListeners();
  }

  /// 손을 떼면 밀던 빠르기([velocity], 초당 px)로 미끄러지다 멈춥니다.
  void dragEnd([Offset velocity = Offset.zero]) {
    if (!_dragging) return;
    _dragging = false;
    double limit(double v) =>
        (v * _degreesPerPixel).clamp(-_maxGlide, _maxGlide);
    _glide = reduceMotion || velocity == Offset.zero
        ? null
        : _Point(-limit(velocity.dy), limit(velocity.dx));
    if (_glide == null) _afterGlide();
    notifyListeners();
  }

  void _stopGlide() {
    _glide = null;
    _settleTimer?.cancel();
    _settleTimer = null;
  }

  bool _tickGlide(_Point glide, double dt) {
    final at = _position;
    _moveTo(at.x + glide.x * dt, at.y + glide.y * dt);
    final keep = math.exp(-dt / _glideTime);
    final next = _Point(glide.x * keep, glide.y * keep);
    if (math.sqrt(next.x * next.x + next.y * next.y) > 2) {
      _glide = next;
    } else {
      _glide = null;
      _afterGlide();
    }
    return true;
  }

  /// 멈춘 곳에서 가장 가까운 게임입니다. (번호, 칸 회전, 줄 거리, 칸 거리)입니다.
  (int, double, double, double)? get _nearestCover {
    final at = _position;
    final angles = _store
        ? LobbySphereGeometry.storeAngles.take(storeCount)
        : LobbySphereGeometry.slotOrder.take(slotCount);
    (int, double, double, double)? best;
    for (final (index, angle) in angles.indexed) {
      final turns = ((at.y + angle[1]) / 360).roundToDouble();
      final column = -angle[1] + turns * 360;
      final h = (column - at.y).abs(), v = (-angle[0] - at.x).abs();
      if (best == null ||
          h * h + v * v < best.$3 * best.$3 + best.$4 * best.$4) {
        best = (index, column, v, h);
      }
    }
    return best;
  }

  /// 가운데에 게임이 와 있으면 그것을 고르고, 없으면 5초 뒤 데려옵니다.
  void _afterGlide() {
    _settleTimer?.cancel();
    _settleTimer = null;
    final near = _nearestCover;
    if (near == null) return;
    if (near.$3 < .6 && near.$4 < .6) {
      _store ? _storeSelected = near.$1 : _selected = near.$1;
      return;
    }
    _settleTimer = Timer(_settleAfter, _settle);
  }

  void _settle() {
    final near = _nearestCover;
    if (near == null || !_swipeable || _dragging) return;
    final (index, column, _, _) = near;
    if (_store) {
      _storeSelected = index;
      _storeTarget = _Point(-LobbySphereGeometry.storeAngles[index][0], column);
      if (reduceMotion) _tickStoreTarget(1);
    } else {
      _selected = index;
      _target = _Target(
        rotationX: 0,
        rotationY: column,
        latitude: -LobbySphereGeometry.slotAngle(index)[0],
      );
      if (reduceMotion) _tickTarget(1);
    }
    notifyListeners();
  }
}

class _Point {
  const _Point(this.x, this.y);
  final double x;
  final double y;
}

class _Target {
  _Target({required this.rotationX, required this.rotationY, this.latitude});
  final double rotationX;
  final double rotationY;
  final double? latitude;
}

class _Boot {
  _Boot({required Duration start, required this.duration})
    : startSeconds = start.inMicroseconds / 1000000;
  final double startSeconds;
  final Duration duration;
  bool fading = false;
}

class _Spin {
  _Spin({
    required this.startSeconds,
    required this.duration,
    required this.from,
    required this.to,
    required this.end,
    required this.zoomFrom,
    required this.zoomTo,
    required this.rotationXFrom,
    this.rotationXTo,
    this.rotationXDecay,
    this.onHalf,
    this.onLate,
  });

  final double startSeconds;
  final double duration;
  final double from;
  final double to;
  final double end;
  final double zoomFrom;
  final double zoomTo;
  final double rotationXFrom;
  final double? rotationXTo;
  final double? rotationXDecay;
  final VoidCallback? onHalf;
  final VoidCallback? onLate;
  bool halfDone = false;
  bool lateDone = false;
}

class _SeatAnim {
  _SeatAnim({
    required this.startSeconds,
    required this.duration,
    required this.rotationXFrom,
    required this.rotationXTo,
    required this.rotationYFrom,
    required this.rotationYTo,
    required this.fadeFrom,
    required this.fadeTo,
    required this.zoomFrom,
    required this.zoomTo,
    required this.latitudeFrom,
    required this.latitudeTo,
    required this.done,
  });

  final double startSeconds;
  final double duration;
  final double rotationXFrom;
  final double rotationXTo;
  final double rotationYFrom;
  final double rotationYTo;
  final double fadeFrom;
  final double fadeTo;
  final double zoomFrom;
  final double? zoomTo;
  final double latitudeFrom;
  final double? latitudeTo;
  final VoidCallback done;
}
