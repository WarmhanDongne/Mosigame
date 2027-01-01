// [character_act.dart] 는 ELEVEN 캐릭터의 동작에 이름을 붙이고, 이름대로 자세를 그리는 파일이다.
//
// - [Package] : ELEVEN
// - [Widget] : 공용 캐릭터 그림([CharacterTopArt]) + 장갑([ElevenGloveArt])
//
// 화면은 '밀기'·'초조' 같은 이름([ElevenCharacterAct])만 고른다. 나중에 공용 캐릭터에 진짜
// 동작 그림이 들어오면 이 파일의 자세 계산만 바꾸면 되고 화면 코드는 그대로다.

// ========================[ import ]==========================
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:game_eleven/shared/noir/noir_motion.dart';
import 'package:game_eleven/shared/noir/noir_tokens.dart';
import 'package:game_eleven/shared/widgets/desk_art.dart';
import 'package:game_kit/characters/character_top_art.dart';
import 'package:game_kit/core/constants/room_character.dart';

// ============================================================

enum ElevenCharacterAct {
  /// 대기: 숨 쉬고 가끔 눈을 깜박인다.
  idle,

  /// 끙끙 밀기: 카드에 기대 힘을 준다. [ElevenCharacterPose.strain]으로 세기를 정한다.
  push,

  /// 초조: 떨면서 땀을 흘린다(남은 시간 10초).
  nervous,

  /// 이김: 신나서 뛴다.
  win,

  /// 짐: 기울어 주저앉는다.
  lose,
}

/// 캐릭터 한 명의 자리와 자세입니다. 움직임 계산은 장면이 하고 여기서는 그리기만 합니다.
@immutable
class ElevenCharacterPose {
  const ElevenCharacterPose({
    required this.foot,
    required this.height,
    this.up = -math.pi / 2,
    this.act = ElevenCharacterAct.idle,
    this.strain = 0,
    this.lean = 0,
    this.squash = 0,
    this.hop = 0,
    this.opacity = 1,
    this.turn = 0,
    this.blink,
    this.hands = const [],
    this.handSize = 34,
  });

  /// 발이 닿는 자리.
  final Offset foot;

  /// 캐릭터 키(좌표 단위).
  final double height;

  /// 머리가 향하는 방향(라디안).
  final double up;
  final ElevenCharacterAct act;

  /// 밀 때 힘을 주는 정도(0–1).
  final double strain;
  final double lean;

  /// 눌림(+)·늘어남(-).
  final double squash;

  /// 바닥에서 떠오른 높이. 그림자는 그대로 두고 몸만 뜬다.
  final double hop;
  final double opacity;

  /// 돌아선 정도(0 앞모습, 1 뒷모습). 카드를 밀거나 맞댈 때는 등을 보인다.
  final double turn;

  /// 눈을 감았는지. null이면 동작에 맞춰 스스로 깜박인다. 깜짝 놀라 얼어 있을 때만 정한다.
  final bool? blink;

  /// 장갑 자리(왼손, 오른손). 비어 있으면 장갑을 그리지 않는다.
  /// 앞을 보면 몸 위에, 등을 보이면 몸에 가려지게 그린다.
  final List<Offset> hands;
  final double handSize;
}

abstract final class ElevenCharacterArt {
  /// 공용 그림 한 칸에서 몸이 차지하는 키(칸 단위)입니다.
  static const _bodyUnits = 2.55;

  /// 발에서 머리 끝까지(칸 단위). 공용 그림마다 키가 달라 왕관 자리를 맞출 때만 쓴다.
  /// 새 캐릭터가 추가되어 여기 없으면 [_headFallback]으로 그린다.
  static const _head = <String, double>{
    'bell': 1.59,
    'bigben': 2.25,
    'bubbletea': 2.31,
    'card': 2.08,
    'cheomseongdae': 2.34,
    'chip': 1.72,
    'donut': 1.81,
    'dubaicookie': 1.85,
    'eiffel': 2.34,
    'icepop': 2.08,
    'liberty': 1.99,
    'macaron': 1.81,
    'moai': 2.31,
    'onigiri': 1.78,
    'pawn': 2.15,
    'pisa': 2.42,
    'pudding': 1.54,
    'puzzle': 1.93,
    'pyramid': 1.5,
    'sandglass': 2.48,
    'top': 1.96,
    'tteokbokki': 2.24,
    'windmill': 1.88,
    'yut': 2.23,
  };
  static const _headFallback = 2.0;

  /// 키가 [height]인 캐릭터의 발에서 머리 끝까지 거리입니다.
  static double headTop(String characterId, double height) {
    final asset = roomCharacterById(characterId).topAssetPath;
    final name = asset?.split('/').last.split('.').first;
    return (_head[name] ?? _headFallback) * height / _bodyUnits;
  }

