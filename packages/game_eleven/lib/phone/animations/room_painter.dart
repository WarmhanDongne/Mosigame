// [room_painter.dart] 는 ELEVEN 휴대폰 방(벽·코르크판·책상)과 내 캐릭터를 그리는 파일이다.
//
// - [Package] : ELEVEN
// - [Animation] : 움직이지 않는 방, 캐릭터와 미는 카드, 끝난 화면의 수사 보드
//
// 좌표는 844×390 기준이고 [ElevenRoomFrame]이 실제 화면에 맞춘다. 남는 가장자리는 벽과 책상이
// 이어져 빈 띠가 생기지 않는다.

// ========================[ import ]==========================
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:game_eleven/phone/animations/room_show.dart';
import 'package:game_eleven/shared/models/tiles.dart';
import 'package:game_eleven/shared/noir/noir_motion.dart';
import 'package:game_eleven/shared/noir/noir_text.dart';
import 'package:game_eleven/shared/noir/noir_tokens.dart';
import 'package:game_eleven/shared/widgets/character_act.dart';
import 'package:game_eleven/shared/widgets/desk_art.dart';
import 'package:game_eleven/shared/widgets/torch_art.dart';
import 'package:game_kit/characters/character_top_art.dart';

// ============================================================

/// 844×390 방을 실제 화면 크기에 맞춘 배율과 자리입니다.
@immutable
class ElevenRoomFrame {
  ElevenRoomFrame(Size screen)
    : scale = math.min(
        screen.width / ElevenRoomLayout.size.width,
        screen.height / ElevenRoomLayout.size.height,
      ),
      _screen = screen;

  final double scale;
  final Size _screen;

  Offset get origin => Offset(
    (_screen.width - ElevenRoomLayout.size.width * scale) / 2,
    (_screen.height - ElevenRoomLayout.size.height * scale) / 2,
  );

  /// 화면 전체를 844×390 좌표로 나타낸 네모(가장자리가 더 넓다).
  Rect get visible => Rect.fromLTWH(
    -origin.dx / scale,
    -origin.dy / scale,
    _screen.width / scale,
    _screen.height / scale,
  );

  void apply(Canvas canvas) => canvas
    ..translate(origin.dx, origin.dy)
    ..scale(scale);
}

Path _quad(List<Offset> points) => Path()..addPolygon(points, true);

/// 종이 한 장: 아래로 떨어지는 그림자와 바탕.
void paintElevenRoomPaper(
  Canvas canvas,
  List<Offset> corners, {
  Color color = ElevenRoomColors.note,
}) {
  final path = _quad(corners);
  canvas
    ..drawPath(
      path.shift(const Offset(4, 5)),
      Paint()
        ..color = ElevenDeskColors.shadow.withValues(alpha: .32)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
    )
    ..drawPath(path, Paint()..color = color);
}

/// 압정. 빛은 왼쪽 위에서 와서 그림자가 오른쪽 아래로 진다.
void paintElevenRoomPin(
  Canvas canvas,
  Offset center, {
  double radius = 6,
  Color color = ElevenRoomColors.pin,
}) {
  canvas
    ..drawOval(
      Rect.fromCenter(
        center: center + Offset(radius * .75, radius * 1.1),
        width: radius * 1.9,
        height: radius * 2.5,
      ),
      Paint()
        ..color = ElevenDeskColors.shadow.withValues(alpha: .28)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, radius * .25),
    )
    ..drawCircle(center, radius, Paint()..color = color)
    ..drawCircle(
      center + Offset(-radius * .28, -radius * .3),
      radius * .34,
      Paint()
        ..color = ElevenRoomColors.pinShine.withValues(
          alpha: color == ElevenRoomColors.pin ? .9 : .35,
        ),
    );
}

/// 움직이지 않는 방. [ended]면 받침과 트레이를 치운 책상만 남습니다.
class ElevenRoomPainter extends CustomPainter {
  const ElevenRoomPainter({this.ended = false, this.memos = false});

  final bool ended;

  /// 안내 종이가 없을 때 빈 메모 두 장을 붙일지.
  final bool memos;

