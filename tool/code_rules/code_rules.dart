// 저장소의 코드 규칙을 자동으로 검사합니다(AGENTS.md 4절).
//
// 규칙은 두 가지입니다.
// - 금지: 한 번이라도 나오면 실패합니다.
// - 더 늘리지 않기: 예전 코드에 남은 수를 기준표에 적어 두고, 파일마다 그보다
//   많아지면 실패합니다. 새 파일의 기준은 0입니다.

import 'dart:convert';
import 'dart:io';

/// 예전 코드에 남아 있는 수를 적은 기준표입니다.
const String baselinePath = 'tool/code_rules/baseline.json';

final class CodeRule {
  const CodeRule(
    this.id,
    this.pattern,
    this.fix, {
    required this.appliesTo,
    this.ratchet = false,
  });

  final String id;
  final String pattern;

  /// 어겼을 때 대신 할 일입니다.
  final String fix;
  final bool Function(String path) appliesTo;

  /// true면 기준표에 적힌 수까지는 허용합니다.
  final bool ratchet;
}

bool _isDart(String path) => path.endsWith('.dart');
bool _isServer(String path) =>
    path.startsWith('functions/src/') && path.endsWith('.ts');

/// 디자인 값을 모아 두는 파일입니다. 값은 여기에 이름을 붙여 둡니다.
bool isDesignSource(String path) {
  final name = path.split('/').last;
  return path.startsWith('lib/platform/theme/') ||
      path.startsWith('packages/game_kit/lib/core/theme/') ||
      name == 'theme.dart' ||
      RegExp(
        r'(_theme|_tokens|_timing|_spec|_motion|_style|_modal|mosi_design|mosi_transitions|^timing)\.dart$',
      ).hasMatch(name);
}

/// 테마를 따라 바뀌지 않는 고정 그림입니다.
bool isFixedArt(String path) =>
    path.contains('/mosi_ui/mosi_game_art') ||
    path.endsWith('_art.dart') ||
    path.endsWith('/cracked_logo.dart');

/// 사용자에게 보이지 않는 개발용 화면입니다.
bool _isDevOnly(String path) => path.contains('/core/diagnostics/');

bool _isScreenCode(String path) =>
    _isDart(path) &&
    !isDesignSource(path) &&
    !isFixedArt(path) &&
    !_isDevOnly(path);

/// 그리기만 하는 폴더입니다. 서버를 직접 부르지 않습니다.
bool _isDrawing(String path) =>
    _isDart(path) &&
    (RegExp(r'/(widgets|screens|animations|parts)/').hasMatch(path) ||
        path.endsWith('_prototype.dart'));

final List<CodeRule> codeRules = <CodeRule>[
  // 앱·게임 화면
  const CodeRule(
    'color',
    r'(?<!\w)Color\(0x|(?<!\w)Color\.from(ARGB|RGBO)\(|(?<!\w)Colors\.(?!transparent\b)\w+',
    '앱은 context.platformColors나 lib/platform/theme, 게임은 game_theme.dart의 이름을 씁니다.',
    appliesTo: _isScreenCode,
    ratchet: true,
  ),
  const CodeRule(
    'font-size',
    r'fontSize:\s*\d',
    'MosiTypography나 그 화면의 토큰 파일에 이름을 붙여 씁니다.',
    appliesTo: _isScreenCode,
    ratchet: true,
  ),
  const CodeRule(
    'radius',
    r'Radius\.circular\(\s*\d',
    'MosiUiStyle이나 그 화면의 토큰 파일에 이름을 붙여 씁니다.',
    appliesTo: _isScreenCode,
    ratchet: true,
  ),
  const CodeRule(
    'duration',
    r'(?<!\w)Duration\(\s*(milli)?seconds:\s*\d',
    'MosiMotion·LobbyMotion·게임의 시간 파일, 서버 대기는 FirebaseBackend.requestTimeout을 씁니다.',
    appliesTo: _isScreenCode,
    ratchet: true,
  ),
  const CodeRule(
    'server-call-in-ui',
    r'httpsCallable\(|FirebaseDatabase\.|FirebaseFirestore\.|FirebaseFunctions\.|FirebaseBackend\.(database|firestore|functions)\b',
    '서버 호출과 구독은 services/, 상태는 providers/로 옮깁니다.',
    appliesTo: _isDrawing,
  ),
  const CodeRule(
    'snack-bar',
    r'(?<!\w)SnackBar\(',
    'mosi_ui/mosi_alert.dart의 알림을 씁니다.',
    appliesTo: _isDart,
  ),
  const CodeRule(
    'other-state-library',
    r"package:(flutter_bloc|bloc|get|mobx|flutter_mobx|redux)/",
    '앱은 ChangeNotifier, 게임은 Riverpod을 씁니다.',
    appliesTo: _isDart,
  ),
  const CodeRule(
    'function-region',
    r"'asia-(northeast3|southeast1)'",
    'FirebaseBackend의 지역 이름을 씁니다.',
    appliesTo: _isAppOutsideFirebase,
  ),

  // 서버
  CodeRule(
    'server-region',
    r'"asia-[a-z]+\d"',
    'common/regions.ts의 FUNCTIONS_REGION·DATABASE_REGION을 씁니다.',
    appliesTo: (path) =>
        _isServer(path) && path != 'functions/src/common/regions.ts',
  ),
  CodeRule(
    'server-time',
    r'\b60\s*\*\s*1000\b|\b3_?600_?000\b|\b86_?400_?000\b|_MS\s*=\s*\d{4,}\b|\bnow\s*[+-]\s*\d{4,}\b',
    'common/time.ts의 SECOND_MS·MINUTE_MS·HOUR_MS·DAY_MS로 적습니다.',
    appliesTo: (path) =>
        _isServer(path) && path != 'functions/src/common/time.ts',
  ),
  CodeRule(
    'server-request-check',
    r'"unauthenticated"|ABCDEFGHJKLMNPQRSTUVWXYZ|function (requireUid|parseRoomCode|parseCommandId)\b',
    'common/request-checks.ts의 requireUid·parseRoomCode·parseCommandId를 씁니다.',
    appliesTo: (path) =>
        _isServer(path) && path != 'functions/src/common/request-checks.ts',
  ),
];