  /// [clock]은 계속 흐르는 시간(초)입니다. 동작 줄이기에서는 0으로 고정합니다.
  static void paint(
    Canvas canvas,
    String characterId,
    ElevenCharacterPose pose, {
    double clock = 0,
    int seed = 0,
  }) {
    if (pose.opacity <= 0) return;
    final t = clock + seed * 1.7;
    final moving = clock > 0;
    var lean = pose.lean;
    var stretch = -pose.squash;
    var hop = pose.hop;
    var shake = 0.0;
    var blink = moving && (t % 3.6) < .13;
    switch (pose.act) {
      case ElevenCharacterAct.idle:
        if (moving) stretch += .018 * math.sin(t * 2.3);
      case ElevenCharacterAct.push:
        blink = pose.strain > .45;
        if (moving) shake = pose.strain * 1.4 * math.sin(t * 46);
      case ElevenCharacterAct.nervous:
        if (moving) {
          shake = 1.3 * math.sin(t * 38);
          lean += .05 * math.sin(t * 5);
        }
        stretch -= .05;
      case ElevenCharacterAct.win:
        if (moving) {
          final beat = math.sin((t % .62) / .62 * math.pi);
          hop += pose.height * .16 * beat;
          stretch += .07 * beat - .03;
          lean += .09 * math.sin(t * 5.05);
        }
      case ElevenCharacterAct.lose:
        lean += .3;
        stretch -= .12;
        blink = !moving || (t % 4.2) > 1.1;
    }
    final head = Offset(math.cos(pose.up), math.sin(pose.up));
    final across = Offset(-head.dy, head.dx);
    final unit = pose.height / _bodyUnits;
    final lifted = (hop / pose.height).clamp(0.0, 1.0);
    // 빛이 왼쪽 아래에서 와서 그림자는 화면 오른쪽 위로 눕는다.
    final body = pose.height * .62;
    canvas
      ..save()
      ..translate(
        pose.foot.dx + head.dx * body * .5 + pose.height * (.13 + lifted * .2),
        pose.foot.dy + head.dy * body * .5 - pose.height * (.1 + lifted * .16),
      )
      ..rotate(pose.up + math.pi / 2)
      ..drawOval(
        Rect.fromCenter(
          center: Offset.zero,
          width: pose.height * (.54 - lifted * .1),
          height: pose.height * (.82 - lifted * .16),
        ),
        Paint()
          ..color = ElevenDeskColors.shadow.withValues(
            alpha: .4 * pose.opacity * (1 - lifted * .5),
          )
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, pose.height * .045),
      )
      ..restore();
    final behind = pose.turn > .5;
    if (behind) _gloves(canvas, pose, across * shake);
    CharacterTopArt.instance.paint(
      canvas,
      characterId: characterId,
      foot: pose.foot + head * hop + across * shake,
      unit: unit,
      up: pose.up,
      lean: lean,
      stretch: stretch.clamp(-.4, .4),
      opacity: pose.opacity,
      blink: pose.blink ?? blink,
      turn: pose.turn,
    );
    if (pose.act == ElevenCharacterAct.nervous) {
      _sweat(canvas, pose, head, across, t, moving);
    }
    if (!behind) _gloves(canvas, pose, across * shake);
  }

  static void _gloves(Canvas canvas, ElevenCharacterPose pose, Offset shake) {
    for (final (index, hand) in pose.hands.indexed) {
      ElevenGloveArt.paint(
        canvas,
        center: hand + shake,
        size: pose.handSize,
        left: index == 0,
        up: pose.up,
        opacity: pose.opacity,
      );
    }
  }

  static void _sweat(
    Canvas canvas,
    ElevenCharacterPose pose,
    Offset head,
    Offset across,
    double t,
    bool moving,
  ) {
    for (final (index, side) in const [1.0, -1.0].indexed) {
      final k = moving ? (t * 1.3 + index * .5) % 1 : .35;
      final at =
          pose.foot +
          head * pose.height * (.92 + .14 * ElevenEase.outCubic(k)) +
          across * side * pose.height * (.3 + .2 * k);
      final r = pose.height * .035;
      final drop = Path()
        ..addOval(Rect.fromCircle(center: at, radius: r))
        ..addPolygon([
          at + across * r * .8,
          at - across * r * .8,
          at + head * r * 2.4,
        ], true);
      canvas.drawPath(
        drop,
        Paint()
          ..color = ElevenDeskColors.sweat.withValues(
            alpha: (1 - k) * pose.opacity,
          ),
      );
    }
  }
}
