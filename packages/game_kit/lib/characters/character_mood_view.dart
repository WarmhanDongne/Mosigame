import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:game_kit/characters/character_mood.dart';
import 'package:game_kit/characters/character_top_art.dart';
import 'package:game_kit/core/constants/room_character.dart';

/// 표정을 지은 캐릭터 앞모습입니다. 표정 그림이 없는 캐릭터는 평소 얼굴로 보여 줍니다.
///
/// [overlay]는 모자처럼 캐릭터 칸 위에 겹쳐 그릴 때 씁니다. 칸의 자리를 받습니다.
class CharacterMoodView extends StatelessWidget {
  const CharacterMoodView({
    super.key,
    required this.characterId,
    required this.size,
    this.mood = CharacterMood.happy,
    this.filter,
    this.overlay,
  });

  final String? characterId;
  final double size;
  final CharacterMood mood;
  final ColorFilter? filter;
  final void Function(Canvas canvas, Rect cell)? overlay;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: CharacterTopArt.instance,
    builder: (_, _) {
      final character = roomCharacterById(characterId ?? '');
      final sheet = character.moodAssetPath;
      return CustomPaint(
        size: Size.square(size),
        painter: _MoodPainter(
          art: CharacterTopArt.instance.image(sheet ?? character.assetPath),
          cell: sheet == null ? null : mood.index,
          filter: filter,
          overlay: overlay,
        ),
      );
    },
  );
}

class _MoodPainter extends CustomPainter {
  const _MoodPainter({
    required this.art,
    required this.cell,
    required this.filter,
    required this.overlay,
  });

  final ui.Image? art;
  final int? cell;
  final ColorFilter? filter;
  final void Function(Canvas canvas, Rect cell)? overlay;

  @override
  void paint(Canvas canvas, Size size) {
    final art = this.art, cell = this.cell;
    final rect = Offset.zero & size;
    if (art != null) {
      final width = art.width / (cell == null ? 1 : CharacterMoodSheet.columns);
      final height = art.height / (cell == null ? 1 : CharacterMoodSheet.rows);
      canvas.drawImageRect(
        art,
        Rect.fromLTWH(
          (cell ?? 0) % CharacterMoodSheet.columns * width,
          (cell ?? 0) ~/ CharacterMoodSheet.columns * height,
          width,
          height,
        ),
        rect,
        Paint()
          ..filterQuality = FilterQuality.medium
          ..colorFilter = filter,
      );
    }
    overlay?.call(canvas, rect);
  }

  @override
  bool shouldRepaint(_MoodPainter old) =>
      old.art != art ||
      old.cell != cell ||
      old.filter != filter ||
      old.overlay != overlay;
}
