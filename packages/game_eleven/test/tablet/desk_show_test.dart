import 'package:flutter_test/flutter_test.dart';
import 'package:game_eleven/shared/models/tiles.dart';
import 'package:game_eleven/shared/noir/noir_motion.dart';
import 'package:game_eleven/tablet/animations/desk_painter.dart';
import 'package:game_eleven/tablet/animations/desk_show.dart';

import 'desk_script.dart';

void main() {
  late ElevenDeskShow show;
  setUp(() => show = ElevenDeskShow());
  tearDown(() => show.dispose());

  List<ElevenDeskBeatKind> drain() {
    final kinds = <ElevenDeskBeatKind>[];
    while (show.playing) {
      if (kinds.isEmpty || show.beatTime == 0) kinds.add(show.beat!.kind);
      show.advance(show.beat!.length - show.beatTime);
    }
    return kinds;
  }

  test('막 시작한 판만 인트로와 카드 깔기를 보여 주고, 진행 중인 판은 바로 그린다', () {
    show.sync(deskGame(phase: 'drawPick', picker: 'a'), animate: true);
    expect(
      show.remaining,
      ElevenDeskMotion.time(ElevenIntroMotion.length + ElevenDeskMotion.deal),
    );
    expect(drain(), [ElevenDeskBeatKind.intro, ElevenDeskBeatKind.deal]);

    final joined = ElevenDeskShow()
      ..sync(
        deskGame(phase: 'secondSubmit', round: 3, history: 2, colorA: 'black'),
        animate: true,
      );
    addTearDown(joined.dispose);
    expect(joined.playing, isFalse);
    expect(joined.state!.away, 1);
    expect(joined.state!.light, ElevenDeskLight.top);
  });

  test('인트로는 불이 켜질 때까지 어둡고, 다시 하기에서도 처음부터 튼다', () {
    show
      ..sync(deskGame(phase: 'drawPick', picker: 'a'), animate: true)
      ..advance(ElevenIntroMotion.lightsOn - .01);
    expect(show.dark, isTrue);
    show.advance(.02);
    expect(show.dark, isFalse);
    expect(show.beat!.kind, ElevenDeskBeatKind.intro);

    // 같은 판의 상태가 다시 와도 처음으로 돌아가지 않는다.
    final at = show.beatTime;
    show.sync(deskGame(phase: 'drawPick', picker: 'a'), animate: true);
    expect(show.beatTime, at);

    show
      ..advance(10)
      ..sync(
        deskGame(phase: 'drawPick', picker: 'b', startedAt: 2000),
        animate: true,
      );
    expect(show.dark, isTrue);
  });

  test('인트로가 도는 사이 뽑은 것이 오면 인트로를 접고 카드부터 펼친다', () {
    show
      ..sync(deskGame(phase: 'drawPick', picker: 'a'), animate: true)
      ..advance(1)
      ..sync(
        deskGame(phase: 'drawPick', picks: {'a': 3}, picker: 'b'),
        animate: true,
      );
    expect(show.beatTime, 0);
    expect(drain(), [ElevenDeskBeatKind.deal, ElevenDeskBeatKind.pick]);
  });

  test('동작 줄이기에서는 인트로가 없고, 도중에 켜면 바로 끝난다', () {
    show.sync(deskGame(phase: 'drawPick', picker: 'a'), animate: false);
    expect(show.playing, isFalse);
    final running = ElevenDeskShow()
      ..sync(deskGame(phase: 'drawPick', picker: 'a'), animate: true)
      ..advance(1)
      ..finish();
    addTearDown(running.dispose);
    expect(running.playing, isFalse);
    expect(running.dark, isFalse);
  });

  test('뽑기: 첫 사람 → 둘째 사람 → 공개. 공개 전에는 숫자가 없다', () {
    show
      ..sync(deskGame(phase: 'drawPick', picker: 'a'), animate: false)
      ..sync(
        deskGame(phase: 'drawPick', picks: {'a': 0}, picker: 'b'),
        animate: true,
      );
    expect(show.beat!.kind, ElevenDeskBeatKind.pick);
    expect(show.beat!.seat, 0);
    expect(show.beat!.after.light, ElevenDeskLight.top);
    expect(show.beat!.after.values, [null, null]);

    // 둘째 사람 뽑기와 공개는 서버에서 한 번에 온다.
    show.sync(
      deskGame(
        phase: 'drawReveal',
        picks: {'a': 0, 'b': 10},
        revealed: {'a': 7, 'b': 11},
        drawWinner: 'b',
      ),
      animate: true,
    );
    expect(drain(), [
      ElevenDeskBeatKind.pick,
      ElevenDeskBeatKind.pick,
      ElevenDeskBeatKind.reveal,
    ]);
    expect(show.state!.values, [7, 11]);
    expect(show.state!.light, ElevenDeskLight.top);
  });

  test('후공이 바로 내도 선공 밀기 → 후공 밀기 → 부딪치기 순서로 모두 보여 준다', () {
    show
      ..sync(
        deskGame(phase: 'firstSubmit', round: 5, history: 4),
        animate: false,
      )
      ..sync(
        deskGame(phase: 'secondSubmit', round: 5, history: 4, colorA: 'black'),
        animate: true,
      )
      ..advance(1)
      ..sync(
        deskGame(
          phase: 'roundResult',
          round: 5,
          history: 5,
          colorA: 'black',
          colorB: 'white',
          resultWinner: 'b',
          auto: {'b'},
        ),
        animate: true,
      );
    // 결과 기록이 먼저 와도 두 번째 카드가 부딪칠 때까지 승패를 드러내지 않는다.
    expect(show.state!.resultShown, isFalse);
    expect(show.state!.colors, [null, null]);
    show.advance(show.beat!.length - show.beatTime);
    expect(show.beat!.kind, ElevenDeskBeatKind.push);
    expect(show.beat!.seat, 1);
    expect(show.beat!.auto, isTrue);
    expect(show.state!.resultShown, isFalse);
    expect(show.state!.colors, [ElevenTileColor.black, null]);
    show.advance(show.beat!.length);
    expect(show.beat!.kind, ElevenDeskBeatKind.bump);
    expect(show.state!.resultShown, isFalse);
    show.advance(show.beat!.length);
    expect(show.playing, isFalse);
    expect(show.state!.resultShown, isTrue);
    expect(show.state!.resultSeat, 1);
    expect(show.state!.light, ElevenDeskLight.none);
    expect(show.state!.away, isNull);
  });

  test('남은 시간은 줄 선 장면의 합이고, 흘린 만큼 준다', () {
    show
      ..sync(deskGame(phase: 'secondSubmit', colorA: 'black'), animate: false)
      ..sync(
        deskGame(
          phase: 'roundResult',
          history: 1,
          colorA: 'black',
          colorB: 'white',
          resultWinner: 'a',
        ),
        animate: true,
      );
    final total = show.beat!.length + ElevenDeskMotion.bump;
    expect(show.remaining, ElevenDeskMotion.time(total));
    show.advance(1.5);
    expect(show.remaining, ElevenDeskMotion.time(total - 1.5));
    show.advance(100);
    expect(show.remaining, Duration.zero);
  });

  test('다음 라운드와 종료로 이어진다. 이긴 쪽만 밝고 무승부는 양쪽이 밝다', () {
    final result = deskGame(
      phase: 'roundResult',
      round: 11,
      history: 11,
      colorA: 'black',
      colorB: 'white',
      resultWinner: 'a',
    );
    show
      ..sync(result, animate: false)
      ..sync(
        deskGame(
          phase: 'finished',
          round: 11,
          history: 11,
          scores: {'a': 6, 'b': 4},
          winner: 'a',
          early: true,
        ),
        animate: true,
      );
    expect(show.beat!.kind, ElevenDeskBeatKind.end);
    expect(show.beat!.after.light, ElevenDeskLight.bottom);
    expect(show.beat!.after.earlyEnd, isTrue);
    expect(
      elevenDeskStateOf(
        deskGame(phase: 'finished', round: 11, scores: {'a': 5, 'b': 5}),
      )!.light,
      ElevenDeskLight.both,
    );

    final next = ElevenDeskShow()
      ..sync(
        deskGame(
          phase: 'roundResult',
          round: 3,
          history: 3,
          colorA: 'black',
          colorB: 'white',
          resultWinner: 'b',
        ),
        animate: false,
      )
      ..sync(
        deskGame(phase: 'firstSubmit', round: 4, history: 3, first: 'b'),
        animate: true,
      );
    addTearDown(next.dispose);
    expect(next.beat!.kind, ElevenDeskBeatKind.nextRound);
    expect(next.beat!.after.light, ElevenDeskLight.top);
    expect(next.beat!.after.away, 1);
  });

  test('종료 연출 중에 다른 갱신이 와도 끊기지 않는다', () {
    final end = deskGame(phase: 'finished', round: 11, winner: 'a');
    show
      ..sync(
        deskGame(phase: 'roundResult', round: 11, resultWinner: 'a'),
        animate: false,
      )
      ..sync(end, animate: true)
      ..advance(.5)
      ..sync(end.copyWith(commandInFlight: true), animate: true);
    expect(show.beat?.kind, ElevenDeskBeatKind.end);
  });

  test('이어 붙일 수 없는 변화와 새 판은 남은 장면을 버리고 맞춘다', () {
    show
      ..sync(
        deskGame(phase: 'firstSubmit', round: 2, history: 1),
        animate: false,
      )
      ..sync(
        deskGame(phase: 'secondSubmit', round: 2, history: 1, colorA: 'white'),
        animate: true,
      )
      ..sync(
        deskGame(phase: 'firstSubmit', round: 5, history: 4),
        animate: true,
      );
    expect(show.playing, isFalse);
    expect(show.state!.round, 5);

    show.sync(
      deskGame(phase: 'drawPick', picker: 'a', startedAt: 2000),
      animate: true,
    );
    expect(show.beat!.kind, ElevenDeskBeatKind.intro);
    show.finish();
    expect(show.playing, isFalse);
  });

  test('같은 상태를 다시 받아도 장면을 되풀이하지 않는다', () {
    final pushed = deskGame(phase: 'secondSubmit', colorA: 'black');
    show
      ..sync(deskGame(phase: 'firstSubmit'), animate: false)
      ..sync(pushed, animate: true)
      ..sync(pushed, animate: true);
    final length = show.beat!.length;
    show.advance(length);
    expect(show.playing, isFalse);
  });

  test('카드가 놓이고 뒤집히고 도장이 찍히는 순간을 한 번씩 알린다', () {
    final cues = <ElevenDeskCue>[];
    show
      ..onCue = cues.add
      ..sync(deskGame(phase: 'secondSubmit', colorA: 'black'), animate: false)
      ..sync(
        deskGame(
          phase: 'roundResult',
          history: 1,
          colorA: 'black',
          colorB: 'black',
          tie: true,
        ),
        animate: true,
      );
    while (show.playing) {
      show.advance(1 / 60);
    }
    expect(cues, [
      ElevenDeskCue.place,
      ElevenDeskCue.place,
      ElevenDeskCue.stamp,
    ]);
  });

  test('11칸이 겹치지 않고 화면 안에 한 줄로 선다', () {
    for (var round = 1; round <= elevenMaxRounds; round++) {
      final xs = [
        for (var c = 1; c <= elevenMaxRounds; c++)
          elevenColumnX(c, round.toDouble()),
      ];
      expect(xs.first, greaterThan(44));
      expect(xs.last, lessThan(1194 - 44));
      for (var i = 1; i < xs.length; i++) {
        expect(xs[i] - xs[i - 1], greaterThanOrEqualTo(93.9));
      }
    }
  });

  test('마지막으로 낸 사람은 자리로 돌아가지 않고 카드 옆에서 부딪치기를 기다린다', () {
    final open = deskGame(phase: 'firstSubmit', round: 5, history: 4);
    final one = deskGame(
      phase: 'secondSubmit',
      round: 5,
      history: 4,
      colorA: 'black',
    );
    final both = deskGame(
      phase: 'secondSubmit',
      round: 5,
      history: 4,
      colorA: 'black',
      colorB: 'white',
    );
    final result = deskGame(
      phase: 'roundResult',
      round: 5,
      history: 5,
      colorA: 'black',
      colorB: 'white',
      resultWinner: 'a',
    );
    show
      ..sync(open, animate: false)
      ..sync(one, animate: true);
    drain();
    expect(show.state!.standing, isNull, reason: '선공은 자리로 돌아간다');

    // 결과가 카드와 함께 와도, 카드보다 늦게 와도 같다.
    for (final late in [false, true]) {
      show.sync(one, animate: false);
      if (late) {
        show.sync(both, animate: true);
        expect(drain(), [ElevenDeskBeatKind.push]);
        expect(show.state!.standing, 1);
      }
      show.sync(result, animate: true);
      if (!late) show.advance(show.beat!.length);
      expect(show.beat!.kind, ElevenDeskBeatKind.bump);
      expect(show.state!.standing, 1);
      drain();
      expect(show.state!.standing, isNull, reason: '부딪친 뒤에는 자리로 돌아간다');
    }
  });
}
