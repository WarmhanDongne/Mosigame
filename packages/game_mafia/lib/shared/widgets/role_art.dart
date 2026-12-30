import 'package:flutter/material.dart';
import 'package:game_kit/characters/character_mood.dart';
import 'package:game_kit/characters/character_mood_view.dart';
import 'package:game_kit/characters/character_top_art.dart';
import 'package:game_kit/core/constants/room_character.dart';
import 'package:game_mafia/shared/models/game_state.dart';

const _images = 'packages/game_mafia/assets/games/mafia/images';

/// 마피아 그림의 경로입니다.
abstract final class MafiaImages {
  static const day = '$_images/room_day.webp';
  static const night = '$_images/room_night.webp';
  static const phoneDay = '$_images/phone_day.webp';
  static const phoneCover = '$_images/phone_cover.webp';
  static const phoneCitizen = '$_images/phone_citizen.webp';
  static const grain = '$_images/grain.webp';
  static const drip = '$_images/drip.webp';
  static const dripSmall = '$_images/drip_small.webp';
  static const hand = '$_images/hand.webp';
  static const sunrise = '$_images/sunrise.webp';
  static const cardBack = '$_images/card_back.webp';
  static const idCard = '$_images/id_card.webp';
}

/// 역할 모자와 그림자 모습입니다.
///
/// `roles/<캐릭터>.webp` 한 장에 3×3칸입니다. 앞모습 모자 넷, 위에서 본 모자 넷, 검은
/// 그림자 하나 순서이고, 모자 칸은 캐릭터 칸보다 [_lift]만큼 위를 담습니다.
abstract final class MafiaRoleArt {
  static const _lift = .3;
  static const _columns = 3;
  static const _shadowCell = 8;

  /// 캐릭터의 모자 그림입니다. 그림이 없는 예전 캐릭터는 null입니다.
  static String? _asset(String characterId) {
    final top = roomCharacterById(characterId).topAssetPath;
    if (top == null) return null;
    return 'packages/game_mafia/assets/games/mafia/roles/${top.split('/').last}';
  }

  static void preload(Iterable<String> characterIds) {
    for (final id in characterIds) {
      final asset = _asset(id);
      if (asset != null) CharacterTopArt.instance.image(asset);
    }
  }

  static void _paint(
    Canvas canvas,
    String characterId,
    int index,
    Rect cell, {
    Paint? paint,
  }) {
    final asset = _asset(characterId);
    final art = asset == null ? null : CharacterTopArt.instance.image(asset);
    if (art == null) return;
    final side = art.width / _columns;
    canvas.drawImageRect(
      art,
      Rect.fromLTWH(
        index % _columns * side,
        index ~/ _columns * side,
        side,
        side,
      ),
      cell,
      paint ?? (Paint()..filterQuality = FilterQuality.medium),
    );
  }

  /// 캐릭터 칸 [cell]에 맞춰 모자를 씌웁니다. [grow]는 나타나는 정도(0~1)입니다.
  static void paintHat(
    Canvas canvas,
    String characterId,
    MafiaRole role,
    Rect cell, {
    bool top = false,
    double grow = 1,
  }) {
    if (grow <= 0) return;
    final hat = cell.shift(Offset(0, -cell.height * _lift));
    canvas
      ..save()
      ..translate(hat.center.dx, hat.center.dy)
      ..scale(grow)
      ..translate(-hat.center.dx, -hat.center.dy);
    _paint(canvas, characterId, role.index + (top ? 4 : 0), hat);
    canvas.restore();
  }

  static void paintShadow(
    Canvas canvas,
    String characterId,
    Rect cell, {
    Paint? paint,
  }) => _paint(canvas, characterId, _shadowCell, cell, paint: paint);
}

/// 역할 모자를 쓴 캐릭터 앞모습입니다.
class MafiaRoleFace extends StatelessWidget {
  const MafiaRoleFace({
    super.key,
    required this.characterId,
    required this.role,
    required this.size,
    this.gray = false,
  });

  final String characterId;
  final MafiaRole role;
  final double size;
  final bool gray;

  @override
  Widget build(BuildContext context) {
    final face = CharacterMoodView(
      characterId: characterId,
      size: size,
      mood: role.isMafia ? CharacterMood.smug : CharacterMood.happy,
      overlay: (canvas, cell) =>
          MafiaRoleArt.paintHat(canvas, characterId, role, cell),
    );
    return gray ? ColorFiltered(colorFilter: mafiaGray, child: face) : face;
  }
}

/// 눈만 하얗게 빛나는 검은 그림자입니다. [filter]로 엑스레이처럼 물들일 수 있습니다.
class MafiaShadow extends StatelessWidget {
  const MafiaShadow({
    super.key,
    required this.characterId,
    required this.size,
    this.filter,
  });

  final String characterId;
  final double size;
  final ColorFilter? filter;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: CharacterTopArt.instance,
    builder: (_, _) => CustomPaint(
      size: Size.square(size),
      painter: _ShadowPainter(characterId, filter),
    ),
  );
}

class _ShadowPainter extends CustomPainter {
  const _ShadowPainter(this.characterId, this.filter);
  final String characterId;
  final ColorFilter? filter;

  @override
  void paint(Canvas canvas, Size size) => MafiaRoleArt.paintShadow(
    canvas,
    characterId,
    Offset.zero & size,
    paint: Paint()
      ..filterQuality = FilterQuality.medium
      ..colorFilter = filter,
  );

  // 그림이 늦게 읽히면 ListenableBuilder가 새 painter를 만들어 다시 그립니다.
  @override
  bool shouldRepaint(_ShadowPainter old) => true;
}

/// 탈락한 사람의 흑백 사진입니다.
const mafiaGray = ColorFilter.matrix(<double>[
  .3, .59, .11, 0, 0, //
  .3, .59, .11, 0, 0, //
  .3, .59, .11, 0, 0, //
  0, 0, 0, 1, 0,
]);
