// [character_top_art.dart] 는 게임판을 위에서 내려다본 캐릭터를 그리는 파일이다.
//
// - [Package] : 공용(파이널콜·러시안 룰렛)
// - [Class] : 그림 보관([CharacterTopArt]), 자리 색([characterZoneColor])
//
// 그림은 `character_top/<이름>.webp` 한 장에 6×4칸입니다.
// 서 있음 · 눈 감음 · 표정 14개 / 묶임 · 묶인 채 눈 감음 · 표정 6개
// 뒤로 돌아서는 그림은 `character_turn/<이름>.webp` 한 장에 2×2칸입니다.
// 45° · 옆 / 135° · 뒷모습
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:game_kit/characters/character_mood.dart';
import 'package:game_kit/core/constants/room_character.dart';

/// 위에서 본 캐릭터 그림을 한 번만 읽어 두고, 읽히면 화면에 알립니다.
class CharacterTopArt extends ChangeNotifier {
  CharacterTopArt._();
  static final instance = CharacterTopArt._();

  /// 한 칸이 담는 폭(판 좌표 단위)입니다. 캐릭터 키가 약 3입니다.
  static const cellUnits = 3.8;

  /// 칸 안에서 발이 닿는 자리(위에서부터의 비율)입니다.
  static const footRatio = .816;

  static const _columns = 6;
  static const _rows = 4;
  static const _tiedCell = 16;

  /// 묶인 모습에 그려 둔 표정입니다. 나머지는 가장 비슷한 표정으로 대신합니다.
  static int _tiedMood(CharacterMood mood) => switch (mood) {
    CharacterMood.happy || CharacterMood.smug || CharacterMood.tease => 0,
    CharacterMood.laugh || CharacterMood.star => 1,
    CharacterMood.wow || CharacterMood.dizzy => 2,
    CharacterMood.scared || CharacterMood.sad || CharacterMood.cry => 3,
    CharacterMood.focus || CharacterMood.angry => 4,
    CharacterMood.think || CharacterMood.sleepy => 5,
  };

  static int _cell({
    required bool tied,
    required bool blink,
    CharacterMood? mood,
  }) =>
      (tied ? _tiedCell : 0) +
      (mood == null
          ? (blink ? 1 : 0)
          : 2 + (tied ? _tiedMood(mood) : mood.index));

  final _images = <String, ui.Image?>{};

  /// [asset]을 읽어 둡니다. 아직이면 null이고, 준비되면 [notifyListeners]합니다.
  ui.Image? image(String asset) {
    if (_images.containsKey(asset)) return _images[asset];
    _images[asset] = null;
    final stream = AssetImage(asset).resolve(ImageConfiguration.empty);
    late final ImageStreamListener listener;
    listener = ImageStreamListener(
      (info, _) {
        _images[asset] = info.image;
        stream.removeListener(listener);
        notifyListeners();
      },
      onError: (error, _) {
        stream.removeListener(listener);
        debugPrint('캐릭터 그림을 읽지 못했습니다: $asset ($error)');
      },
    );
    stream.addListener(listener);
    return _images[asset];
  }

  /// 돌아서는 장면이 있는 게임만 [turn]을 켜서 뒷모습 그림도 함께 읽습니다.
  void preload(Iterable<String> characterIds, {bool turn = false}) {
    for (final id in characterIds) {
      final character = roomCharacterById(id);
      image(character.topAssetPath ?? character.assetPath);
      final turned = turn ? character.turnAssetPath : null;
      if (turned != null) image(turned);
    }
  }

  static Rect _source(ui.Image art, int cell) {
    final width = art.width / _columns, height = art.height / _rows;
    return Rect.fromLTWH(
      cell % _columns * width,
      cell ~/ _columns * height,
      width,
      height,
    );
  }