  @override
  void paint(Canvas canvas, Size size) {
    final frame = ElevenRoomFrame(size);
    frame.apply(canvas);
    final view = frame.visible;
    canvas.drawRect(view, Paint()..color = ElevenRoomColors.wall);
    _cork(canvas, view);
    _desk(canvas, view);
    if (memos && !ended) {
      for (final (corners, pin) in ElevenRoomLayout.memos) {
        paintElevenRoomPaper(canvas, corners, color: ElevenRoomColors.memo);
        paintElevenRoomPin(
          canvas,
          pin,
          radius: 5,
          color: ElevenRoomColors.memoPin,
        );
      }
    }
    if (!ended) {
      _stand(canvas);
      _tray(canvas);
    }
  }

  /// 위로 갈수록 넓어 보이는 코르크판. 옆 선은 화면 위 끝까지 이어진다.
  void _cork(Canvas canvas, Rect view) {
    const bottom = ElevenRoomLayout.boardBottom;
    const slope = 27.5 / bottom;
    Path board(double inset) {
      final top = view.top - 20;
      double left(double y) => 12.5 + inset + y * slope;
      double right(double y) => 831.5 - inset - y * slope;
      return _quad([
        Offset(left(top), top),
        Offset(right(top), top),
        Offset(right(bottom - inset), bottom - inset),
        Offset(left(bottom - inset), bottom - inset),
      ]);
    }

    canvas
      ..drawPath(
        board(0).shift(const Offset(5, 3)),
        Paint()
          ..color = ElevenDeskColors.shadow.withValues(alpha: .35)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
      )
      ..drawPath(board(0), Paint()..color = ElevenRoomColors.corkEdge)
      ..drawPath(board(6.5), Paint()..color = ElevenRoomColors.corkEdgeShade);
    final inner = board(8);
    canvas
      ..drawPath(inner, Paint()..color = ElevenRoomColors.cork)
      ..save()
      ..clipPath(inner);
    // 코르크 알갱이. 고정된 난수라 다시 그려도 같은 자리다.
    final random = math.Random(4);
    final grain = Paint();
    for (var i = 0; i < 1500; i++) {
      grain.color = ElevenRoomColors.corkGrain.withValues(
        alpha: .1 + random.nextDouble() * .16,
      );
      canvas.drawCircle(
        Offset(
          view.left + random.nextDouble() * view.width,
          view.top + random.nextDouble() * (bottom - view.top),
        ),
        .6 + random.nextDouble() * 1.1,
        grain,
      );
    }
    canvas.restore();
  }

  void _desk(Canvas canvas, Rect view) {
    const top = ElevenRoomLayout.deskTop;
    canvas
      ..drawRect(
        Rect.fromLTRB(view.left, top - 1.5, view.right, view.bottom),
        Paint()..color = ElevenRoomColors.corkEdgeShade,
      )
      ..drawRect(
        Rect.fromLTRB(view.left, top, view.right, view.bottom),
        Paint()..color = ElevenRoomColors.desk,
      );
    final random = math.Random(9);
    final grain = Paint()..strokeWidth = .8;
    for (var i = 0; i < 90; i++) {
      grain.color = ElevenRoomColors.deskGrain.withValues(
        alpha: .18 + random.nextDouble() * .3,
      );
      final x = view.left + random.nextDouble() * view.width;
      final y = top + 2 + random.nextDouble() * (view.bottom - top);
      canvas.drawLine(
        Offset(x, y),
        Offset(x + 60 + random.nextDouble() * 220, y + random.nextDouble()),
        grain,
      );
    }
    final seam = Paint()
      ..color = ElevenRoomColors.deskSeam.withValues(alpha: .75)
      ..strokeWidth = 1.2;
    var gap = 28.0;
    for (var y = 271.0; y < view.bottom; y += gap) {
      canvas.drawLine(Offset(view.left, y), Offset(view.right, y), seam);
      gap += 9;
    }
  }

  void _stand(Canvas canvas) {
    const top = ElevenRoomLayout.stand;
    canvas
      ..drawOval(
        top.shift(const Offset(5, 6)),
        Paint()
          ..color = ElevenDeskColors.shadow.withValues(alpha: .35)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      )
      ..drawOval(
        top.shift(const Offset(0, 5)),
        Paint()..color = ElevenRoomColors.standSide,
      )
      ..drawOval(top, Paint()..color = ElevenRoomColors.standTop);
  }

