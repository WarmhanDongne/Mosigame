// [ripple_dialog.dart] 는 휴대폰 게임의 공통 리플 다이얼로그 기반을 구성하는 파일이다.
//
// - [Package] : 게임 공통 기반
// - [Widget] : 게임 화면에서 반복 사용하는 공통 UI를 구성함
//
// 즉, 같은 표시와 조작 방식을 여러 화면에서 재사용하기 위해 필요한 파일이다.

// ========================[ import ]==========================
import 'package:flutter/material.dart';
import 'package:game_kit/mosi_ui/mosi_transitions.dart';

// ============================================================

/// 상단 아이콘을 원점으로 모달을 원형으로 펼치고 다시 접는 공용 전환입니다.
///
/// 앱 전체 팝업 규칙([showMosiRippleDialog])과 같은 시간·곡선을 씁니다.
Future<T?> showPhoneRippleDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  required Offset origin,
  Color barrierColor = const Color(0xB8000000),
  bool barrierDismissible = true,
}) {
  return showMosiRippleDialog<T>(
    context: context,
    origin: origin,
    barrierColor: barrierColor,
    barrierDismissible: barrierDismissible,
    builder: (context) => Center(child: Builder(builder: builder)),
  );
}
