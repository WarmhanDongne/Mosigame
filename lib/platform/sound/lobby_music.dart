// [lobby_music.dart] 는 로비와 상점에서 흐르는 배경음악을 관리하는 파일이다.
//
// - [Platform] : 태블릿 로비·상점
// - [Sound] : 보이는 화면의 곡만 재생하고, 게임으로 넘어가면 멈춤
//
// 즉, 화면이 겹치고 바뀌어도 곡이 하나만 흐르게 하기 위해 필요한 파일이다.

import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:game_kit/sound/providers/sound_provider.dart';
import 'package:game_kit/sound/sound_effects.dart';
import 'package:project00/platform/theme/special_day_theme.dart';

/// 로비·상점 배경음악 경로입니다.
abstract final class LobbyTracks {
  static const lobby = 'assets/sounds/lobby.m4a';
  static const christmasLobby = 'assets/sounds/lobby_christmas.mp3';
  static const store = 'assets/sounds/store.m4a';
  static const christmasStore = 'assets/sounds/store_christmas.mp3';

  static String lobbyForSeason(SpecialDayThemeData season) =>
      season.enabled && season.id == 'christmas' ? christmasLobby : lobby;

  static String storeForSeason(SpecialDayThemeData season) =>
      season.enabled && season.id == 'christmas' ? christmasStore : store;
}

/// [child]가 화면에 보이는 동안 [track]을 반복 재생합니다.
///
/// - 로비 안내와 자리 배치에서는 곡을 유지합니다. 실제 게임 화면이 덮이면
///   게임 배경음악이 BGM 채널을 이어받고, 로비로 돌아오면 로비 곡을 재생합니다.
/// - 상점처럼 위에 겹친 화면이 자기 곡을 가지면 가장 최근에 보인 화면의
///   곡이 이깁니다.
/// - 앱이 백그라운드로 가면 멈추고 돌아오면 다시 재생합니다.
///
/// 게임 배경음악과 같은 BGM 채널을 쓰므로 볼륨 설정을 그대로 따릅니다.
class LobbyMusic extends StatefulWidget {
  const LobbyMusic({super.key, required this.track, required this.child});

  /// 로비에서 연 안내·자리 배치 route가 끝날 때까지 현재 곡을 유지합니다.
  /// 게임 route로 교체되면 유지가 끝나고 게임 음악이 BGM 채널을 이어받습니다.
  static Future<T> keepPlayingDuringRoute<T>(
    BuildContext context,
    Future<T> Function() openRoute,
  ) {
    final owner = context
        .getElementForInheritedWidgetOfExactType<_LobbyMusicOwner>()
        ?.widget;
    if (owner is! _LobbyMusicOwner) return openRoute();
    final music = owner.state;
    music._retainedRoutes += 1;
    try {
      return openRoute().whenComplete(music._releaseRetainedRoute);
    } catch (_) {
      music._releaseRetainedRoute();
      rethrow;
    }
  }

  final String track;
  final Widget child;

  @override
  State<LobbyMusic> createState() => _LobbyMusicState();
}

class _LobbyMusicState extends State<LobbyMusic> {
  late final _LobbyClaim _claim = _LobbyClaim(widget.track);
  SoundProvider? _sound;
  Animation<double>? _cover;
  bool _visible = false;
  int _retainedRoutes = 0;

  void _releaseRetainedRoute() {
    if (_retainedRoutes == 0) return;
    _retainedRoutes -= 1;
    if (_retainedRoutes != 0) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _retainedRoutes != 0) return;
      if (!_visible) {
        _LobbyMusicDirector.instance.release(_claim);
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sound ??= SoundEffects.of(context);
    final visible = TickerMode.valuesOf(context).enabled;
    final cover = ModalRoute.of(context)?.secondaryAnimation;
    if (!identical(cover, _cover)) {
      _cover?.removeStatusListener(_handleCover);
      _cover = cover?..addStatusListener(_handleCover);
    }
    if (visible == _visible) return;
    _visible = visible;
    if (visible) {
      _claimWhenUncovered();
    } else {
      if (_retainedRoutes == 0) _LobbyMusicDirector.instance.release(_claim);
    }
  }

  @override
  void didUpdateWidget(LobbyMusic oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.track != widget.track) {
      _claim.track = widget.track;
      _LobbyMusicDirector.instance.refresh();
    }
  }

  /// 게임 화면이 닫히는 중이면 그 화면이 배경음악을 멈춘 뒤에 시작합니다.
  void _claimWhenUncovered() {
    final cover = _cover;
    if (cover != null && cover.status != AnimationStatus.dismissed) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_visible) return;
      final sound = _sound;
      if (sound == null) return;
      _LobbyMusicDirector.instance.claim(_claim, sound);
    });
  }

  void _handleCover(AnimationStatus status) {
    if (status == AnimationStatus.dismissed && _visible) _claimWhenUncovered();
  }

  @override
  void dispose() {
    _cover?.removeStatusListener(_handleCover);
    _LobbyMusicDirector.instance.release(_claim);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      _LobbyMusicOwner(state: this, child: widget.child);
}

class _LobbyMusicOwner extends InheritedWidget {
  const _LobbyMusicOwner({required this.state, required super.child});

  final _LobbyMusicState state;

  @override
  bool updateShouldNotify(_LobbyMusicOwner oldWidget) =>
      !identical(state, oldWidget.state);
}

class _LobbyClaim {
  _LobbyClaim(this.track);

  String track;
}

/// 보이는 로비 화면들 중 가장 최근 것의 곡 하나만 재생합니다.
class _LobbyMusicDirector with WidgetsBindingObserver {
  _LobbyMusicDirector._();

  static final instance = _LobbyMusicDirector._();

  final List<_LobbyClaim> _claims = [];
  SoundProvider? _sound;
  String? _playing;
  bool _foreground = true;
  bool _observing = false;

  void claim(_LobbyClaim claim, SoundProvider sound) {
    _sound = sound;
    _claims
      ..remove(claim)
      ..add(claim);
    if (!_observing) {
      _observing = true;
      WidgetsBinding.instance.addObserver(this);
    }
    refresh();
  }

  void release(_LobbyClaim claim) {
    if (!_claims.remove(claim)) return;
    refresh();
  }

  void refresh() {
    final want = _foreground && _claims.isNotEmpty ? _claims.last.track : null;
    if (want == _playing) return;
    final sound = _sound;
    if (sound == null) return;
    final previous = _playing;
    _playing = want;
    if (want != null) {
      _run(sound.playBgm(want));
    } else if (previous != null) {
      _run(sound.stopBgmIfCurrent(previous));
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final foreground = state == AppLifecycleState.resumed;
    // inactive(알림 센터 등)에서는 그대로 두고, 실제로 나갔을 때만 멈춥니다.
    if (!foreground && state == AppLifecycleState.inactive) return;
    if (foreground == _foreground) return;
    _foreground = foreground;
    refresh();
  }

  void _run(Future<void> operation) {
    unawaited(
      operation.catchError((Object error) {
        // 사운드는 보조 기능이라 실패해도 로비 사용을 막지 않습니다.
        debugPrint('로비 배경음악을 바꾸지 못했습니다: $error');
      }),
    );
  }
}