  void _tray(Canvas canvas) {
    final outer = RRect.fromRectAndRadius(
      ElevenRoomLayout.tray,
      const Radius.circular(ElevenRoomLayout.trayRadius),
    );
    final inner = RRect.fromRectAndRadius(
      const Rect.fromLTRB(41, 283, 803.5, 365),
      const Radius.circular(ElevenRoomLayout.trayWellRadius),
    );
    canvas
      ..drawRRect(
        outer.shift(const Offset(2, 4)),
        Paint()
          ..color = ElevenDeskColors.shadow.withValues(alpha: .3)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      )
      ..drawRRect(outer, Paint()..color = ElevenRoomColors.trayLip)
      ..drawRRect(
        outer.deflate(1.6),
        Paint()..color = ElevenRoomColors.trayEdge,
      )
      ..drawRRect(inner, Paint()..color = ElevenRoomColors.trayInner);
  }

  @override
  bool shouldRepaint(ElevenRoomPainter old) =>
      old.ended != ended || old.memos != memos;
}

/// 시작 인트로의 어둠과 손전등. 844×390 좌표이고 가장자리까지([bounds]) 덮습니다.
class ElevenRoomIntroPainter extends CustomPainter {
  ElevenRoomIntroPainter({required this.show, required this.bounds})
    : super(repaint: show);

  final ElevenRoomShow show;
  final Rect bounds;

  @override
  void paint(Canvas canvas, Size size) {
    final t = show.introTime;
    if (t == null) return;
    paintElevenIntroDark(
      canvas,
      bounds,
      t,
      path: ElevenIntroMotion.roomTorch,
      sway: 2,
    );
  }

  @override
  bool shouldRepaint(ElevenRoomIntroPainter old) =>
      old.show != show || old.bounds != bounds;
}

/// 밀기의 한순간: 카드 자리와 그 뒤에서 미는 캐릭터 자세입니다.
@immutable
class ElevenRoomPushMoment {
  const ElevenRoomPushMoment({
    required this.card,
    required this.tilt,
    required this.lift,
    required this.pose,
  });

  final Offset card;
  final double tilt;
  final double lift;
  final ElevenCharacterPose pose;

  /// [t]초일 때. 시안의 끙끙 밀기(세 번 힘주기)와 시간 초과 밀기(한 번에)입니다.
  factory ElevenRoomPushMoment.at(ElevenRoomPush push, double t) =>
      push.auto ? _hurried(push, t) : _strained(push, t);

  static const _gap = 32.0;
  static const _pushHeight = ElevenRoomLayout.pushHeight;

  /// 카드와 캐릭터가 화면 위로 완전히 빠져나가는 거리.
  static const _exit = 360.0;

  static ElevenRoomPushMoment _strained(ElevenRoomPush push, double t) {
    final reach = ElevenEase.seg(t, .1, .5);
    var step = 0.0, effort = 0.0;
    for (final at in const [.62, .96, 1.3]) {
      step += ElevenEase.outCubic(ElevenEase.seg(t, at, at + .24)) / 3;
      effort += ElevenEase.hump(ElevenEase.seg(t, at - .1, at + .2));
    }
    final leave = ElevenEase.inCubic(
      ElevenEase.seg(t, 1.5, ElevenRoomMotion.push),
    );
    final card = Offset.lerp(
      push.from,
      ElevenRoomLayout.pushStart,
      ElevenEase.smooth(ElevenEase.seg(t, 0, .4)),
    )!.translate(0, -142 * step - _exit * leave);
    final sway = math.sin(step * math.pi);
    return _moment(
      card: card,
      tilt: -.06 * sway,
      reach: reach,
      foot: card.translate(math.sin(9 * t) * 1.5, _gap + _pushHeight),
      lean: .07 * sway,
      squash: (.16 * effort - .05) * reach,
      strain: effort.clamp(0, 1),
    );
  }

