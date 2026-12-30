import 'package:flutter/material.dart';
import 'package:game_eleven/preview/lobby_preview.dart';
import 'support/palette_preview_app.dart';

void main() => runApp(buildPreview());
Widget buildPreview() => PalettePreviewApp(
  title: '일레븐 공용 보드·타일 팔레트',
  builder: (_) => const ElevenPlayPreview(),
);