bool _isAppOutsideFirebase(String path) =>
    _isDart(path) && !path.startsWith('packages/game_kit/lib/firebase/');

/// 주석을 지웁니다. 주소의 `//`는 남깁니다.
String stripComments(String source) => source
    .replaceAll(RegExp(r'/\*[\s\S]*?\*/'), '')
    .replaceAll(RegExp(r'(?<!:)//.*'), '');

/// 이름을 붙여 둔 값입니다. 파일 안에서도 이름으로 부르면 하드코딩이 아닙니다.
///
/// `const _shade = Color(0x...);`, `static const enter = Duration(...);`
final RegExp _namedValue = RegExp(
  r'^\s*(static )?const (Color |Duration |double )?\w+ =\s*(const )?'
  r'(Color|Duration|Radius\.circular)\([^()]*\);',
  multiLine: true,
);

Map<String, int> countRules(String path, String source) {
  final code = stripComments(source).replaceAll(_namedValue, '');
  return <String, int>{
    for (final rule in codeRules)
      if (rule.appliesTo(path))
        if (RegExp(rule.pattern).allMatches(code).length case final count
            when count > 0)
          rule.id: count,
  };
}

/// 검사할 파일을 모읍니다. 생성 파일·미리보기·복사용 틀은 뺍니다.
Iterable<String> sourcePaths(Directory root) sync* {
  final roots = <Directory>[
    Directory('${root.path}/lib'),
    Directory('${root.path}/functions/src'),
    for (final package in Directory('${root.path}/packages').listSync())
      if (package is Directory) Directory('${package.path}/lib'),
  ];
  for (final directory in roots.where((item) => item.existsSync())) {
    for (final file in directory.listSync(recursive: true).whereType<File>()) {
      final path = file.path
          .substring(root.path.length + 1)
          .replaceAll(r'\', '/');
      if (RegExp(
        r'/(gen|generated|preview)/|^packages/game_template/',
      ).hasMatch(path)) {
        continue;
      }
      if (path.endsWith('.dart') || path.endsWith('.ts')) yield path;
    }
  }
}

typedef RuleCounts = Map<String, Map<String, int>>;

RuleCounts scan(Directory root) {
  final paths = sourcePaths(root).toList()..sort();
  return <String, Map<String, int>>{
    for (final path in paths)
      if (countRules(path, File('${root.path}/$path').readAsStringSync())
          case final counts when counts.isNotEmpty)
        path: counts,
  };
}

RuleCounts readBaseline(Directory root) {
  final json =
      jsonDecode(File('${root.path}/$baselinePath').readAsStringSync())
          as Map<String, dynamic>;
  return json.map(
    (path, counts) => MapEntry(path, Map<String, int>.from(counts as Map)),
  );
}

/// 어긴 곳을 사람이 읽을 문장으로 돌려줍니다.
List<String> violations(RuleCounts found, RuleCounts baseline) {
  final result = <String>[];
  for (final MapEntry(key: path, value: counts) in found.entries) {
    for (final rule in codeRules) {
      final count = counts[rule.id] ?? 0;
      final limit = (baseline[path] ?? const <String, int>{})[rule.id] ?? 0;
      final allowed = rule.ratchet ? limit : 0;
      if (count > allowed) {
        result.add('$path: ${rule.id} $count개(허용 $allowed개). ${rule.fix}');
      }
    }
  }
  return result;
}

/// 기준표를 줄입니다. 이미 있던 파일의 수는 늘리지 않습니다.
RuleCounts tightened(RuleCounts found, RuleCounts baseline) {
  final result = <String, Map<String, int>>{};
  for (final MapEntry(key: path, value: limits) in baseline.entries) {
    final counts = <String, int>{
      for (final MapEntry(key: id, value: limit) in limits.entries)
        if (found[path]?[id] case final count?)
          id: count < limit ? count : limit,
    };
    if (counts.isNotEmpty) result[path] = counts;
  }
  return result;
}
