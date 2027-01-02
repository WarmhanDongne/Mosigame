import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:game_kit/mosi_ui/mosi_pressable.dart';

/// 앱과 같은 기본 글꼴입니다. 글꼴을 지정하지 않은 글자도 기기처럼 그립니다.
ThemeData sweepTheme() => ThemeData(
  fontFamily: MosiFonts.bodyFamily(const Locale('ko')),
  fontFamilyFallback: MosiFonts.fallbacks(const Locale('ko')),
);

/// 화면 크기와 안전 영역(노치·홈 막대)을 함께 담은 기기입니다.
class SweepDevice {
  const SweepDevice(this.name, this.size, {this.padding = EdgeInsets.zero});

  final String name;
  final Size size;
  final EdgeInsets padding;

  SweepDevice get landscape => SweepDevice(
    '$name 가로',
    Size(size.height, size.width),
    padding: padding == EdgeInsets.zero
        ? EdgeInsets.zero
        : EdgeInsets.fromLTRB(padding.top, 0, padding.top, padding.bottom / 2),
  );

  @override
  String toString() => '$name ${size.width.toInt()}×${size.height.toInt()}';
}

/// 작은 SE부터 큰 Pro Max·안드로이드까지 세로 휴대폰입니다.
const sweepPhones = [
  SweepDevice('iPhone SE 1', Size(320, 568)),
  SweepDevice('작은 안드로이드', Size(360, 640)),
  SweepDevice('Galaxy S', Size(360, 780), padding: EdgeInsets.only(top: 24)),
  SweepDevice(
    '아래 단추 있는 안드로이드',
    Size(360, 740),
    padding: EdgeInsets.only(top: 24, bottom: 48),
  ),
  SweepDevice(
    'Galaxy Z Fold 바깥',
    Size(344, 882),
    padding: EdgeInsets.only(top: 24, bottom: 16),
  ),
  SweepDevice('iPhone SE 3', Size(375, 667), padding: EdgeInsets.only(top: 20)),
  SweepDevice(
    'iPhone 13 mini',
    Size(375, 812),
    padding: EdgeInsets.only(top: 50, bottom: 34),
  ),
  SweepDevice(
    'iPhone 14',
    Size(390, 844),
    padding: EdgeInsets.only(top: 47, bottom: 34),
  ),
  SweepDevice('Pixel 7', Size(412, 915), padding: EdgeInsets.only(top: 24)),
  SweepDevice(
    'iPhone Pro Max',
    Size(430, 932),
    padding: EdgeInsets.only(top: 59, bottom: 34),
  ),
];

/// 태블릿 게임은 가로로만 씁니다.
const sweepTablets = [
  SweepDevice('작은 분할 화면', Size(900, 600), padding: EdgeInsets.only(top: 24)),
  SweepDevice('작은 안드로이드 탭', Size(960, 600), padding: EdgeInsets.only(top: 24)),
  SweepDevice('iPad 9', Size(1080, 810), padding: EdgeInsets.only(top: 20)),
  SweepDevice(
    'iPad mini',
    Size(1133, 744),
    padding: EdgeInsets.only(top: 24, bottom: 20),
  ),
  SweepDevice(
    'iPad Air',
    Size(1180, 820),
    padding: EdgeInsets.only(top: 24, bottom: 20),
  ),
  SweepDevice(
    'iPad Pro 11',
    Size(1194, 834),
    padding: EdgeInsets.only(top: 24, bottom: 20),
  ),
  SweepDevice('Galaxy Tab', Size(1280, 800), padding: EdgeInsets.only(top: 24)),
  SweepDevice(
    '16:9 안드로이드 탭',
    Size(1280, 720),
    padding: EdgeInsets.only(top: 24),
  ),
  SweepDevice(
    'iPad Pro 13',
    Size(1366, 1024),
    padding: EdgeInsets.only(top: 24, bottom: 20),
  ),
  SweepDevice('큰 안드로이드 탭', Size(1920, 1200), padding: EdgeInsets.only(top: 24)),
  SweepDevice('iPad 1024', Size(1024, 768), padding: EdgeInsets.only(top: 20)),
];

