import 'package:flutter/material.dart';

/// 플랫폼의 공용 그림자 방향과 깊이. 좌표 애니메이션과 분리합니다.
abstract final class PlatformUiEffects {
  static const shadow0x8 = Offset(0, 8);
  static const shadow5x5 = Offset(5, 5);

  /// 그림 위 흰 글자가 읽히도록 덮는 검정과 글자 그림자입니다.
  static const coverScrim = Color(0x99000000);
  static const coverTextShadow = Color(0x80000000);

  /// 팝업 뒤를 덮는 남색입니다.
  static const dialogBarrier = Color(0x8C0E0A3D);
}
