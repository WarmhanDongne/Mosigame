// 한 게임이 튜토리얼을 둘(요약·첫 플레이) 둘 때 휴대폰 게이트가 세션 키로
// 알맞은 튜토리얼을 고르는지 확인합니다.
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/tutorial/game_tutorial.dart';

class _Tutorial extends GameTutorial {
  const _Tutorial(this.gameId, [this._progressId]);

  @override
  final String gameId;
  final String? _progressId;

  @override
  String get progressId => _progressId ?? super.progressId;

  @override
  int get stepCount => 2;

  @override
  String get title => gameId;

  @override
  bool isInfo(int step, int phase) => true;

  @override
  Widget buildTablet(BuildContext context, TutorialTabletView view) =>
      const SizedBox();

  @override
  Widget buildPhone(BuildContext context, TutorialPhoneView view) =>
      const SizedBox();
}

void main() {
  const quick = _Tutorial('eleven');
  const firstPlay = _Tutorial('eleven', 'eleven_first_play');

  test('진행 키 기본값은 게임 id와 같다(기존 게임 동작 유지)', () {
    expect(const _Tutorial('liars_poker').progressId, 'liars_poker');
    expect(firstPlay.gameId, 'eleven');
    expect(firstPlay.progressId, 'eleven_first_play');
  });

  test('기본 튜토리얼이 먼저이고 같은 키는 한 번만 넣는다', () {
    expect(gateTutorials(firstPlay, [quick]), [firstPlay, quick]);
    expect(gateTutorials(quick, [quick]), [quick]);
    expect(gateTutorials(quick, const []), [quick]);
  });

  test('세션 키에 맞는 튜토리얼을 고른다', () {
    final tutorials = gateTutorials(firstPlay, [quick]);
    expect(tutorialForSession(tutorials, 'eleven_first_play'), firstPlay);
    expect(tutorialForSession(tutorials, 'eleven'), quick);
    expect(tutorialForSession(tutorials, 'final_call'), isNull);
    expect(tutorialForSession(tutorials, null), isNull);
  });

  test('진행자 없이 진행 중으로 남은 세션만 정리 대상이다', () {
    TutorialSession session({String? result}) => TutorialSession(
      id: 's',
      gameId: 'eleven',
      round: 0,
      step: 6,
      phase: 0,
      ended: false,
      result: result,
      players: const ['a', 'b'],
    );
    expect(isStaleRoomTutorial(session(), hosting: false), isTrue);
    // 이 태블릿이 지금 열고 있는 튜토리얼은 닫지 않습니다.
    expect(isStaleRoomTutorial(session(), hosting: true), isFalse);
    // 이미 끝난 세션(start·done)과 세션 없음은 그대로 둡니다.
    expect(
      isStaleRoomTutorial(session(result: 'done'), hosting: false),
      isFalse,
    );
    expect(
      isStaleRoomTutorial(session(result: 'start'), hosting: false),
      isFalse,
    );
    expect(isStaleRoomTutorial(null, hosting: false), isFalse);
  });
}