List<SweepDevice> get sweepPhonesLandscape => [
  for (final device in sweepPhones) device.landscape,
];

/// 실제 글꼴로 그려야 글자 폭·높이가 기기와 같아집니다.
///
/// 패키지 테스트에는 앱(루트 pubspec)이 선언한 글꼴(Rye·Caprasimo 등)이 없어
/// 네모 글자로 그려지므로, 루트 pubspec의 글꼴 파일도 직접 읽어 등록합니다.
Future<void> loadSweepFonts(WidgetTester tester) => tester.runAsync(() async {
  final manifest =
      json.decode(await rootBundle.loadString('FontManifest.json')) as List;
  for (final entry in manifest.cast<Map<String, dynamic>>()) {
    final loader = FontLoader(entry['family'] as String);
    for (final font in (entry['fonts'] as List).cast<Map<String, dynamic>>()) {
      loader.addFont(rootBundle.load(font['asset'] as String));
    }
    await loader.load();
  }
  // 중국어는 기기 글꼴로 그리므로 테스트에서도 컴퓨터에 있는 글꼴을 씁니다.
  final chinese = File('/System/Library/Fonts/Hiragino Sans GB.ttc');
  if (chinese.existsSync()) {
    for (final family in const ['sans-serif', 'PingFang SC', 'PingFang TC']) {
      final loader = FontLoader(
        family,
      )..addFont(Future.value(ByteData.sublistView(chinese.readAsBytesSync())));
      await loader.load();
    }
  }
  final rootPubspec = File('../../pubspec.yaml');
  if (!rootPubspec.existsSync()) return;
  String? family;
  final files = <String, List<String>>{};
  var inFonts = false;
  for (final line in rootPubspec.readAsLinesSync()) {
    if (line.startsWith('  fonts:')) {
      inFonts = true;
      continue;
    }
    if (!inFonts) continue;
    if (line.isNotEmpty && !line.startsWith('   ')) break;
    final familyMatch = RegExp(r'- family:\s*(\S+)').firstMatch(line);
    if (familyMatch != null) family = familyMatch.group(1);
    final assetMatch = RegExp(r'- asset:\s*(\S+)').firstMatch(line);
    if (assetMatch != null && family != null) {
      files.putIfAbsent(family, () => []).add(assetMatch.group(1)!);
    }
  }
  for (final MapEntry(key: name, value: paths) in files.entries) {
    final loader = FontLoader(name);
    for (final path in paths) {
      final file = File('../../$path');
      if (!file.existsSync()) continue;
      final bytes = file.readAsBytesSync();
      loader.addFont(Future.value(ByteData.sublistView(bytes)));
    }
    await loader.load();
  }
});

void applySweepDevice(WidgetTester tester, SweepDevice device) {
  tester.view.devicePixelRatio = 3;
  tester.view.physicalSize = device.size * 3;
  final padding = FakeViewPadding(
    left: device.padding.left * 3,
    top: device.padding.top * 3,
    right: device.padding.right * 3,
    bottom: device.padding.bottom * 3,
  );
  tester.view.padding = padding;
  tester.view.viewPadding = padding;
}

/// 앱이 지원하는 네 언어입니다.
const sweepLocales = [
  Locale('ko'),
  Locale('en'),
  Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hans'),
  Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant'),
];

/// 넘침 오류와 잘린 글자를 모읍니다.
class OverflowSweep {
  final problems = <String>{};
  void Function(FlutterErrorDetails)? _previous;
  String where = '';

  void start() {
    _previous = FlutterError.onError;
    FlutterError.onError = (details) {
      final message = details.exceptionAsString().split('\n').first;
      final at = details
          .toString()
          .split('\n')
          .firstWhere((line) => line.contains('.dart:'), orElse: () => '')
          .replaceAll(RegExp(r'file:///\S*/(packages|lib)/'), '')
          .trim();
      problems.add('$where | $message | $at');
    };
  }

