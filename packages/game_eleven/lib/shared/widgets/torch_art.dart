// [torch_art.dart] 는 게임 시작 인트로에서 화면을 덮는 어둠과 손전등 빛을 그리는 파일이다.
//
// - [Package] : ELEVEN
// - [Widget] : 태블릿 상판과 휴대폰 방이 같은 그림을 쓴다. 시각표는 [ElevenIntroMotion]에 있다.

// ========================[ import ]==========================
import 'package:flutter/painting.dart';
import 'package:game_eleven/shared/noir/noir_motion.dart';
import 'package:game_eleven/shared/noir/noir_tokens.dart';

// ============================================================

/// 인트로 [t]초의 어둠을 [bounds]에 덮습니다. 손전등이 켜져 있으면 [path]를 따라 둥글게 비춥니다.
void paintElevenIntroDark(
  Canvas canvas,
  Rect bounds,
  double t, {
  required List<ElevenTorchKey> path,
  double sway = 0,
}) {
  final darkness = ElevenIntroMotion.darkness(t);
  if (darkness <= 0) return;
  final dark = ElevenIntroColors.dark.withValues(alpha: darkness);
  final torch = ElevenIntroMotion.torch(path, t);
  if (torch == null) {
    canvas.drawRect(bounds, Paint()..color = dark);
    return;
  }
  final (center, radius) = torch;
  Color beam(double alpha) => ElevenIntroColors.beam.withValues(alpha: alpha);
  final core = beam(ElevenIntroColors.beamCore);
  canvas.drawRect(
    bounds,
    Paint()
      ..shader =
          RadialGradient(
            colors: [core, core, beam(ElevenIntroColors.beamRim), core, dark],
            stops: const [0, .476, .629, .8, 1],
          ).createShader(
            Rect.fromCircle(
              center: center + ElevenIntroMotion.sway(t, sway),
              radius: radius * 1.05,
            ),
          ),
  );
}