  /// 발이 [foot]에 닿고 머리가 [up] 방향(라디안)을 향하게 그립니다.
  ///
  /// [unit]은 판 좌표 1의 화면 길이, [stretch]는 눌림(-)과 늘어남(+)입니다.
  /// [turn]은 돌아선 정도(0 앞모습, 1 뒷모습)이고, 묶인 모습은 앞모습만 있습니다.
  /// [mood]가 있으면 [blink]보다 앞섭니다. [overlay]는 모자처럼 같은 칸에 겹쳐 그릴 것이
  /// 있을 때 캐릭터와 똑같이 돌리고 눌러 그리게 합니다.
  void paint(
    Canvas canvas, {
    required String characterId,
    required Offset foot,
    required double unit,
    double up = -math.pi / 2,
    double lean = 0,
    double stretch = 0,
    double scale = 1,
    double opacity = 1,
    bool tied = false,
    bool blink = false,
    CharacterMood? mood,
    double gray = 0,
    double turn = 0,
    void Function(Canvas canvas, Rect cell)? overlay,
  }) {
    if (opacity <= 0 || scale <= 0) return;
    final character = roomCharacterById(characterId);
    final top = character.topAssetPath;
    // 0이면 앞모습, 1–4는 돌아서는 그림의 칸입니다.
    final step = tied ? 0 : (turn.clamp(0.0, 1.0) * 4).round();
    final turnedAsset = step == 0 ? null : character.turnAssetPath;
    final turned = turnedAsset == null ? null : image(turnedAsset);
    final art = turned ?? image(top ?? character.assetPath);
    if (art == null) return;
    final size = cellUnits * unit * scale;
    final source = top == null
        ? Offset.zero & Size(art.width.toDouble(), art.height.toDouble())
        : turned == null
        ? _source(art, _cell(tied: tied, blink: blink, mood: mood))
        : Rect.fromLTWH(
            step.isEven ? art.width / 2 : 0,
            step > 2 ? art.height / 2 : 0,
            art.width / 2,
            art.height / 2,
          );
    canvas
      ..save()
      ..translate(foot.dx, foot.dy)
      ..rotate(up + math.pi / 2 + lean)
      ..scale(1 - stretch * .5, 1 + stretch);
    final rect = top == null
        ? Rect.fromCenter(
            center: Offset(0, -size * .36),
            width: size * .74,
            height: size * .74,
          )
        : Rect.fromLTWH(-size / 2, -size * footRatio, size, size);
    final paint = Paint()
      ..filterQuality = FilterQuality.medium
      ..color = Colors.black.withValues(alpha: opacity.clamp(0.0, 1.0));
    if (gray > 0) paint.colorFilter = _grayFilter(gray.clamp(0.0, 1.0));
    canvas.drawImageRect(art, source, rect, paint);
    overlay?.call(canvas, rect);
    canvas.restore();
  }
}

ColorFilter _grayFilter(double t) {
  const r = .299 * .8, g = .587 * .8, b = .114 * .8, lift = 30.0;
  double k(double own, double other) => own * (1 - t) + other * t;
  return ColorFilter.matrix(<double>[
    k(1, r), k(0, g), k(0, b), 0, lift * t, //
    k(0, r), k(1, g), k(0, b), 0, lift * t, //
    k(0, r), k(0, g), k(1, b), 0, lift * t, //
    0, 0, 0, 1, 0,
  ]);
}

/// 자리 바닥을 칠하는 캐릭터 고유색입니다. 그림을 바꾸면 함께 맞춥니다.
Color characterZoneColor(String characterId) =>
    _zoneColors[roomCharacterById(characterId).id] ?? const Color(0xFF5C5668);

const _zoneColors = <String, Color>{
  'cat': Color(0xFF513FAB),
  'bear': Color(0xFF23857A),
  'bee': Color(0xFF9E3446),
  'kindbear': Color(0xFF357A50),
  'hedgehog': Color(0xFF3563C4),
  'elephant': Color(0xFFB06D3C),
  'shark': Color(0xFF98407F),
  'owl': Color(0xFFA8772A),
  'dubaicookie': Color(0xFF7A4A36),
  'bubbletea': Color(0xFFA0694E),
  'tteokbokki': Color(0xFFA83E30),
  'pudding': Color(0xFFA6852F),
  'donut': Color(0xFFB04C7C),
  'onigiri': Color(0xFF4E5A6E),
  'icepop': Color(0xFF2F8790),
  'macaron': Color(0xFF6A56B4),
  'eiffel': Color(0xFFB04463),
  'pyramid': Color(0xFFA87A24),
  'pisa': Color(0xFF5E8A45),
  'moai': Color(0xFF59637C),
  'bigben': Color(0xFF8C6238),
  'liberty': Color(0xFF2F8C78),
  'windmill': Color(0xFF2F63B0),
  'cheomseongdae': Color(0xFF6353B0),
};
