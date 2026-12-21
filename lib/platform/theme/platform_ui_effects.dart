import 'package:flutter/material.dart';

/// 플랫폼의 공용 그림자 방향과 깊이. 좌표 애니메이션과 분리합니다.
abstract final class PlatformUiEffects {
  // 자체 프레임을 그리는 모달에는 Material 기본 테두리/입체 그림자를 겹치지 않습니다.
  static const unframedDialogShape = RoundedRectangleBorder();
  static const double unframedDialogElevation = 0;
  static const shadow4x4 = Offset(4, 4);
  static const shadow0x8 = Offset(0, 8);
  static const shadow3x3 = Offset(3, 3);
  static const shadow0x12 = Offset(0, 12);
  static const shadow6x6 = Offset(6, 6);
  static const shadow5x5 = Offset(5, 5);
  static const shadow0x5 = Offset(0, 5);
  static const shadow0x2 = Offset(0, 2);
  static const shadow0x6 = Offset(0, 6);
  static const shadow0x3 = Offset(0, 3);
  static const shadow2x2 = Offset(2, 2);
  static const shadow5x4 = Offset(5, 4);
  static const shadow8x8 = Offset(8, 8);
  static const shadow0x30 = Offset(0, 30);
  static const shadow10x10 = Offset(10, 10);
  static const shadow12x12 = Offset(12, 12);
  static const shadow0x7 = Offset(0, 7);
  static const shadow0x4 = Offset(0, 4);
}
