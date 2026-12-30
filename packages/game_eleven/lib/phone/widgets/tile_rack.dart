import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:flutter/material.dart';
import 'dart:math' as math;
import 'package:game_eleven/game_copy.dart';
import 'package:game_eleven/shared/noir/noir_tokens.dart';
import 'package:game_eleven/shared/noir/noir_text.dart';
import 'package:game_eleven/shared/models/tiles.dart';
import 'package:game_eleven/shared/widgets/noir_tile.dart';
import 'package:game_kit/mosi_ui/mosi_text.dart';

/// The two fixed hand rows from the phone design. Only the owner's tiles are read.
class ElevenTileRack extends StatelessWidget {
  const ElevenTileRack({
    super.key,
    required this.remaining,
    required this.selected,
    required this.enabled,
    required this.onSelect,
    this.playOrderOf,
  });

  final List<int> remaining;
  final int? selected;
  final bool enabled;
  final ValueChanged<int> onSelect;
  final int? Function(int tile)? playOrderOf;

  static const blackRow = [0, 2, 4, 6, 8, 11];
  static const whiteRow = [1, 3, 5, 7, 9];

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => SizedBox(
      width: constraints.hasBoundedWidth
          ? math.min(508, constraints.maxWidth)
          : 508,
      height: constraints.hasBoundedHeight
          ? math.min(190, constraints.maxHeight)
          : 190,
      child: FittedBox(
        fit: BoxFit.contain,
        child: SizedBox(
          width: 508,
          height: 190,
          child: Column(
            children: [
              _row(blackRow, mosiTheme: MosiColorTheme.of(context)),
              const SizedBox(height: ElevenNoirSpacing.handRowGap),
              _row(whiteRow, mosiTheme: MosiColorTheme.of(context)),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _row(
    List<int> values, {
    MosiColorTheme mosiTheme = MosiColorTheme.base,
  }) => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      for (var i = 0; i < values.length; i++) ...[
        if (i > 0) const SizedBox(width: ElevenNoirSpacing.handTileGap),
        _tile(values[i], mosiTheme: mosiTheme),
      ],
    ],
  );

  Widget _tile(int value, {MosiColorTheme mosiTheme = MosiColorTheme.base}) {
    final available = remaining.contains(value);
    final tappable = enabled && available;
    final state = !available
        ? ElevenTileState.used
        : selected == value && enabled
        ? ElevenTileState.selected
        : enabled
        ? ElevenTileState.normal
        : ElevenTileState.locked;
    final order = !available ? playOrderOf?.call(value) : null;
    final tile = ElevenNoirTile(
      face: ElevenTileFace.ofValue(value),
      value: value,
      spec: ElevenTileSpec.phoneHand,
      state: state,
      badgeLabel: ElevenScreenCopy.selectedBadge,
      creamEdge: true,
      semanticsLabel: ElevenScreenCopy.tileName(
        ElevenTileColor.of(value) == ElevenTileColor.black
            ? ElevenScreenCopy.black
            : ElevenScreenCopy.white,
        value,
      ),
    );
    return Semantics(
      button: tappable,
      label: order == null ? null : '$value · $order번째로 냄',
      child: GestureDetector(
        key: ValueKey('eleven-tile-$value'),
        onTap: tappable ? () => onSelect(value) : null,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            tile,
            if (order != null)
              Positioned(
                right: 5,
                top: 5,
                child: Container(
                  width: 20,
                  height: 20,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: ElevenNoirColors.red,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: MosiText(
                    '$order',
                    style: ElevenNoirText.tag(mosiTheme: mosiTheme),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
