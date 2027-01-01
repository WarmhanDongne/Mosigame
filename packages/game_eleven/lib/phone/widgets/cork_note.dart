// [cork_note.dart] 는 ELEVEN 휴대폰 코르크판에 붙는 안내 종이 파일이다.
//
// - [Package] : ELEVEN
// - [Widget] : 압정 두 개로 붙인 종이와 한 줄 안내(자동 제출 때는 낸 타일도 함께)

// ========================[ import ]==========================
import 'package:flutter/material.dart';
import 'package:game_eleven/phone/animations/room_painter.dart';
import 'package:game_eleven/phone/widgets/tile_rack.dart';
import 'package:game_eleven/shared/noir/noir_motion.dart';
import 'package:game_eleven/shared/noir/noir_text.dart';
import 'package:game_eleven/shared/noir/noir_tokens.dart';
import 'package:game_kit/mosi_ui/mosi_text.dart';

// ============================================================

class ElevenCorkNote extends StatelessWidget {
  const ElevenCorkNote({super.key, required this.message, this.tile});

  final String message;

  /// 함께 보여 줄 내 타일(시간 초과로 낸 것).
  final int? tile;

  static const _slant = .009;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : ElevenRoomMotion.noteIn,
    curve: ElevenRoomMotion.tileCurve,
    builder: (context, t, child) => Transform.translate(
      offset: Offset(0, (1 - t) * -26),
      child: Opacity(opacity: t, child: child),
    ),
    child: CustomPaint(
      size: ElevenRoomLayout.size,
      painter: const _NotePainter(),
      child: Stack(
        children: [
          Positioned.fromRect(
            rect: ElevenRoomLayout.noteText,
            child: Transform.rotate(
              angle: _slant,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (tile case final tile?) ...[
                    ExcludeSemantics(
                      child: SizedBox.fromSize(
                        key: const ValueKey('eleven-note-tile'),
                        size: ElevenRoomLayout.noteTile,
                        child: FittedBox(
                          child: CustomPaint(
                            size: ElevenRoomLayout.tileTouch,
                            painter: ElevenHandTilePainter(value: tile),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: ElevenRoomLayout.noteGap),
                  ],
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Semantics(
                        liveRegion: true,
                        child: MosiText(
                          message,
                          maxLines: 1,
                          style: ElevenNoirText.status(
                            tile == null ? 79 : 48,
                            color: ElevenRoomColors.photoInk,
                            height: 1.2,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _NotePainter extends CustomPainter {
  const _NotePainter();

  @override
  void paint(Canvas canvas, Size size) {
    paintElevenRoomPaper(canvas, ElevenRoomLayout.note);
    for (final pin in ElevenRoomLayout.notePins) {
      paintElevenRoomPin(canvas, pin);
    }
  }

  @override
  bool shouldRepaint(_NotePainter oldDelegate) => false;
}
