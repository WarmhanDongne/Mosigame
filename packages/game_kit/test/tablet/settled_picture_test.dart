import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/tablet/settled_picture.dart';

class _Painter extends CustomPainter {
  _Painter(this.picture, this.look, this.onDraw);

  final SettledPicture picture;
  final List<Object?> look;
  final VoidCallback onDraw;

  @override
  void paint(Canvas canvas, Size size) => picture.paint(
    canvas,
    bounds: Offset.zero & size,
    pixelRatio: 1,
    look: look,
    draw: (canvas) {
      onDraw();
      canvas.drawRect(Offset.zero & size, Paint()..color = Colors.black);
    },
  );

  @override
  bool shouldRepaint(_Painter old) => true;
}

void main() {
  late SettledPicture picture;
  late int drawn;

  setUp(() {
    picture = SettledPicture();
    drawn = 0;
  });
  tearDown(() => picture.dispose());

  Future<void> frame(
    WidgetTester tester,
    List<Object?> look, {
    double width = 40,
  }) => tester.pumpWidget(
    Center(
      child: CustomPaint(
        size: Size(width, 30),
        painter: _Painter(picture, look, () => drawn += 1),
      ),
    ),
  );

  testWidgets('그대로인 바탕은 한 번 그려 두고 다시 그리지 않는다', (tester) async {
    for (var i = 0; i < 30; i++) {
      await frame(tester, const [1, 'a']);
    }
    expect(picture.paintedCount, 1);
    // 처음 한 번은 직접, 다음 한 번은 그림으로 남기며 그립니다.
    expect(drawn, 2);
  });

  testWidgets('계속 바뀌는 동안에는 그림을 만들지 않고 직접 그린다', (tester) async {
    for (var i = 0; i < 30; i++) {
      await frame(tester, [i]);
    }
    expect(picture.paintedCount, 0);
    expect(drawn, 30);
  });

  testWidgets('모양이나 크기가 바뀌면 새로 그린다', (tester) async {
    for (var i = 0; i < 3; i++) {
      await frame(tester, const ['a']);
    }
    for (var i = 0; i < 3; i++) {
      await frame(tester, const ['b']);
    }
    expect(picture.paintedCount, 2);
    for (var i = 0; i < 3; i++) {
      await frame(tester, const ['b'], width: 60);
    }
    expect(picture.paintedCount, 3);
  });

  testWidgets('놓은 뒤에는 다시 만들어 보여 준다', (tester) async {
    for (var i = 0; i < 3; i++) {
      await frame(tester, const ['a']);
    }
    picture.clear();
    expect(picture.hasImage, isFalse);
    for (var i = 0; i < 3; i++) {
      await frame(tester, const ['a']);
    }
    expect(picture.hasImage, isTrue);
    expect(picture.paintedCount, 2);
  });
}
