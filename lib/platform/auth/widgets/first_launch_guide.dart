import 'package:game_kit/sound/sound_effects.dart';
import 'package:game_kit/sound/app_sounds.dart';
import 'package:project00/platform/theme/lobby_prototype_style.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:project00/platform/auth/widgets/tablet_first_guide_page.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_guide_view.dart';

//=======================첫 실행 안내==============================
// 로그인 전에 한 번만 보여 주는 단계 안내입니다. 넘기기는 버튼(또는 옆으로
// 밀기)으로만 하고, 마지막 단계의 '시작하기'를 누르면 화면이 위로 살짝
// 떠오르며 사라집니다.
//
// - 태블릿(4단계): 새 로비 디자인인 [TabletFirstGuidePage]가 그립니다. 끝나면
//   로그인 없이 로비로 들어갑니다.
// - 휴대폰(3단계): 태블릿에서 방 열기 → QR 비춰 참가 → 둘러앉아 시작.
//   [PhoneFirstGuidePage]가 그리며, 끝나면 게스트 자동 로그인으로 이어집니다.

/// 첫 실행 안내 화면입니다. [onFinished]는 '시작하기'의 퇴장 연출이 끝난 뒤
/// 한 번 불립니다.
class FirstLaunchGuide extends StatefulWidget {
  const FirstLaunchGuide({
    super.key,
    required this.forTablet,
    required this.onFinished,
  });

  /// 태블릿 4단계 안내인지(아니면 휴대폰 3단계 안내)입니다.
  final bool forTablet;

  final VoidCallback onFinished;

  @override
  State<FirstLaunchGuide> createState() => _FirstLaunchGuideState();
}

class _FirstLaunchGuideState extends State<FirstLaunchGuide>
    with SingleTickerProviderStateMixin {
  int _index = 0;

  late final AnimationController _leave = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 460),
  );

  int get _stepCount => widget.forTablet
      ? TabletFirstGuidePage.stepCount
      : PhoneFirstGuidePage.stepCount;

  bool get _leaving => _leave.isAnimating || _leave.isCompleted;

  @override
  void dispose() {
    _leave.dispose();
    super.dispose();
  }

  void _go(int delta) {
    if (_leaving) return;
    final next = _index + delta;
    if (next < 0) return;
    if (next >= _stepCount) {
      unawaited(_finish());
      return;
    }
    unawaited(HapticFeedback.selectionClick());
    SoundEffects.play(context, AppSounds.page);
    setState(() => _index = next);
  }

  Future<void> _finish() async {
    if (_leaving) return;
    unawaited(HapticFeedback.lightImpact());
    if (MediaQuery.disableAnimationsOf(context)) {
      _leave.value = 1;
    } else {
      await _leave.forward();
    }
    if (mounted) widget.onFinished();
  }

  @override
  Widget build(BuildContext context) {
    final onPrev = _index == 0 ? null : () => _go(-1);
    final page = widget.forTablet
        ? TabletFirstGuidePage(
            index: _index,
            onPrev: onPrev,
            onNext: () => _go(1),
          )
        : PhoneFirstGuidePage(
            index: _index,
            onPrev: onPrev,
            onNext: () => _go(1),
          );
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: PopScope(
        canPop: _index == 0,
        onPopInvokedWithResult: (didPop, result) {
          if (!didPop) _go(-1);
        },
        child: Material(
          color: LobbyProtoStyle.canvasTint,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onHorizontalDragEnd: (details) {
              final velocity = details.primaryVelocity ?? 0;
              if (velocity < -300 && _index < _stepCount - 1) _go(1);
              if (velocity > 300) _go(-1);
            },
            child: AnimatedBuilder(
              animation: _leave,
              child: page,
              builder: (context, child) {
                final t = Curves.easeInCubic.transform(_leave.value);
                return IgnorePointer(
                  ignoring: _leaving,
                  child: Opacity(
                    opacity: 1 - t,
                    child: Transform.translate(
                      offset: Offset(0, -24 * t),
                      child: Transform.scale(scale: 1 - 0.03 * t, child: child),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
