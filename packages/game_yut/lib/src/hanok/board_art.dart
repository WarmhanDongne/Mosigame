import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:game_yut/src/rules.dart';
import 'package:game_yut/src/theme.dart';
import 'package:game_yut/src/view.dart';

const _root = 'packages/game_yut/assets/games/yut/images';

/// 두 윷놀이의 겉모습입니다. 전략 윷놀이는 달밤의 연못, 일반 윷놀이는 전통 나무입니다.
enum YutLook {
  pond(
    back: Color(0xFF0C2229),
    paperShade: Color(0xFFC9C6C1),
    boardLine: Color(0xFFDEDBD5),
    boardDot: Color(0xFFCFCBC4),
    phoneArt: '$_root/pond_marble.webp',
    phoneWash: Color(0x73F6F5F2),
    startInk: Color(0xFFB9301F),
    far: 1.1,
  ),
  wood(
    back: Color(0xFF3A2213),
    paperShade: Color(0xFFC8A46E),
    boardLine: Color(0xFFE6DBC2),
    boardDot: Color(0xFFD8C9A2),
    phoneArt: '$_root/wood_light.webp',
    phoneWash: Color(0x80FFF0D4),
    startInk: Color(0xFFFFF3DA),
    far: 1.065,
  );

  const YutLook({
    required this.back,
    required this.paperShade,
    required this.boardLine,
    required this.boardDot,
    required this.phoneArt,
    required this.phoneWash,
    required this.startInk,
    required this.far,
  });

  static YutLook of(String gameId) => gameId == 'strategy_yut' ? pond : wood;

  /// 그림이 준비되기 전이나 화면 밖에 보이는 바탕색입니다.
  final Color back;

  /// 휴대폰 종이 카드와 버튼 아래쪽 두께의 색입니다.
  final Color paperShade;

  /// 휴대폰 작은 윷판의 길과 칸 색입니다.
  final Color boardLine;
  final Color boardDot;

  /// 휴대폰 바탕 그림과, 글자가 읽히게 그 위에 덮는 색입니다.
  final String phoneArt;
  final Color phoneWash;

  /// '출발' 글자색입니다.
  final Color startInk;

  /// 태블릿 판에서 물러나는 정도입니다. 클수록 판이 작게 보입니다.
  final double far;
}

/// 휴대폰 화면의 바탕입니다. 연못은 대리석, 나무 윷판은 밝은 나무결입니다.
class YutPhoneGround extends StatelessWidget {
  const YutPhoneGround({super.key, required this.look});
  final YutLook look;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: look.back,
      image: DecorationImage(
        image: AssetImage(look.phoneArt),
        fit: BoxFit.cover,
        colorFilter: ColorFilter.mode(look.phoneWash, BlendMode.srcOver),
      ),
    ),
  );
}

/// 이 아래 화면이 쓰는 겉모습입니다. 휴대폰 화면 맨 위에 한 번 둡니다.
class YutLookScope extends InheritedWidget {
  const YutLookScope({super.key, required this.look, required super.child});
  final YutLook look;

  static YutLook of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<YutLookScope>()?.look ??
      YutLook.wood;

  @override
  bool updateShouldNotify(YutLookScope old) => old.look != look;
}

/// 그림 하나를 읽어 둔 것입니다. 다 쓰면 [dispose]합니다.
Future<ui.Image> _load(String name) async {
  final completer = Completer<ui.Image>();
  final stream = AssetImage(
    '$_root/$name.webp',
  ).resolve(ImageConfiguration.empty);
  late final ImageStreamListener listener;
  listener = ImageStreamListener(
    (info, _) {
      stream.removeListener(listener);
      completer.complete(info.image);
    },
    onError: (error, stack) {
      stream.removeListener(listener);
      completer.completeError(error, stack);
    },
  );
  stream.addListener(listener);
  return completer.future;
}

/// 태블릿 판 그림입니다. 프로토타입의 3D 판을 같은 카메라 자리에서 뽑았습니다.
///
/// 그림의 바닥은 판 좌표와 그대로 맞아서(1이 [scale]픽셀), 말과 글자는 판 좌표로
/// 얹으면 됩니다. 높이가 있는 것은 왼쪽 아래에서 본 모습으로 이미 그려져 있습니다.
class YardArt {
  YardArt._(this.look, this.board, this.water, this.lotus, this.trays);

  final YutLook look;
  final ui.Image board;

  /// 연못에서 판이 솟아오르기 전의 물입니다. 나무 윷판에는 없습니다.
  final ui.Image? water;

  /// 연못에서 윷을 던질 때 가운데에 피는 연꽃입니다.
  final ui.Image? lotus;

  /// 나무 윷판에서 말이 기다리는 홈입니다. 순서는 빨강·파랑·초록·보라입니다.
  final List<ui.Image> trays;

