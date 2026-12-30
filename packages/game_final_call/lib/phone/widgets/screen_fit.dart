// [screen_fit.dart] 는 작은 휴대폰에서 파이널콜 화면을 같은 비율로 줄이는 파일이다.
//
// - [Package] : 파이널콜
// - [PhoneWidget] : 폭이 좁은 가로 휴대폰에서 글자·카드·버튼이 겹치지 않게 함
import 'dart:math' as math;

import 'package:flutter/material.dart';

/// 왼쪽 얼굴·손패·점수·조작 패널이 모두 들어가는 최소 폭입니다. 이보다 좁으면
/// 이 폭으로 그린 뒤 화면에 맞춰 줄입니다(iPhone SE 가로 568 등).
abstract final class FinalCallPhoneFit {
  static const double minimumWidth = 700;

  static double scaleOf(BuildContext context) =>
      math.min(1, MediaQuery.sizeOf(context).width / minimumWidth);
}

/// 화면 전체를 [FinalCallPhoneFit.scaleOf]만큼 줄입니다. 안전 영역도 함께 바꿉니다.
class FinalCallPhoneScaled extends StatelessWidget {
  const FinalCallPhoneScaled({super.key, required this.child, this.height});

  final Widget child;

  /// 줄이기 전의 높이입니다. null이면 부모 높이를 채웁니다.
  final double? height;

  @override
  Widget build(BuildContext context) {
    final k = FinalCallPhoneFit.scaleOf(context);
    if (k >= 1) return SizedBox(height: height, child: child);
    final media = MediaQuery.of(context);
    return LayoutBuilder(
      builder: (context, box) {
        final size = Size(box.maxWidth / k, height ?? box.maxHeight / k);
        return SizedBox(
          width: box.maxWidth,
          height: size.height * k,
          child: FittedBox(
            fit: BoxFit.fill,
            child: SizedBox.fromSize(
              size: size,
              child: MediaQuery(
                data: media.copyWith(
                  size: media.size / k,
                  padding: media.padding / k,
                  viewPadding: media.viewPadding / k,
                ),
                child: child,
              ),
            ),
          ),
        );
      },
    );
  }
}
