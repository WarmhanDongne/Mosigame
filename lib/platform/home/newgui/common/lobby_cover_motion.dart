import 'dart:async';

import 'package:flutter/material.dart';
import 'package:project00/platform/theme/lobby_cover_tokens.dart';
import 'package:video_player/video_player.dart';

/// 표지 위 미리보기가 지금 할 일입니다.
enum LobbyCoverMotionPhase {
  /// 표지 그림만 보입니다. 움직이던 중이면 멈추고 표지로 돌아갑니다.
  still,

  /// 표지가 커지는 중입니다. 영상을 미리 불러 두고 아직 보이지 않습니다.
  ready,

  /// 다 커졌습니다. 영상을 처음부터 되풀이합니다.
  playing,
}

/// 표지 그림 위에 겹쳐 두는 움직이는 미리보기입니다.
///
/// 영상을 불러오지 못하거나 움직임 줄이기가 켜져 있으면 아무것도 그리지 않아
/// 아래의 표지 그림이 그대로 보입니다. 표지로 돌아간 뒤에는 영상을 바로
/// 정리하므로 재생기는 한 번에 하나만 살아 있습니다.
class LobbyCoverMotion extends StatefulWidget {
  const LobbyCoverMotion({super.key, required this.asset, required this.phase});

  /// 영상의 asset 경로입니다.
  final String asset;
  final LobbyCoverMotionPhase phase;

  @override
  State<LobbyCoverMotion> createState() => _LobbyCoverMotionState();
}

class _LobbyCoverMotionState extends State<LobbyCoverMotion> {
  VideoPlayerController? _controller;

  /// 영상의 첫 장면이 실제로 그려진 뒤에만 켭니다.
  bool _shown = false;

  /// 멈출 때까지 다시 불러오지 않습니다(불러오기 실패).
  bool _failed = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(LobbyCoverMotion oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.asset != widget.asset) {
      _release();
      _failed = false;
    } else if (oldWidget.phase == LobbyCoverMotionPhase.still &&
        widget.phase != LobbyCoverMotionPhase.still) {
      // 옅어지는 중에 다시 열어도 언제나 표지 장면부터 시작합니다.
      _release();
    }
    _sync();
  }

  @override
  void dispose() {
    _release();
    super.dispose();
  }

  void _sync() {
    final phase = MediaQuery.disableAnimationsOf(context)
        ? LobbyCoverMotionPhase.still
        : widget.phase;
    if (phase == LobbyCoverMotionPhase.still) {
      _failed = false;
      if (_shown) {
        // 지금 장면에서 멈춘 채 옅어지고, 다 사라지면 [_onFaded]가 정리합니다.
        _shown = false;
        unawaited(_controller?.pause());
      } else {
        _release();
      }
      return;
    }
    final controller = _controller;
    if (controller == null) {
      if (!_failed) unawaited(_load());
      return;
    }
    if (!controller.value.isInitialized) return;
    // 전체 설명처럼 다른 화면이 위를 덮은 동안에는 멈춰 둡니다.
    if (phase == LobbyCoverMotionPhase.playing &&
        TickerMode.valuesOf(context).enabled) {
      unawaited(controller.play());
    } else {
      unawaited(controller.pause());
    }
  }

  Future<void> _load() async {
    final controller = VideoPlayerController.asset(
      widget.asset,
      // 로비 배경음악을 끊지 않습니다.
      videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
    );
    _controller = controller;
    try {
      await controller.initialize();
      if (!mounted || _controller != controller) return;
      await controller.setVolume(0);
      await controller.setLooping(true);
      if (!mounted || _controller != controller) return;
      controller.addListener(_onTick);
      setState(_sync);
    } catch (_) {
      // 미리보기는 꾸밈입니다. 재생하지 못하면 표지 그림을 그대로 둡니다.
      if (_controller != controller) return;
      _failed = true;
      _release();
      if (mounted) setState(() {});
    }
  }

  void _onTick() {
    final value = _controller?.value;
    if (_shown || value == null || !mounted) return;
    if (value.isPlaying && value.position > Duration.zero) {
      setState(() => _shown = true);
    }
  }

  void _onFaded() {
    if (_shown || widget.phase != LobbyCoverMotionPhase.still) return;
    setState(_release);
  }

  void _release() {
    final controller = _controller;
    _controller = null;
    _shown = false;
    if (controller == null) return;
    controller.removeListener(_onTick);
    unawaited(controller.dispose());
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) {
      return const SizedBox.shrink();
    }
    return IgnorePointer(
      child: AnimatedOpacity(
        opacity: _shown ? 1 : 0,
        duration: _shown ? Duration.zero : LobbyCoverSpec.settle,
        onEnd: _onFaded,
        child: FittedBox(
          fit: BoxFit.cover,
          child: SizedBox.fromSize(
            size: controller.value.size,
            child: VideoPlayer(controller),
          ),
        ),
      ),
    );
  }
}
