import 'dart:io';

import 'package:flutter/services.dart';
import 'package:game_eleven/shared/noir/noir_tokens.dart';

/// 일레븐은 숫자와 본문 글꼴을 따로 씁니다.
Future<void> loadElevenFonts() async {
  Future<ByteData> read(String path) async =>
      ByteData.sublistView(File(path).readAsBytesSync());
  final body = FontLoader(ElevenNoirFonts.body);
  for (final weight in const ['Regular', 'SemiBold', 'Bold']) {
    body.addFont(
      read('packages/game_kit/assets/fonts/IBMPlexSansKR-$weight.ttf'),
    );
  }
  final number = FontLoader(ElevenNoirFonts.number)
    ..addFont(read('assets/fonts/StardosStencil-Bold.ttf'));
  await Future.wait([body.load(), number.load()]);
}
