// 휴대폰 캐릭터가 오고 밀고 가는 순서와 두 기기의 시간 맞춤.
import 'package:flutter_test/flutter_test.dart';
import 'package:game_eleven/phone/animations/room_painter.dart';
import 'package:game_eleven/phone/animations/room_show.dart';
import 'package:game_eleven/shared/models/tiles.dart';
import 'package:game_eleven/shared/noir/noir_motion.dart';
import 'package:game_eleven/shared/noir/noir_tokens.dart';
import 'package:game_eleven/tablet/animations/desk_show.dart';

void main() {
  const push = ElevenRoomPush(value: 7, from: Offset(700, 329));

  test('인트로는 정해진 시간 뒤 스스로 끝나고 한 번 알린다', () {
    final show = ElevenRoomShow()..startIntro();
    var turns = 0;
    show.changed.addListener(() => turns++);
    show.advance(ElevenIntroMotion.length - .1);
    expect(show.introducing && show.moving, isTrue);
    expect(turns, 0);
    show.advance(.2);
    expect(show.introducing || show.moving, isFalse);
    expect(turns, 1);
  });

  test('두 기기의 손전등은 같은 순간에 켜지고 꺼진다', () {
    for (var t = 0.0; t < ElevenIntroMotion.length; t += .01) {
      final desk = ElevenIntroMotion.torch(ElevenIntroMotion.deskTorch, t);
      final room = ElevenIntroMotion.torch(ElevenIntroMotion.roomTorch, t);
      expect(desk == null, room == null, reason: '$t초');
      if (t >= ElevenIntroMotion.lightsOn) expect(desk, isNull);
    }
    expect(ElevenIntroMotion.darkness(0), 0);
    expect(ElevenIntroMotion.darkness(1), ElevenIntroColors.darkness);
    expect(ElevenIntroMotion.darkness(ElevenIntroMotion.length), 0);
    // 들키는 순간 빛이 그 사람 자리를 비춘다.
    for (final (seat, at) in ElevenIntroMotion.caught.indexed) {
      final (center, radius) = ElevenIntroMotion.torch(
        ElevenIntroMotion.deskTorch,
        at + .1,
      )!;
      final foot = Offset(
        597 - (seat == 0 ? 1 : -1) * ElevenDeskLayout.introCaughtAt,
        seat == 0
            ? ElevenDeskLayout.seatFoot
            : ElevenDeskLayout.size.height - ElevenDeskLayout.seatFoot,
      );
      expect((center - foot).distance, lessThan(radius));
    }
  });

  test('기다렸다가 내려오고, 밀고 나면 휴대폰에 없다', () {
    final show = ElevenRoomShow()
      ..sync(here: true, arriveAfter: 2, animate: true);
    expect(show.actor, ElevenRoomActor.arriving);
    show.advance(1.9);
    expect(show.time, lessThan(0));
    show.advance(.11 + ElevenRoomMotion.arrive);
    expect(show.actor, ElevenRoomActor.here);
    show.startPush(push, animate: true);
    // 서버 응답이 오기 전에는 화면이 아직 '고르는 중'이지만 다시 나타나지 않는다.
    show.sync(here: true, animate: true);
    expect(show.pushing, isTrue);
    show.advance(ElevenRoomMotion.push);
    show.sync(here: true, animate: true);
    expect(show.actor, ElevenRoomActor.away);
    expect(show.moving, isFalse);
  });

  test('도착하기 전에도 바로 밀 수 있다', () {
    final show = ElevenRoomShow()
      ..sync(here: true, arriveAfter: 5, animate: true)
      ..advance(1)
      ..startPush(push, animate: true);
    expect(show.pushing, isTrue);
  });

  test('서버가 받지 않으면 돌아온다', () {
    final show = ElevenRoomShow()
      ..sync(here: true, animate: false)
      ..startPush(push, animate: true)
      ..advance(ElevenRoomMotion.push)
      ..cancelPush(animate: true);
    expect(show.actor, ElevenRoomActor.arriving);
    show.advance(ElevenRoomMotion.arrive);
    expect(show.actor, ElevenRoomActor.here);
  });

  test('응답이 먼저 와도 밀기는 끝까지 보여 준다', () {
    final show = ElevenRoomShow()
      ..sync(here: true, animate: false)
      ..startPush(push, animate: true)
      ..advance(.3)
      ..sync(here: false, animate: true);
    expect(show.pushing, isTrue);
  });

  test('동작 줄이기에서는 움직이지 않고 바로 최종 모습이다', () {
    final show = ElevenRoomShow()
      ..sync(here: true, arriveAfter: 5, animate: false);
    expect(show.actor, ElevenRoomActor.here);
    show.startPush(push, animate: false);
    expect(show.actor, ElevenRoomActor.away);
    show.startEnd(animate: false);
    expect(show.endRevealed && show.endFooter, isTrue);
    expect(show.moving, isFalse);
  });

  test('끝난 화면은 점수가 구른 뒤 승패, 그다음 기다림 안내가 나온다', () {
    final show = ElevenRoomShow()..startEnd(animate: true);
    var turns = 0;
    show.changed.addListener(() => turns++);
    show.advance(1);
    expect(show.endRevealed, isFalse);
    show.advance(.4);
    expect(show.endRevealed, isTrue);
    expect(show.endFooter, isFalse);
    show.advance(2);
    expect(show.endFooter, isTrue);
    expect(turns, 2);
  });

  for (final auto in [false, true]) {
    test('카드와 캐릭터가 화면 위로 완전히 나간다(시간 초과 $auto)', () {
      final item = ElevenRoomPush(value: 7, from: push.from, auto: auto);
      final start = ElevenRoomPushMoment.at(item, 0);
      expect(start.card, push.from);
      expect(start.pose.foot, ElevenRoomLayout.characterFoot);
      final end = ElevenRoomPushMoment.at(item, item.length);
      expect(end.card.dy, lessThan(-ElevenRoomLayout.tile.height / 2));
      expect(end.pose.foot.dy, lessThan(0));
    });

    test('카드를 잡으러 가면서 돌아서고 미는 동안 등을 보인다(시간 초과 $auto)', () {
      final item = ElevenRoomPush(value: 7, from: push.from, auto: auto);
      expect(ElevenRoomPushMoment.at(item, 0).pose.turn, 0);
      for (var t = .5; t <= item.length; t += .1) {
        expect(ElevenRoomPushMoment.at(item, t).pose.turn, 1, reason: '$t초');
      }
    });
  }

  test('캐릭터는 태블릿에서 다 나간 뒤에 휴대폰에 내려온다', () {
    double turnBeat({required bool auto}) => planElevenDeskBeats(
      const ElevenDeskState(
        mode: ElevenDeskMode.board,
        round: 2,
        away: 0,
        light: ElevenDeskLight.bottom,
      ),
      const ElevenDeskState(
        mode: ElevenDeskMode.board,
        round: 2,
        colors: [null, null],
        away: 1,
        light: ElevenDeskLight.top,
      ).copyWith(colors: [ElevenTileColor.black, null]),
      autoSeats: {if (auto) 0},
    )!.single.length;
    expect(
      ElevenRoomMotion.arriveAfterPush,
      closeTo(turnBeat(auto: false) - .1, .001),
    );
    expect(
      ElevenRoomMotion.arriveAfterAuto,
      closeTo(turnBeat(auto: true) - .1, .001),
    );
  });

  test('휴대폰은 태블릿이 공개한 뒤에만 결과를 말한다', () {
    expect(
      ElevenRoomMotion.drawResultAt,
      greaterThanOrEqualTo(
        ElevenDeskMotion.pickSettle + ElevenDeskMotion.revealFlipEnd,
      ),
    );
    expect(
      ElevenRoomMotion.endReveal,
      greaterThanOrEqualTo(
        ElevenDeskMotion.endHold + ElevenDeskMotion.endReveal,
      ),
    );
  });

  test('화면이 꺼진 사이 다음 차례가 왔으면 밀던 것을 접고 새로 온다', () {
    final show = ElevenRoomShow()
      ..sync(here: true, animate: false)
      ..startPush(push, animate: true)
      ..sync(here: false, animate: true)
      ..newTurn()
      ..sync(here: true, arriveAfter: 1, animate: true);
    expect(show.waiting, isTrue);
    expect(show.push, isNull);
    show.advance(1 + ElevenRoomMotion.arrive);
    expect(show.actor, ElevenRoomActor.here);
  });

  test('내려오기 시작할 때와 도착할 때를 한 번씩 알린다', () {
    final show = ElevenRoomShow()
      ..sync(here: true, arriveAfter: 1, animate: true);
    var turns = 0;
    show.changed.addListener(() => turns++);
    show.advance(.9);
    expect((turns, show.waiting, show.arriving), (0, true, true));
    show.advance(.2);
    expect((turns, show.waiting, show.arriving), (1, false, true));
    show.advance(ElevenRoomMotion.arrive);
    expect((turns, show.arriving), (2, false));
  });
}
