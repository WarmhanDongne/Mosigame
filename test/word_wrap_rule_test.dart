import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// 화면의 글은 모두 [MosiText]로 써야 합니다. `Text`를 그대로 쓰면 작은 기기에서
/// "있 / 어요"처럼 단어 중간이 끊깁니다(docs/design/KOREAN_LINE_BREAK.md).
void main() {
  test('화면 코드는 Text 대신 MosiText를 쓴다', () {
    final raw = RegExp(r'(?<![\w.$])Text(\.rich)?\(');
    const allowed = <String>{
      'packages/game_kit/lib/mosi_ui/mosi_text.dart',
      // 폭을 재어 줄을 먼저 나눈 글은 그대로 그립니다.
      'packages/game_kit/lib/mosi_ui/mosi_balanced_text.dart',
    };
    final roots = <Directory>[
      Directory('lib'),
      for (final package in Directory('packages').listSync())
        if (Directory('${package.path}/lib').existsSync())
          Directory('${package.path}/lib'),
    ];
    final found = <String>[];
    for (final root in roots) {
      for (final file in root.listSync(recursive: true).whereType<File>()) {
        final path = file.path.replaceAll(r'\', '/');
        if (!path.endsWith('.dart') ||
            path.contains('/preview/') ||
            path.contains('/generated/') ||
            allowed.contains(path)) {
          continue;
        }
        for (final (index, line) in file.readAsLinesSync().indexed) {
          if (line.trimLeft().startsWith('//')) continue;
          if (raw.hasMatch(line)) found.add('$path:${index + 1}');
        }
      }
    }
    expect(found, isEmpty, reason: 'MosiText로 바꿔 주세요');
  });
}
