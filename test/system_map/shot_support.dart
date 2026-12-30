// 시스템 맵(docs/engineering/MOSIGAME_SYSTEM_MAP.html) 화면 캡처용 공용 도구입니다.
// 게임별 *_shots_test.dart가 실제 게임 보드를 fixture 상태로 띄운 뒤 이 도구로 PNG를 저장합니다.
// 실행·점검 절차는 tool/system_map_shots/README.md를 따릅니다.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// run.sh가 WebP로 바꿔 docs/engineering/screenshots/system-map/에 옮깁니다.
const systemMapShotDir = 'build/system_map_shots';

/// `SYSTEM_MAP_SCAN=1`이면 단계마다 일정 간격 프레임을 이 폴더에 저장합니다.
/// 캡처 시점(각 테스트의 `_tabletAt`·`_phoneAt`)을 고를 때만 씁니다.
const systemMapScanDir = 'build/system_map_scan';
bool get systemMapScanEnabled => Platform.environment['SYSTEM_MAP_SCAN'] == '1';
const systemMapScanEvery = Duration(milliseconds: 200);

/// 시스템 맵 기준 기기 크기입니다(점검 스크립트 check.py와 같은 값).
const systemMapTablet = Size(1194, 834);
const systemMapPhoneLandscape = Size(844, 390);
const systemMapPhonePortrait = Size(390, 844);

/// 새 우승 화면은 전환이 끝난 뒤에도 햇살·색종이·캐릭터가 계속 움직입니다.
/// 0.4초 사이 평소 21~30%가 바뀌고 전환 중에는 41~74%가 바뀌어, 그 사이 값으로
/// 전환 도중 프레임만 걸러 냅니다.
const systemMapWinnerMaxMotion = 0.35;

final systemMapShotKey = GlobalKey();

/// 기기 크기·안전 영역을 맞춥니다. 캡처는 1배율(논리 픽셀 = 이미지 픽셀)입니다.
void applySystemMapDevice(
  WidgetTester tester,
  Size size, {
  EdgeInsets padding = EdgeInsets.zero,
}) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  tester.view.padding = FakeViewPadding(
    left: padding.left,
    top: padding.top,
    right: padding.right,
    bottom: padding.bottom,
  );
  tester.view.viewPadding = tester.view.padding;
  addTearDown(tester.view.reset);
}

/// 앱 글꼴(FontManifest)과 머티리얼 아이콘 글꼴을 읽습니다.
/// 테스트 기본 글꼴(Ahem)로 찍히면 글자가 네모로 나오기 때문입니다.
Future<void> loadSystemMapFonts(WidgetTester tester) =>
    tester.runAsync(() async {
      final manifest =
          json.decode(await rootBundle.loadString('FontManifest.json')) as List;
      for (final entry in manifest.cast<Map<String, dynamic>>()) {
        final loader = FontLoader(entry['family'] as String);
        for (final font
            in (entry['fonts'] as List).cast<Map<String, dynamic>>()) {
          loader.addFont(rootBundle.load(font['asset'] as String));
        }
        await loader.load();
      }
      final root = Platform.environment['FLUTTER_ROOT'];
      if (root != null) {
        await _loadFileFont('MaterialIcons', [
          '$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
        ]);
      }
      await _loadDeviceSystemFonts();
    });

/// 일부 게임 문구는 앱에 포함하지 않은 기기 시스템 글꼴(Georgia 등)을 씁니다.
/// 테스트에는 시스템 글꼴이 없어 □로 찍히므로, macOS에 있는 같은 글꼴 파일을 읽습니다.
/// 한글처럼 그 글꼴에 없는 글자는 기기가 시스템 한글 글꼴로 대체하므로,
/// 'serif' 대체 글꼴을 앱 기본 한글 글꼴(IBM Plex Sans KR)로 근사합니다.
Future<void> _loadDeviceSystemFonts() async {
  const dir = '/System/Library/Fonts/Supplemental';
  await _loadFileFont('Georgia', ['$dir/Georgia.ttf', '$dir/Georgia Bold.ttf']);
  await _loadFileFont('Times New Roman', [
    '$dir/Times New Roman.ttf',
    '$dir/Times New Roman Bold.ttf',
  ]);
  final manifest =
      json.decode(await rootBundle.loadString('FontManifest.json')) as List;
  for (final entry in manifest.cast<Map<String, dynamic>>()) {
    if (entry['family'] != 'packages/game_kit/IBMPlexSansKR') continue;
    final loader = FontLoader('serif');
    for (final font in (entry['fonts'] as List).cast<Map<String, dynamic>>()) {
      loader.addFont(rootBundle.load(font['asset'] as String));
    }
    await loader.load();
  }
}

Future<void> _loadFileFont(String family, List<String> paths) async {
  final files = [
    for (final path in paths)
      if (File(path).existsSync()) File(path),
  ];
  if (files.isEmpty) return;
  final loader = FontLoader(family);
  for (final file in files) {
    loader.addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())));
  }
  await loader.load();
}

