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
  static const christmasLobby = 'assets/sounds/lobby_christmas.m4a';
  static const newYearLobby = 'assets/sounds/lobby_new_year.m4a';
  static const newYearFireworks = 'assets/sounds/fireworks_new_year.mp3';
  static const store = 'assets/sounds/store.m4a';

  /// 생일인 사람이 들어왔을 때 한 번 나오는 오르골 노래입니다.
  static const birthday = 'assets/sounds/birthday.mp3';
  static const christmasStore = 'assets/sounds/store_christmas.mp3';

  static String lobbyForSeason(SpecialDayThemeData season) =>
      switch (season.enabled ? season.id : null) {
        'christmas' => christmasLobby,
        'new-year' => newYearLobby,
        _ => lobby,
      };

  /// 새해 로비에서만 한 번 함께 재생하는 폭죽 효과음입니다.
  static String? lobbyEffectForSeason(SpecialDayThemeData season) =>
      season.enabled && season.id == 'new-year' ? newYearFireworks : null;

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
  const LobbyMusic({
    super.key,
    required this.track,
    required this.child,
    this.ambientEffect,
  });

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

  /// 로비 곡을 작게 깔고 생일 노래를 한 번 틉니다. 돌려준 함수를 부르면 로비 곡이
  /// 제 크기로 돌아오고, 노래가 남아 있으면 멈춥니다.
  static VoidCallback playBirthday(BuildContext context) {
    final sound = SoundEffects.of(context);
    if (sound == null) return () {};
    sound.duckBgm(true);
    unawaited(
      sound
          .playSustainedEffect(LobbyTracks.birthday)
          .catchError((Object error) => debugPrint('생일 노래를 틀지 못했습니다: $error')),
    );
    return () {
      sound.duckBgm(false);
      unawaited(sound.stopSustainedEffect().catchError((Object _) {}));
    };
  }

  final String track;
  final Widget child;

  /// BGM과 함께 보이는 동안 재생할 긴 효과음입니다. 현재는 새해 폭죽처럼
  /// 시즌 진입 때 한 번만 필요한 효과음에 사용합니다.
  final String? ambientEffect;

  @override
  State<LobbyMusic> createState() => _LobbyMusicState();
}

class _LobbyMusicState extends State<LobbyMusic> {
  late final _LobbyClaim _claim = _LobbyClaim(
    widget.track,
    widget.ambientEffect,
  );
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
    if (oldWidget.track != widget.track ||
        oldWidget.ambientEffect != widget.ambientEffect) {
      _claim.track = widget.track;
      _claim.ambientEffect = widget.ambientEffect;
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
  _LobbyClaim(this.track, this.ambientEffect);

  String track;
  String? ambientEffect;
}

/// 보이는 로비 화면들 중 가장 최근 것의 곡 하나만 재생합니다.
class _LobbyMusicDirector with WidgetsBindingObserver {
  _LobbyMusicDirector._();

  static final instance = _LobbyMusicDirector._();

  final List<_LobbyClaim> _claims = [];
  SoundProvider? _sound;
  String? _playing;
  String? _playingAmbientEffect;
  int _ambientEffectToken = 0;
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
    final wantAmbientEffect = _foreground && _claims.isNotEmpty
        ? _claims.last.ambientEffect
        : null;
    final sound = _sound;
    if (sound == null) return;
    final previous = _playing;
    _playing = want;
    if (want != null && want != previous) {
      _run(
        sound.playBgm(want).catchError((Object error, StackTrace stack) {
          // 틀지 못했으면 나오는 중으로 남기지 않아, 다음 기회에 다시 틉니다.
          if (_playing == want) _playing = null;
          Error.throwWithStackTrace(error, stack);
        }),
      );
    } else if (want == null && previous != null) {
      _run(sound.stopBgmIfCurrent(previous));
    }
    if (wantAmbientEffect == _playingAmbientEffect) return;
    _playingAmbientEffect = wantAmbientEffect;
    _replaceAmbientEffect(sound, wantAmbientEffect);
  }

  /// 긴 폭죽 효과음은 BGM과 겹쳐도 효과음 볼륨을 따르고, 로비를 떠나면
  /// 중지합니다. 비동기 에셋 준비 중 화면이 바뀌는 경우를 토큰으로 무효화해
  /// 늦게 시작된 소리가 게임 화면까지 이어지지 않게 합니다.
  void _replaceAmbientEffect(SoundProvider sound, String? assetPath) {
    final token = ++_ambientEffectToken;
    if (assetPath == null) {
      _run(sound.stopSustainedEffect());
      return;
    }

    // playSustainedEffect 자체가 기존 긴 효과음을 먼저 정리하므로, 호출을
    // 동기적으로 시작해 BGM과 같은 프레임에 효과음 준비를 요청합니다.
    unawaited(
      sound
          .playSustainedEffect(assetPath)
          .then((_) {
            if (token != _ambientEffectToken) {
              return sound.stopSustainedEffect();
            }
          })
          .catchError((Object error) {
            debugPrint('시즌 효과음을 바꾸지 못했습니다: $error');
          }),
    );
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