  static ElevenRoomPushMoment _hurried(ElevenRoomPush push, double t) {
    final reach = ElevenEase.seg(t, 0, .26);
    final card =
        Offset.lerp(
          push.from,
          ElevenRoomLayout.pushStart,
          ElevenEase.smooth(ElevenEase.seg(t, 0, .24)),
        )!.translate(
          0,
          -(142 + _exit) *
              ElevenEase.inCubic(
                ElevenEase.seg(t, .34, ElevenRoomMotion.autoPush),
              ),
        );
    return _moment(
      card: card,
      tilt: 0,
      reach: reach,
      foot: card.translate(math.sin(38 * t) * 1.5, _gap + _pushHeight),
      lean: 0,
      squash: .04 * reach,
      strain: reach * .8,
    );
  }

  static ElevenRoomPushMoment _moment({
    required Offset card,
    required double tilt,
    required double reach,
    required Offset foot,
    required double lean,
    required double squash,
    required double strain,
  }) {
    const home = ElevenRoomLayout.characterFoot;
    final height = ElevenEase.mix(
      ElevenRoomLayout.characterHeight,
      _pushHeight,
      ElevenEase.smooth(reach),
    );
    final at = Offset(
      ElevenEase.mix(home.dx, foot.dx, ElevenEase.smooth(reach)),
      ElevenEase.mix(home.dy, foot.dy, ElevenEase.inCubic(reach)),
    );
    final hop = ElevenEase.hump(reach) * 40;
    final hold = ElevenEase.smooth(ElevenEase.seg(reach, .45, 1));
    final body = at.translate(0, -hop - height * .4);
    return ElevenRoomPushMoment(
      card: card,
      tilt: tilt,
      lift: (.25 + .5 * ElevenEase.hump(reach)).clamp(0, 1),
      pose: ElevenCharacterPose(
        foot: at,
        height: height,
        hop: hop,
        act: ElevenCharacterAct.push,
        strain: strain,
        lean: lean,
        squash: squash,
        // 카드를 잡으러 가면서 뒤로 돌아, 미는 동안 등을 보인다.
        turn: ElevenEase.smooth(reach),
        hands: [
          for (final side in const [-1.0, 1.0])
            Offset.lerp(
              body.translate(side * height * .44, 0),
              card.translate(side * 16, 42),
              hold,
            )!,
        ],
      ),
    );
  }
}

/// 캐릭터와 미는 카드. 매 프레임 다시 그리는 유일한 층입니다.
class ElevenRoomActorPainter extends CustomPainter {
  ElevenRoomActorPainter({
    required this.show,
    required this.characterId,
    this.nervous = false,
  }) : super(repaint: Listenable.merge([show, CharacterTopArt.instance]));

  final ElevenRoomShow show;
  final String characterId;

  /// 남은 시간 10초: 떨면서 땀을 흘립니다.
  final bool nervous;

  @override
  void paint(Canvas canvas, Size size) {
    switch (show.actor) {
      case ElevenRoomActor.away:
        return;
      case ElevenRoomActor.pushing:
        final moment = ElevenRoomPushMoment.at(show.push!, show.time);
        // 카드를 먼저 그리고 그 위에 장갑이 얹힌다.
        ElevenTileArt.paint(
          canvas,
          center: moment.card,
          size: ElevenRoomLayout.tile,
          color: ElevenTileColor.of(show.push!.value),
          value: show.push!.value,
          rotation: moment.tilt,
          lift: moment.lift,
        );
        ElevenCharacterArt.paint(
          canvas,
          characterId,
          moment.pose,
          clock: show.clock,
        );
      case ElevenRoomActor.arriving:
        if (show.time < 0) return;
        final fall = ElevenEase.inCubic(ElevenEase.seg(show.time, 0, .4));
        final land = ElevenEase.hump(
          ElevenEase.seg(show.time, .4, ElevenRoomMotion.arrive),
        );
        _stand(
          canvas,
          hop: (1 - fall) * (ElevenRoomLayout.characterFoot.dy + 20),
          squash: .2 * land - .08 * (1 - fall),
        );
      case ElevenRoomActor.here:
        _stand(canvas);
    }
  }

