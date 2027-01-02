// [screen_fit.dart] 는 모든 휴대폰에서 같은 화면이 보이게 하는 파일이다.
//
// - [Package] : 게임 공통 기반
// - [Widget] : 앱 맨 바깥에서 화면 전체를 한 번에 키우거나 줄임
import 'package:flutter/material.dart';
import 'package:game_kit/core/layout/device_layout.dart';
import 'package:game_kit/phone/widgets/show_canvas.dart';

/// 휴대폰 화면을 늘 폭 390으로 그린 뒤 기기 폭에 맞춰 통째로 키우거나 줄입니다.
///
/// 그래서 글자 크기, 줄이 바뀌는 곳, 단추와 여백의 비율이 기기마다 같습니다. 눕힌
/// 휴대폰은 짧은 쪽이 390입니다. 태블릿과 TV는 화면마다 시안 비율로 맞추므로 크기를
/// 바꾸지 않습니다.
///
/// 기기의 '글자 크기'와 '굵은 글씨' 설정은 줄바꿈을 바꾸므로 따르지 않습니다.
class PhoneScreenFit extends StatelessWidget {
  const PhoneScreenFit({super.key, required this.child});

  final Widget child;

  /// 화면 크기가 [device]인 기기에서 키우거나 줄이는 배율입니다.
  static double scaleOf(Size device) {
    final shortest = device.shortestSide;
    return shortest == 0 || shortest >= DeviceLayout.tabletBreakpoint
        ? 1
        : shortest / ShowPhoneCanvas.width;
  }

  @override
  Widget build(BuildContext context) {
    final device = MediaQuery.of(context);
    final scale = scaleOf(device.size);
    final size = device.size / scale;
    return FittedBox(
      fit: BoxFit.fill,
      child: SizedBox.fromSize(
        size: size,
        child: MediaQuery(
          data: device.copyWith(
            size: size,
            devicePixelRatio: device.devicePixelRatio * scale,
            padding: device.padding / scale,
            viewPadding: device.viewPadding / scale,
            viewInsets: device.viewInsets / scale,
            systemGestureInsets: device.systemGestureInsets / scale,
            textScaler: TextScaler.noScaling,
            boldText: false,
          ),
          child: child,
        ),
      ),
    );
  }
}