  void stop() {
    FlutterError.onError = _previous;
    // 목록이 길면 실패 메시지가 잘리므로 SWEEP_OUT이 있으면 전부 파일로 남깁니다.
    final out = Platform.environment['SWEEP_OUT'];
    if (out != null && problems.isNotEmpty) {
      File(out).writeAsStringSync(
        '${(problems.toList()..sort()).join('\n')}\n',
        mode: FileMode.append,
      );
    }
  }

  /// SWEEP_SHOT 폴더가 있으면 지금 화면을 PNG로 남깁니다(사람 눈 확인용).
  Future<void> shot(WidgetTester tester, String name) async {
    final dir = Platform.environment['SWEEP_SHOT'];
    if (dir == null) return;
    final match = Platform.environment['SWEEP_SHOT_MATCH'];
    if (match != null && !match.split('|').any(where.contains)) return;
    final boundaries = find.byType(RepaintBoundary);
    if (boundaries.evaluate().isEmpty) return;
    final render = tester.renderObject(boundaries.first);
    if (render is! RenderRepaintBoundary) return;
    final boundary = render;
    await tester.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: 1);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      File(
        '$dir/${name.replaceAll(RegExp(r'[^0-9A-Za-z가-힣×]+'), '_')}.png',
      ).writeAsBytesSync(bytes!.buffer.asUint8List());
    });
  }

  /// 말줄임표로 잘렸거나 잘라 내는 부모·화면 밖으로 빠진 글자를 찾습니다.
  void scanText(WidgetTester tester) {
    final screen =
        Offset.zero & (tester.view.physicalSize / tester.view.devicePixelRatio);
    for (final element in find.byType(RichText).evaluate()) {
      final render = element.renderObject;
      if (render is! RenderParagraph || !render.hasSize || !render.attached) {
        continue;
      }
      final rawText = render.text.toPlainText();
      final text = rawText.replaceAll('\n', ' ');
      if (text.trim().isEmpty || _invisible(render)) continue;
      final short = text.length > 30 ? '${text.substring(0, 30)}…' : text;
      if (render.didExceedMaxLines) {
        problems.add('$where | 말줄임 | "$short"');
        continue;
      }
      if (render.getMinIntrinsicHeight(render.size.width) >
          render.size.height + 1) {
        problems.add('$where | 글자 높이 잘림 | "$short"');
        continue;
      }
      if (where.startsWith('휴대폰') &&
          !rawText.contains('\n') &&
          rawText.contains(RegExp(r'\s')) &&
          rawText.trim().runes.length <= 40 &&
          rawText.trim().runes.length >= 8) {
        final boxes = render.getBoxesForSelection(
          TextSelection(baseOffset: 0, extentOffset: rawText.length),
        );
        final lineBands = _textLineBands(boxes);
        final lastBand = lineBands.isEmpty ? null : lineBands.last;
        var offset = 0;
        var lastLineCharacters = 0;
        for (final rune in rawText.runes) {
          final character = String.fromCharCode(rune);
          final end = offset + character.length;
          final characterBoxes = render.getBoxesForSelection(
            TextSelection(baseOffset: offset, extentOffset: end),
          );
          if (lastBand != null &&
              characterBoxes.any(
                (box) =>
                    box.top < lastBand[1] - .5 && box.bottom > lastBand[0] + .5,
              ) &&
              !RegExp(r'[\s\p{P}\p{S}]', unicode: true).hasMatch(character)) {
            lastLineCharacters++;
          }
          offset = end;
        }
        if (lineBands.length > 1 && lastLineCharacters <= 2) {
          problems.add('$where | 마지막 줄 고립 | "$short"');
          continue;
        }
      }
      final rect = MatrixUtils.transformRect(
        render.getTransformTo(null),
        Offset.zero & render.size,
      );
      if (rect.isEmpty) continue;
      // 스크롤 목록 안의 글자는 가장자리에서 가려지는 것이 정상이라 넘침·말줄임만 봅니다.
      if (_insideScroll(render)) continue;
      var bounds = screen;
      var cutBy = '화면';
      for (
        RenderObject? node = render.parent;
        node != null;
        node = node.parent
      ) {
        final clips =
            node is RenderClipRect ||
            node is RenderClipRRect ||
            node is RenderClipPath ||
            (node is RenderStack && node.clipBehavior != Clip.none);
        if (clips && node is RenderBox && node.hasSize) {
          final next = bounds.intersect(
            MatrixUtils.transformRect(
              node.getTransformTo(null),
              Offset.zero & node.size,
            ),
          );
          if (next != bounds) cutBy = node.runtimeType.toString();
          bounds = next;
        }
      }
      final visible = bounds.intersect(rect);
      // 완전히 화면 밖·가려진 글자는 연출 중일 수 있어 건너뜁니다.
      if (visible.width <= 0 || visible.height <= 0) continue;
      // 줄 위아래의 빈 높이만 가려진 것은 보이지 않습니다.
      if (visible.width < rect.width - 1.5 ||
          visible.height < rect.height * .9 - 1.5) {
        problems.add('$where | 글자 일부 잘림($cutBy) | "$short"');
      }
    }
  }

  /// 서로 가리는 글자와 버튼을 찾습니다. 그리는 순서대로 훑어 위에 덮인 것만 셉니다.
  ///
  /// 한 묶음(버튼과 그 안의 글자)은 겹쳐도 되고, 화면 대부분을 덮는 판은 새로 뜬 창으로 봅니다.
  void scanOverlap(WidgetTester tester) {
    final screen =
        Offset.zero & (tester.view.physicalSize / tester.view.devicePixelRatio);
    final buttons = <RenderObject>{
      for (final element
          in find
              .byWidgetPredicate(
                (widget) =>
                    widget is MosiPressable || widget is ButtonStyleButton,
              )
              .evaluate())
        ?element.renderObject,
    };
    final drawn = <_Drawn>[];
    void visit(RenderObject node, Rect clip, List<RenderObject> owners) {
      if (node is RenderOpacity && node.opacity < .05) return;
      if (node is RenderAnimatedOpacity && node.opacity.value < .05) return;
      if (node is RenderOffstage && node.offstage) return;
      var bounds = clip;
      var chain = owners;
      if (node is RenderBox && node.hasSize && node.attached) {
        final toScreen = node.getTransformTo(null);
        final rect = MatrixUtils.transformRect(
          toScreen,
          Offset.zero & node.size,
        );
        if (buttons.contains(node)) {
          drawn.add(_Drawn.button(node, rect.intersect(clip), rect, owners));
          chain = [...owners, node];
        } else if (node is RenderParagraph) {
          final text = node.text.toPlainText();
          if (text.trim().isNotEmpty) {
            for (final box in node.getBoxesForSelection(
              TextSelection(baseOffset: 0, extentOffset: text.length),
            )) {
              // 글자 위아래의 빈 줄 높이는 겹쳐도 보이지 않습니다.
              final line = box.toRect();
              final size = node.text.style?.fontSize;
              final ink = Rect.fromCenter(
                center: line.center,
                width: line.width,
                height: size == null
                    ? line.height * .6
                    : math.min(line.height, node.textScaler.scale(size) * .8),
              );
              final at = MatrixUtils.transformRect(toScreen, ink);
              drawn.add(
                _Drawn.text(
                  node,
                  at.intersect(clip),
                  owners,
                  text.replaceAll('\n', ' '),
                ),
              );
            }
          }
        } else if (_isScrim(node, rect, screen)) {
          // 창 뒤를 어둡게 덮은 막입니다. 뒤 화면은 가려져도 됩니다.
          drawn.clear();
        } else if (_isCover(node)) {
          final shown = rect.intersect(clip);
          if (shown.width > 0 && shown.height > 0) {
            if (shown.width * shown.height >
                screen.width * screen.height * .55) {
              drawn.clear();
            } else {
              drawn.add(_Drawn.cover(node, shown, owners));
            }
          }
          chain = [...owners, node];
        }
        if (node is RenderClipRect ||
            node is RenderClipRRect ||
            node is RenderAbstractViewport ||
            (node is RenderStack && node.clipBehavior != Clip.none)) {
          bounds = clip.intersect(rect);
        }
      }
      // 읽어 주기만 막은 묶음도 화면에는 보입니다.
      if (node is RenderExcludeSemantics ||
          (node is RenderSemanticsAnnotations && node.excludeSemantics)) {
        node.visitChildren((child) => visit(child, bounds, chain));
      } else {
        node.visitChildrenForSemantics((child) => visit(child, bounds, chain));
      }
    }

    visit(tester.binding.renderViews.first, screen, const []);
    for (final (index, over) in drawn.indexed) {
      if (over.rect.isEmpty) continue;
      if (over.kind == _DrawnKind.button &&
          (over.full.width - over.rect.width > 1.5 ||
              over.full.height - over.rect.height > 1.5) &&
          !_insideScroll(over.node)) {
        problems.add('$where | 버튼이 밖으로 나감 | "${over.nameIn(drawn)}"');
      }
      for (final under in drawn.take(index)) {
        if (under.rect.isEmpty ||
            identical(under.node, over.node) ||
            under.owners.contains(over.node) ||
            over.owners.contains(under.node)) {
          continue;
        }
        final shared = under.rect.intersect(over.rect);
        if (shared.width <= 2 || shared.height <= 2) continue;
        // 외곽선·그림자처럼 같은 글을 겹쳐 그린 것이나, 가린 뒤 그 자리에 다시 그린
        // 글은 잘 보입니다.
        if (under.kind == _DrawnKind.text &&
            drawn
                .skip(index)
                .any(
                  (again) =>
                      again.kind == _DrawnKind.text &&
                      again.nameIn(drawn) == under.nameIn(drawn) &&
                      (again.rect.center - under.rect.center).distance < 12,
                )) {
          continue;
        }
        final names = '"${under.nameIn(drawn)}" ← "${over.nameIn(drawn)}"';
        switch ((under.kind, over.kind)) {
          case (_DrawnKind.text, _DrawnKind.text):
            problems.add('$where | 글자끼리 겹침 | $names');
          case (_DrawnKind.text, _DrawnKind.button):
            problems.add('$where | 버튼이 글자를 가림 | $names');
          case (_DrawnKind.text, _DrawnKind.cover):
            problems.add('$where | 판이 글자를 가림 | $names');
          case (_DrawnKind.button, _DrawnKind.button):
            problems.add('$where | 버튼끼리 겹침 | $names');
          case (_DrawnKind.button, _DrawnKind.text):
            // 버튼 안에 놓은 안내 글자는 괜찮고, 걸쳐 있으면 겹친 것입니다.
            if (shared.width < over.rect.width - 2 ||
                shared.height < over.rect.height - 2) {
              problems.add('$where | 글자가 버튼에 걸침 | $names');
            }
          case (_DrawnKind.button, _DrawnKind.cover):
            // 집게나 도장처럼 모서리에 살짝 걸친 장식은 괜찮습니다.
            if (shared.width * shared.height >
                under.rect.width * under.rect.height * .1) {
              problems.add('$where | 판이 버튼을 가림 | $names');
            }
          case _:
            break;
        }
      }
    }
  }

  /// 뒤를 가리는 칠한 판인지입니다. 옅은 덮개와 테두리만 있는 것은 뺍니다.
  static bool _isScrim(RenderBox node, Rect rect, Rect screen) {
    if (rect.width < screen.width - 1 || rect.height < screen.height - 1) {
      return false;
    }
    if (node is RenderDecoratedBox) {
      final decoration = node.decoration;
      return decoration is BoxDecoration && (decoration.color?.a ?? 0) >= .2;
    }
    // ColoredBox의 그리는 쪽은 공개되지 않아 만든 위젯으로 찾습니다.
    final creator = node.debugCreator;
    final widget = creator is DebugCreator ? creator.element.widget : null;
    return widget is ColoredBox && widget.color.a >= .2;
  }

  static bool _isCover(RenderBox node) {
    if (node is RenderPhysicalShape) return node.color.a > .3;
    if (node is RenderPhysicalModel) return node.color.a > .3;
    if (node is! RenderDecoratedBox ||
        node.position != DecorationPosition.background) {
      return false;
    }
    final decoration = node.decoration;
    if (decoration is BoxDecoration) {
      return (decoration.color?.a ?? 0) > .3 ||
          (decoration.gradient?.colors.every((color) => color.a > .3) ?? false);
    }
    return decoration is ShapeDecoration && (decoration.color?.a ?? 0) > .3;
  }

  /// 보이는 글마다 줄이 어디에서 바뀌었는지입니다.
  ///
  /// 기기끼리 견주어 같은 화면으로 보이는지 확인할 때 씁니다.
  Map<String, String> textLines(WidgetTester tester) {
    final shapes = <String, String>{};
    for (final element in find.byType(RichText).evaluate()) {
      final render = element.renderObject;
      if (render is! RenderParagraph || !render.hasSize || !render.attached) {
        continue;
      }
      final text = render.text.toPlainText();
      if (text.trim().isEmpty || _invisible(render)) continue;
      final bands = _textLineBands(
        render.getBoxesForSelection(
          TextSelection(baseOffset: 0, extentOffset: text.length),
        ),
      );
      final starts = [
        for (final band in bands)
          render
              .getPositionForOffset(Offset(0, (band[0] + band[1]) / 2))
              .offset,
      ];
      final lines = [
        for (final (i, start) in starts.indexed)
          text
              .substring(start, i + 1 < starts.length ? starts[i + 1] : null)
              .replaceAll('\u2060', '')
              .replaceAll('\u00a0', ' ')
              .trim(),
      ].join(' / ');
      var key = lines.replaceAll(' / ', ' ');
      // 같은 글이 여러 번 나오면 순서로 구별합니다.
      for (var i = 2; shapes.containsKey(key); i++) {
        key = '${lines.replaceAll(' / ', ' ')} #$i';
      }
      shapes[key] = lines;
    }
    return shapes;
  }

  static List<List<double>> _textLineBands(List<TextBox> boxes) {
    final bands = <List<double>>[];
    for (final box in boxes) {
      final index = bands.indexWhere(
        (band) => box.top < band[1] - .5 && box.bottom > band[0] + .5,
      );
      if (index < 0) {
        bands.add([box.top, box.bottom]);
      } else {
        if (box.top < bands[index][0]) bands[index][0] = box.top;
        if (box.bottom > bands[index][1]) bands[index][1] = box.bottom;
      }
    }
    bands.sort((a, b) => a[0].compareTo(b[0]));
    return bands;
  }

  static bool _insideScroll(RenderObject render) {
    for (RenderObject? node = render.parent; node != null; node = node.parent) {
      if (node is RenderAbstractViewport) return true;
    }
    return false;
  }

  static bool _invisible(RenderObject render) {
    for (RenderObject? node = render; node != null; node = node.parent) {
      if (node is RenderOpacity && node.opacity < .05) return true;
      if (node is RenderAnimatedOpacity && node.opacity.value < .05) {
        return true;
      }
      if (node is RenderOffstage && node.offstage) return true;
    }
    return false;
  }
}

enum _DrawnKind { text, button, cover }

/// 화면에 그려진 것 하나입니다. [owners]는 이것을 품은 버튼과 판입니다.
class _Drawn {
  _Drawn.text(this.node, this.rect, this.owners, this.label)
    : kind = _DrawnKind.text,
      full = rect;
  _Drawn.button(this.node, this.rect, this.full, this.owners)
    : kind = _DrawnKind.button,
      label = '';
  _Drawn.cover(this.node, this.rect, this.owners)
    : kind = _DrawnKind.cover,
      full = rect,
      label = '';

  final _DrawnKind kind;
  final RenderObject node;
  final Rect rect;
  final Rect full;
  final List<RenderObject> owners;
  final String label;

  String nameIn(List<_Drawn> all) {
    final text = kind == _DrawnKind.text
        ? label
        : all
              .where((item) => item.owners.contains(node))
              .map((item) => item.label)
              .where((label) => label.isNotEmpty)
              .toSet()
              .join(' ');
    final plain = text.replaceAll('\u2060', '').replaceAll('\u00a0', ' ');
    return plain.length > 30 ? '${plain.substring(0, 30)}…' : plain;
  }
}