  void _stand(Canvas canvas, {double hop = 0, double squash = 0}) =>
      ElevenCharacterArt.paint(
        canvas,
        characterId,
        ElevenCharacterPose(
          foot: ElevenRoomLayout.characterFoot,
          height: ElevenRoomLayout.characterHeight,
          hop: hop,
          squash: squash,
          act: nervous && hop == 0
              ? ElevenCharacterAct.nervous
              : ElevenCharacterAct.idle,
        ),
        clock: show.clock,
      );

  @override
  bool shouldRepaint(ElevenRoomActorPainter old) =>
      old.show != show ||
      old.characterId != characterId ||
      old.nervous != nervous;
}

enum ElevenRoomOutcome { win, lose, draw }

/// 끝난 화면의 수사 보드: 두 사진과 종이, 붉은 실, 도장, 빨간 동그라미, 왕관.
class ElevenRoomVerdictPainter extends CustomPainter {
  ElevenRoomVerdictPainter({
    required this.show,
    required this.outcome,
    required this.mine,
    required this.theirs,
    required this.mineName,
    required this.theirName,
    required this.stamp,
    required this.word,
  }) : super(repaint: show);

  final ElevenRoomShow show;
  final ElevenRoomOutcome outcome;
  final int mine;
  final int theirs;
  final String mineName;
  final String theirName;
  final String stamp;
  final String word;

  static Offset _mirror(Offset p) =>
      Offset(ElevenRoomLayout.size.width - p.dx, p.dy);

  @override
  void paint(Canvas canvas, Size size) {
    final t = show.endTime;
    if (t == null) return;
    const reveal = ElevenRoomMotion.endReveal - ElevenRoomMotion.endRollAt;
    final revealed = t >= reveal;
    final since = t - reveal;
    _pinned(canvas, t, 0, const Offset(216, 43), () {
      _photo(canvas, mine: true, t: t, revealed: revealed);
    });
    _pinned(canvas, t, .12, const Offset(628, 43), () {
      _photo(canvas, mine: false, t: t, revealed: revealed);
    });
    _pinned(canvas, t, .24, const Offset(422, 78), () {
      paintElevenRoomPaper(
        canvas,
        ElevenRoomLayout.verdictPaper,
        color: ElevenRoomColors.photoPaper,
      );
      if (!revealed) return;
      final color = switch (outcome) {
        ElevenRoomOutcome.win => ElevenDeskColors.stampRed,
        ElevenRoomOutcome.lose => ElevenRoomColors.photoInk,
        ElevenRoomOutcome.draw => ElevenRoomColors.drawStamp,
      };
      ElevenStampArt.paint(
        canvas,
        text: stamp,
        center: ElevenRoomLayout.verdictStamp,
        size: outcome == ElevenRoomOutcome.draw
            ? ElevenRoomLayout.verdictDrawStampSize
            : ElevenRoomLayout.verdictStampSize,
        color: color,
        rotation: -.14,
        press: ElevenEase.outCubic(ElevenEase.seg(since, 0, .18)),
      );
      ElevenInk.text(
        canvas,
        word,
        ElevenRoomLayout.verdictWord,
        ElevenNoirText.body(
          21,
          weight: FontWeight.w900,
          color: ElevenRoomColors.photoInk,
        ),
        maxWidth: 200,
        opacity: ElevenEase.seg(since, .2, .45),
      );
    });
    _thread(canvas, ElevenEase.seg(t, .3, .7));
    if (!revealed) return;
    final drawn = ElevenEase.smooth(ElevenEase.seg(since, .15, .6));
    if (outcome != ElevenRoomOutcome.lose) {
      _circle(canvas, ElevenRoomLayout.photoCircle, drawn);
    }
    if (outcome != ElevenRoomOutcome.win) {
      _circle(canvas, _mirror(ElevenRoomLayout.photoCircle), drawn);
    }
    if (outcome == ElevenRoomOutcome.win) {
      final drop = ElevenEase.seg(since, .3, .85);
      if (drop > 0) {
        paintElevenCrown(
          canvas,
          ElevenRoomLayout.crownFoot.translate(
            0,
            -(1 - ElevenEase.outBack(drop)) * 150,
          ),
          ElevenRoomLayout.crownWidth,
        );
      }
    }
  }