  static const halfX = 9.0;
  static const halfZ = 6.9;
  static const scale = 2400 / (halfX * 2);

  static Future<YardArt> load(YutLook look, {required bool corners}) async =>
      switch (look) {
        YutLook.pond => YardArt._(
          look,
          await _load(corners ? 'pond_corner' : 'pond_side'),
          await _load('pond_water'),
          await _load('pond_lotus'),
          const [],
        ),
        YutLook.wood => YardArt._(look, await _load('wood_board'), null, null, [
          for (var i = 0; i < 4; i++) await _load('wood_tray_$i'),
        ]),
      };

  ui.Image trayOf(YutTeam? team) =>
      trays[switch (team) {
        YutTeam.east || YutTeam.white || null => 0,
        YutTeam.south || YutTeam.blue => 1,
        YutTeam.west => 2,
        YutTeam.north => 3,
      }];

  void dispose() {
    board.dispose();
    water?.dispose();
    lotus?.dispose();
    for (final tray in trays) {
      tray.dispose();
    }
  }
}

/// 윷가락 하나의 겉면(둥근 등·평평한 배)입니다.
class StickSkin {
  StickSkin._(this.shell, this.flat);

  /// [team]은 연못에서 양 끝 띠의 색, [backDo]는 나무 윷에서 화살표가 있는 빽도
  /// 윷입니다.
  static Future<StickSkin> load(
    YutLook look, {
    YutTeam? team,
    bool backDo = false,
  }) async => switch (look) {
    YutLook.pond => StickSkin._(
      await _load(
        team == YutTeam.blue ? 'pond_stick_round_blue' : 'pond_stick_round_red',
      ),
      await _load('pond_stick_flat'),
    ),
    YutLook.wood => StickSkin._(
      await _load('wood_stick_round'),
      await _load(backDo ? 'wood_stick_flat_mark' : 'wood_stick_flat'),
    ),
  };

  final ui.Image shell, flat;

  void dispose() {
    shell.dispose();
    flat.dispose();
  }
}

/// 판의 칸에 쓰는 글자입니다. 언어마다 달라 그림에 넣지 않습니다.
abstract final class YutBoardLabels {
  static final _pictures = <String, ui.Image>{};

  /// 글자를 그림으로 남길 때의 크기입니다. 태블릿에서 가장 크게 보일 때보다 큽니다.
  static const _fontSize = 48.0;
  static const _detail = 3.0;

  /// (칸 번호, 글자, 색, 판 좌표로 잰 글자 크기)입니다.
  static List<(int, String, Color, double)> of(YutLook look) => [
    (0, YutCopy.start, look.startInk, .37),
    if (look == YutLook.pond) ...[
      (YutBoard.heaven, YutCopy.heaven, const Color(0xFF1F5FAE), .3),
      (YutBoard.hell, YutCopy.hell, Colors.white, .3),
    ],
  ];

  /// [width] 안에 들어가게 줄여 가운데에 씁니다.
  ///
  /// 던질 때 카메라가 움직이면 글자 크기가 매 프레임 달라집니다. 글자로 그리면 크기마다
  /// 따로 저장되어 엔진의 글자 공간이 넘치므로, 그림 한 장을 늘이고 줄여 씁니다.
  static void paint(
    Canvas canvas,
    Offset at,
    String text,
    Color color,
    double size,
    double width,
  ) {
    final key = '$text${color.toARGB32()}';
    final picture = _pictures[key] ??= _draw(text, color);
    final own = Size(picture.width / _detail, picture.height / _detail);
    final scale = math.min(size / _fontSize, width / own.width);
    try {
      canvas.drawImageRect(
        picture,
        Offset.zero & Size(picture.width.toDouble(), picture.height.toDouble()),
        Rect.fromCenter(
          center: at,
          width: own.width * scale,
          height: own.height * scale,
        ),
        Paint()..filterQuality = FilterQuality.medium,
      );
    } on ui.PictureRasterizationException {
      // 화면이 꺼진 사이라 그림을 만들지 못했습니다. 다음에 다시 만듭니다.
      _pictures.remove(key)?.dispose();
    }
  }

  static ui.Image _draw(String text, Color color) {
    final painter = TextPainter(
      textDirection: TextDirection.ltr,
      text: TextSpan(
        text: text,
        style: YutFonts.text(
          _fontSize,
          color: color,
          weight: FontWeight.w700,
          height: 1,
        ),
      ),
    )..layout();
    final recorder = ui.PictureRecorder();
    painter.paint(Canvas(recorder)..scale(_detail), Offset.zero);
    final picture = recorder.endRecording();
    final image = picture.toImageSync(
      (painter.width * _detail).ceil(),
      (painter.height * _detail).ceil(),
    );
    picture.dispose();
    painter.dispose();
    return image;
  }
}
