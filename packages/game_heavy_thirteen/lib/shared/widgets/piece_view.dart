import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:game_heavy_thirteen/game_theme.dart';
import 'package:game_heavy_thirteen/shared/models/game_state.dart';
import 'package:game_heavy_thirteen/shared/widgets/pieces.dart';

const heavyPiecesAsset =
    'packages/game_heavy_thirteen/assets/games/heavy_thirteen/images/pieces.webp';

/// 무대와 같은 그림으로 돌 하나를 그립니다. [size]는 가장 큰 돌(6)의 크기입니다.
class HeavyStoneView extends StatelessWidget {
  const HeavyStoneView(this.weight, {super.key, required this.size});
  final int weight;
  final double size;

  @override
  Widget build(BuildContext context) => HeavyPieceView(
    HeavyPieces.stones[weight],
    size: Size.square(size),
    scale: size / HeavyPieces.stones.last.size.width,
  );
}

/// 그림 한 장에서 조각 하나를 잘라 그립니다. 그림이 준비되기 전에는 비워 둡니다.
class HeavyPieceView extends StatefulWidget {
  const HeavyPieceView(
    this.piece, {
    super.key,
    required this.size,
    required this.scale,
  });

  final HeavyPiece piece;
  final Size size;

  /// 판 단위 1의 화면 길이입니다.
  final double scale;

  @override
  State<HeavyPieceView> createState() => _HeavyPieceViewState();
}

class _HeavyPieceViewState extends State<HeavyPieceView> {
  ImageStream? _stream;
  late final _listener = ImageStreamListener((info, _) {
    if (mounted) setState(() => _image = info.image);
  }, onError: (error, _) => debugPrint('돌 그림을 읽지 못했습니다: $error'));
  ui.Image? _image;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final next = const AssetImage(
      heavyPiecesAsset,
    ).resolve(createLocalImageConfiguration(context));
    if (next.key == _stream?.key) return;
    _stream?.removeListener(_listener);
    _stream = next..addListener(_listener);
  }

  @override
  void dispose() {
    _stream?.removeListener(_listener);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: widget.size,
    painter: _PiecePainter(_image, widget.piece, widget.scale),
  );
}

class _PiecePainter extends CustomPainter {
  const _PiecePainter(this.image, this.piece, this.scale);
  final ui.Image? image;
  final HeavyPiece piece;
  final double scale;

  @override
  void paint(Canvas canvas, Size size) {
    final image = this.image;
    if (image == null) return;
    canvas.drawImageRect(
      image,
      piece.source,
      Rect.fromCenter(
        center: size.center(Offset.zero),
        width: piece.size.width * scale,
        height: piece.size.height * scale,
      ),
      Paint()..filterQuality = FilterQuality.medium,
    );
  }

  @override
  bool shouldRepaint(_PiecePainter old) =>
      old.image != image || old.piece != piece || old.scale != scale;
}

/// 칩 하나입니다. 가운데에 [child]를 올릴 수 있습니다.
class HeavyChipView extends StatelessWidget {
  const HeavyChipView(
    this.chip, {
    super.key,
    required this.size,
    this.rim,
    this.shadow = const [
      BoxShadow(color: HeavyColors.shadow, offset: Offset(0, 4)),
    ],
    this.child,
  });

  final HeavyChip chip;
  final double size;

  /// 흰 테두리의 굵기입니다.
  final double? rim;
  final List<BoxShadow> shadow;
  final Widget? child;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: chip == HeavyChip.rainbow ? null : HeavyColors.porters[chip.index],
      gradient: chip == HeavyChip.rainbow
          ? const SweepGradient(
              colors: HeavyColors.rainbow,
              transform: GradientRotation(-1.5708),
            )
          : null,
      boxShadow: shadow,
    ),
    foregroundDecoration: BoxDecoration(
      shape: BoxShape.circle,
      border: Border.all(
        color: Colors.white.withValues(alpha: .85),
        width: rim ?? size * .09,
      ),
    ),
    child: child,
  );
}