  void _circle(Canvas canvas, Offset center, double progress) =>
      paintElevenRedCircle(
        canvas,
        center,
        ElevenRoomLayout.photoCircleRadius,
        progress: progress,
        width: 3.4,
        rough: true,
      );

  /// 종이가 핀을 중심으로 흔들리며 붙는다.
  void _pinned(
    Canvas canvas,
    double t,
    double at,
    Offset pin,
    VoidCallback draw,
  ) {
    final k = ElevenEase.seg(t, at, at + .34);
    if (k <= 0) return;
    final scale = 1.25 - .25 * ElevenEase.outCubic(k);
    canvas
      ..save()
      ..translate(pin.dx, pin.dy - (1 - ElevenEase.outCubic(k)) * 30)
      ..rotate(math.sin(k * math.pi * 2) * (1 - k) * .09)
      ..scale(scale)
      ..translate(-pin.dx, -pin.dy);
    draw();
    canvas.restore();
  }

  void _photo(
    Canvas canvas, {
    required bool mine,
    required double t,
    required bool revealed,
  }) {
    List<Offset> side(List<Offset> points) =>
        mine ? points : [for (final p in points) _mirror(p)];
    Offset at(Offset p) => mine ? p : _mirror(p);
    paintElevenRoomPaper(
      canvas,
      side(ElevenRoomLayout.minePhoto),
      color: ElevenRoomColors.photoPaper,
    );
    final picture = _quad(side(ElevenRoomLayout.minePicture));
    canvas.drawPath(
      picture,
      Paint()
        ..color = mine
            ? ElevenRoomColors.photoInk
            : ElevenRoomColors.photoWhite,
    );
    if (!mine) {
      canvas.drawPath(
        picture,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..color = ElevenRoomColors.photoInk,
      );
    }
    final lost =
        revealed &&
        outcome == (mine ? ElevenRoomOutcome.lose : ElevenRoomOutcome.win);
    // 공개 전에는 실제 점수와 상관없는 숫자가 굴러간다.
    final shown = revealed
        ? (mine ? this.mine : theirs)
        : ((t * 22).floor() * 7 + (mine ? 3 : 0)) % 10;
    ElevenInk.text(
      canvas,
      '$shown',
      at(ElevenRoomLayout.photoNumber),
      ElevenNoirText.number(
        ElevenRoomLayout.photoNumberSize,
        height: 1,
        color: lost
            ? ElevenRoomColors.photoMuted
            : mine
            ? ElevenRoomColors.photoWhite
            : ElevenRoomColors.photoInk,
      ),
      rotation: mine ? -.05 : .05,
      maxWidth: 104,
    );
    ElevenInk.text(
      canvas,
      mine ? mineName : theirName,
      at(ElevenRoomLayout.photoName),
      ElevenNoirText.body(
        19,
        weight: FontWeight.w900,
        color: ElevenRoomColors.photoInk,
      ),
      rotation: mine ? -.05 : .05,
      maxWidth: 110,
    );
  }

  void _thread(Canvas canvas, double progress) {
    if (progress <= 0) return;
    const pins = ElevenRoomLayout.threadPins;
    final path = Path()
      ..moveTo(pins[0].dx, pins[0].dy)
      ..quadraticBezierTo(330, 77, pins[1].dx, pins[1].dy)
      ..quadraticBezierTo(514, 77, pins[2].dx, pins[2].dy);
    final metric = path.computeMetrics().first;
    final part = metric.extractPath(0, metric.length * progress);
    canvas
      ..drawPath(
        part.shift(const Offset(2, 3)),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4
          ..color = ElevenDeskColors.shadow.withValues(alpha: .22),
      )
      ..drawPath(
        part,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.6
          ..strokeCap = StrokeCap.round
          ..color = ElevenRoomColors.thread,
      );
    for (final (index, pin) in pins.indexed) {
      if (progress >= index * .5) {
        paintElevenRoomPin(canvas, pin, radius: 6.5);
      }
    }
  }

  @override
  bool shouldRepaint(ElevenRoomVerdictPainter old) =>
      old.show != show ||
      old.outcome != outcome ||
      old.mine != mine ||
      old.theirs != theirs ||
      old.stamp != stamp;
}