/// 이미지·그림 자산이 실제로 디코드되도록 실제 시간을 잠시 흘립니다.
Future<void> settleSystemMapImages(WidgetTester tester) async {
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 600)),
  );
  await tester.pump(const Duration(milliseconds: 16));
}

/// 시점 탐색 모드에서 [elapsed]가 [systemMapScanEvery]의 배수일 때 프레임을 저장합니다.
Future<void> scanSystemMapFrame(
  WidgetTester tester,
  String name,
  Duration elapsed,
) async {
  if (!systemMapScanEnabled) return;
  if (elapsed.inMilliseconds % systemMapScanEvery.inMilliseconds != 0) return;
  await tester.runAsync(() async {
    final image = await _boundary().toImage(pixelRatio: 0.5);
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    final dir = Directory('$systemMapScanDir/$name')
      ..createSync(recursive: true);
    final ms = elapsed.inMilliseconds.toString().padLeft(5, '0');
    File('${dir.path}/$ms.png').writeAsBytesSync(png!.buffer.asUint8List());
  });
}

RenderRepaintBoundary _boundary() =>
    systemMapShotKey.currentContext!.findRenderObject()!
        as RenderRepaintBoundary;

Future<Uint8List> _rgba(WidgetTester tester) async {
  late Uint8List bytes;
  await tester.runAsync(() async {
    final image = await _boundary().toImage();
    bytes = (await image.toByteData())!.buffer.asUint8List();
    image.dispose();
  });
  return bytes;
}

/// [systemMapShotKey] RepaintBoundary를 [name].png로 저장합니다.
///
/// 빈 화면(색이 거의 한 가지)이면 실패시켜, 자산 누락을 완료로 숨기지 않습니다.
///
/// [stillWithin]을 주면 저장 뒤 그 시간만큼 더 흘려 화면이 멈춰 있는지 봅니다.
/// 바뀐 픽셀 비율이 [maxMotion]을 넘으면 화면 전환 도중에 찍은 것으로 보고
/// 실패시킵니다. 휴대폰처럼 전환이 끝난 또렷한 화면이어야 하는 컷에 씁니다.
/// 회전·분배처럼 움직임 자체를 보여 주는 컷은 넘기지 않습니다.
Future<void> captureSystemMapShot(
  WidgetTester tester,
  String name, {
  int minDistinctColors = 24,
  Duration? stillWithin,
  double maxMotion = 0.03,
}) async {
  late int distinct;
  await tester.runAsync(() async {
    final image = await _boundary().toImage();
    final rgba = await image.toByteData();
    distinct = _distinctColors(rgba!.buffer.asUint8List());
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    final dir = Directory(systemMapShotDir)..createSync(recursive: true);
    File('${dir.path}/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
  });
  double? motion;
  if (stillWithin != null) {
    final before = await _rgba(tester);
    for (
      var t = Duration.zero;
      t < stillWithin;
      t += const Duration(milliseconds: 50)
    ) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    motion = _changedRatio(before, await _rgba(tester));
  }
  // ignore: avoid_print
  print(
    'saved $systemMapShotDir/$name.png (colors=$distinct'
    '${motion == null ? '' : ', motion=${(motion * 100).toStringAsFixed(1)}%'})',
  );
  expect(
    distinct,
    greaterThanOrEqualTo(minDistinctColors),
    reason: '$name 캡처가 빈 화면에 가깝습니다(색 $distinct개).',
  );
  if (motion != null) {
    expect(
      motion,
      lessThanOrEqualTo(maxMotion),
      reason:
          '$name 캡처 뒤 ${stillWithin!.inMilliseconds}ms 사이 화면의 '
          '${(motion * 100).toStringAsFixed(1)}%가 바뀌었습니다. 전환 도중 프레임입니다.',
    );
  }
}

/// 두 프레임에서 눈에 띄게(채널 합 48 초과) 바뀐 픽셀의 비율입니다(16픽셀마다 표본).
double _changedRatio(Uint8List a, Uint8List b) {
  if (a.length != b.length) return 1;
  var changed = 0;
  var total = 0;
  for (var i = 0; i + 3 < a.length; i += 4 * 16) {
    total++;
    final d =
        (a[i] - b[i]).abs() +
        (a[i + 1] - b[i + 1]).abs() +
        (a[i + 2] - b[i + 2]).abs();
    if (d > 48) changed++;
  }
  return total == 0 ? 0 : changed / total;
}

int _distinctColors(Uint8List rgba) {
  final seen = <int>{};
  // 64픽셀마다 한 번 표본을 뽑습니다.
  for (var i = 0; i + 3 < rgba.length; i += 4 * 64) {
    seen.add(
      (rgba[i] >> 3) << 10 | (rgba[i + 1] >> 3) << 5 | (rgba[i + 2] >> 3),
    );
  }
  return seen.length;
}
