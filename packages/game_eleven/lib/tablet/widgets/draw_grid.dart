import 'package:flutter/material.dart';
import 'package:game_eleven/shared/models/tiles.dart';
import 'package:game_eleven/shared/noir/noir_tokens.dart';
import 'package:game_eleven/shared/services/public_state_mapper.dart';
import 'package:game_eleven/shared/widgets/noir_tile.dart';

/// v2 선공 뽑기 덱. 서버가 공개하지 않은 숫자는 받거나 그리지 않습니다.
/// 고른 위치의 카드는 사라지고 각 플레이어 자리 슬롯은 판 위젯이 그립니다.
class ElevenDrawGrid extends StatelessWidget {
  const ElevenDrawGrid({
    super.key,
    required this.draw,
    this.nicknameOf,
    this.seatByUid,
    required this.enabled,
    required this.onPick,
    this.animate = false,
  });

  final ElevenDrawView draw;
  final String Function(String uid)? nicknameOf;
  final Map<String, int>? seatByUid;
  final bool enabled;
  final ValueChanged<int> onPick;
  final bool animate;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 1194,
    height: 834,
    child: Stack(
      children: [
        for (var slot = 0; slot < elevenDrawSlotCount; slot++)
          Positioned(
            left: (slot < 6 ? 267 + slot * 132 : 333 + (slot - 6) * 132) - 47,
            top: (slot < 6 ? 341 : 493) - 63,
            child: GestureDetector(
              key: ValueKey('eleven-draw-slot-$slot'),
              onTap: enabled && draw.nextPickerUid != null && draw.canPick(slot)
                  ? () => onPick(slot)
                  : null,
              child: SizedBox(
                width: 94,
                height: 126,
                child: draw.isTaken(slot)
                    ? DecoratedBox(
                        decoration: BoxDecoration(
                          border: Border.all(
                            color: ElevenV2Colors.mutedOnDim,
                            width: 2,
                          ),
                          borderRadius: BorderRadius.circular(10),
                        ),
                      )
                    : const FittedBox(
                        fit: BoxFit.fill,
                        child: ElevenNoirTile(
                          face: ElevenTileFace.back,
                          spec: ElevenTileSpec.tabletDrawSlot,
                        ),
                      ),
              ),
            ),
          ),
      ],
    ),
  );
}
