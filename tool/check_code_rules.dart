import 'dart:convert';
import 'dart:io';

import 'code_rules/code_rules.dart';

/// 코드 규칙을 검사합니다.
///
///     dart run tool/check_code_rules.dart            검사
///     dart run tool/check_code_rules.dart --tighten  줄어든 만큼 기준표도 줄이기
void main(List<String> arguments) {
  final root = Directory.current;
  final found = scan(root);
  final baseline = readBaseline(root);
  final failures = violations(found, baseline);
  if (failures.isNotEmpty) {
    stderr
      ..writeln('코드 규칙 위반 ${failures.length}건 (AGENTS.md 4절)')
      ..writeln(failures.join('\n'));
    exitCode = 1;
    return;
  }
  if (arguments.contains('--tighten')) {
    File('${root.path}/$baselinePath').writeAsStringSync(
      '${const JsonEncoder.withIndent('  ').convert(tightened(found, baseline))}\n',
    );
  }
  stdout.writeln('코드 규칙 위반 없음');
}
