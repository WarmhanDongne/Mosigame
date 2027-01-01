import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../tool/code_rules/code_rules.dart';

/// 새 코드가 값을 직접 적거나 정해진 구조를 벗어나지 않는지 봅니다.
/// 규칙과 고치는 방법은 AGENTS.md 4절에 있습니다.
void main() {
  test('저장소가 코드 규칙을 지킨다', () {
    final root = Directory.current;
    expect(violations(scan(root), readBaseline(root)), isEmpty);
  });

  const screen = 'lib/platform/home/widgets/new_card.dart';

  List<String> check(String path, String source) =>
      violations({path: countRules(path, source)}, const {});

  test('새 화면에 색·글자 크기·모서리·시간을 직접 적으면 실패한다', () {
    for (final source in [
      'color: const Color(0xFF123456),',
      'color: Colors.red,',
      'style: TextStyle(fontSize: 17),',
      'borderRadius: BorderRadius.circular(12),',
      'duration: const Duration(milliseconds: 300),',
    ]) {
      expect(check(screen, source), hasLength(1), reason: source);
    }
    expect(check(screen, 'color: Colors.transparent, // Color(0xFF)'), isEmpty);
  });

  test('이름을 붙인 값과 토큰 파일은 허용한다', () {
    expect(check(screen, 'const _shade = Color(0xCC080418);'), isEmpty);
    expect(
      check('packages/game_new/lib/game_theme.dart', 'a: Color(0xFF123456),'),
      isEmpty,
    );
  });

  test('화면에서 서버를 직접 부르면 실패한다', () {
    const source = "FirebaseBackend.functions.httpsCallable('x')";
    expect(check(screen, source), hasLength(1));
    expect(check('lib/platform/home/services/a.dart', source), isEmpty);
  });

  test('서버 파일에 지역·시간·로그인 검사를 다시 적으면 실패한다', () {
    const path = 'functions/src/new-game/callables.ts';
    for (final source in [
      'onCall({region: "asia-northeast3"}, run);',
      'const TURN_MS = 30000;',
      'const DAY = 24 * 60 * 60 * 1000;',
      'throw new HttpsError("unauthenticated", "x");',
    ]) {
      expect(check(path, source), hasLength(1), reason: source);
    }
    expect(check(path, 'const TURN_MS = 30 * SECOND_MS;'), isEmpty);
  });

  test('기준표는 줄어들기만 한다', () {
    final result = tightened(
      {
        'a.dart': {'color': 5},
        'new.dart': {'color': 3},
      },
      {
        'a.dart': {'color': 2},
        'gone.dart': {'color': 9},
      },
    );
    expect(result, {
      'a.dart': {'color': 2},
    });
  });
}
