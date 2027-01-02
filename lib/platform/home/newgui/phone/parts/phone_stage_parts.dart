import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:game_kit/characters/character_mood.dart';
import 'package:game_kit/characters/character_mood_view.dart';
import 'package:game_kit/core/constants/room_character.dart';
import 'package:game_kit/mosi_ui/mosi_motion.dart';
import 'package:game_kit/mosi_ui/mosi_pressable.dart';
import 'package:game_kit/mosi_ui/mosi_text.dart';
import 'package:project00/platform/home/newgui/common/lobby_canvas.dart';
import 'package:project00/platform/theme/lobby_phone_tokens.dart';
import 'package:project00/platform/theme/lobby_prototype_style.dart';

/// 시안(390×844) 자리를 실제 휴대폰에 맞추는 계산기입니다.
///
/// 위에 붙는 것은 상태바만큼 내리고([top]), 아래에 붙는 것은 홈 막대만큼
/// 올립니다([bottom]). 가운데는 남는 높이([extra])를 나눠 갖습니다.
@immutable
class PhoneStage {
  const PhoneStage._(
    this.m,
    this.width,
    this.height,
    this._drop,
    this._lift,
    this._headDrop,
  );

  factory PhoneStage.of(BuildContext context) {
    final m = LobbyMetrics.of(context);
    final safe = MediaQuery.viewPaddingOf(context);
    return PhoneStage._(
      m,
      m.size.width / m.scale,
      m.size.height / m.scale,
      math.max(0, safe.top / m.scale - _statusBar),
      math.max(0, safe.bottom / m.scale - _homeBar),
      math.max(0, safe.top / m.scale - _headBar),
    );
  }

  /// 시안이 이미 비워 둔 상태바와 홈 막대의 높이입니다.
  static const double _statusBar = 44;
  static const double _homeBar = 18;

  /// 첫 화면의 맨 위 줄이 비워 둔 높이입니다. 상태바가 이보다 크면 내려옵니다.
  static const double _headBar = 22;

  final LobbyMetrics m;

  /// 시안 단위로 잰 실제 화면 크기입니다.
  final double width;
  final double height;
  final double _drop;
  final double _lift;
  final double _headDrop;

  double px(double value) => m.px(value);

  /// 시안에서 위쪽에 붙은 것의 y입니다.
  double top(double y) => y + _drop;

  /// 첫 화면 맨 위 줄에 있는 것의 y입니다. 상태바와 겹치지 않게 내립니다.
  double head(double y) => y + _headDrop;

  /// 시안에서 아래쪽에 붙은 것의 y입니다.
  double bottom(double y) =>
      y + height - LobbyProtoStyle.phoneCanvas.height - _lift;

  /// 화면 아래 끝에서 [y]만큼 띄울 때의 여백입니다.
  double fromBottom(double y) => y + _lift;

  /// 위아래에 붙은 것들 사이에 시안보다 더 남는 높이입니다.
  double get extra => bottom(0) - top(0);
}

/// 시안 좌표로 자리를 정하고, 바뀌면 그 자리로 날아가는 칸입니다.
class PhoneFly extends StatelessWidget {
  const PhoneFly({
    super.key,
    required this.rect,
    required this.child,
    this.shown = true,
    this.duration = PhoneLobbySpec.fly,
  });

  final Rect rect;
  final Widget child;

  /// 끄면 그 자리로 옮겨 가며 사라지고 누를 수 없습니다.
  final bool shown;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    return AnimatedPositioned(
      duration: MosiMotion.of(context, duration),
      curve: PhoneLobbySpec.curve,
      left: m.px(rect.left),
      top: m.px(rect.top),
      width: m.px(rect.width),
      height: m.px(rect.height),
      child: PhoneShown(shown: shown, child: child),
    );
  }
}

/// 보이거나 사라지는 것입니다. 사라진 동안에는 눌리지도 읽히지도 않습니다.
class PhoneShown extends StatelessWidget {
  const PhoneShown({super.key, required this.shown, required this.child});

  final bool shown;
  final Widget child;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    ignoring: !shown,
    child: ExcludeSemantics(
      excluding: !shown,
      child: AnimatedOpacity(
        opacity: shown ? 1 : 0,
        duration: MosiMotion.of(context, PhoneLobbySpec.fade),
        child: child,
      ),
    ),
  );
}

/// 크기와 자리가 함께 바뀌는 큰 글자입니다. 왼쪽 위를 기준으로 커지고 작아집니다.
class PhoneFlyWord extends StatelessWidget {
  const PhoneFlyWord({
    super.key,
    required this.offset,
    required this.scale,
    required this.child,
    this.opacity = 1,
  });

  final Offset offset;
  final double scale;
  final double opacity;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    final duration = MosiMotion.of(context, PhoneLobbySpec.fly);
    return AnimatedPositioned(
      duration: duration,
      curve: PhoneLobbySpec.curve,
      left: m.px(offset.dx),
      top: m.px(offset.dy),
      child: IgnorePointer(
        ignoring: opacity == 0,
        child: ExcludeSemantics(
          excluding: opacity == 0,
          child: AnimatedOpacity(
            opacity: opacity,
            duration: MosiMotion.of(context, PhoneLobbySpec.fade),
            child: AnimatedScale(
              scale: scale,
              alignment: Alignment.topLeft,
              duration: duration,
              curve: PhoneLobbySpec.curve,
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

/// 처음 나타날 때 아래에서 떠오릅니다. [index]가 클수록 늦게 시작합니다.
class PhoneRise extends StatefulWidget {
  const PhoneRise({super.key, this.index = 0, required this.child});

  final int index;
  final Widget child;

  @override
  State<PhoneRise> createState() => _PhoneRiseState();
}

class _PhoneRiseState extends State<PhoneRise>
    with SingleTickerProviderStateMixin {
  late final Duration _wait =
      PhoneLobbySpec.riseStep *
      math.min(widget.index + 2, PhoneLobbySpec.riseSteps);
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: _wait + PhoneLobbySpec.rise,
  );
  late final Animation<double> _rise = CurvedAnimation(
    parent: _controller,
    curve: Interval(
      _wait.inMilliseconds / _controller.duration!.inMilliseconds,
      1,
      curve: PhoneLobbySpec.curve,
    ),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_controller.isAnimating || _controller.isCompleted) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1;
    } else {
      unawaited(_controller.forward());
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    return AnimatedBuilder(
      animation: _rise,
      child: widget.child,
      builder: (context, child) => Opacity(
        opacity: _rise.value.clamp(0, 1),
        child: Transform.translate(
          offset: Offset(0, m.px(PhoneLobbySpec.riseFrom) * (1 - _rise.value)),
          child: child,
        ),
      ),
    );
  }
}

/// 흰 바탕에 주사위·말·카드·칩이 천천히 흘러가는 무늬입니다.
class PhonePiecePattern extends StatefulWidget {
  const PhonePiecePattern({super.key});

  @override
  State<PhonePiecePattern> createState() => _PhonePiecePatternState();
}

class _PhonePiecePatternState extends State<PhonePiecePattern>
    with SingleTickerProviderStateMixin {
  late final AnimationController _drift = AnimationController(
    vsync: this,
    duration: PhoneLobbySpec.drift,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _drift.stop();
    } else if (!_drift.isAnimating) {
      _drift.repeat();
    }
  }

  @override
  void dispose() {
    _drift.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: CustomPaint(
      size: Size.infinite,
      painter: _PiecePainter(
        drift: _drift,
        scale: LobbyMetrics.of(context).scale,
        piece: PhoneLobbySpec.pattern,
        ground: LobbyProtoStyle.surface,
      ),
    ),
  );
}

class _PiecePainter extends CustomPainter {
  _PiecePainter({
    required this.drift,
    required this.scale,
    required this.piece,
    required this.ground,
  }) : super(repaint: drift);

  final Animation<double> drift;
  final double scale;
  final Color piece;
  final Color ground;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..drawRect(Offset.zero & size, Paint()..color = ground)
      ..clipRect(Offset.zero & size)
      ..scale(scale);
    const cell = PhoneLobbySpec.patternCell;
    final shift = drift.value * cell - cell;
    final columns = size.width / scale / cell + 2,
        rows = size.height / scale / cell + 2;
    for (var x = 0; x < columns; x++) {
      for (var y = 0; y < rows; y++) {
        canvas
          ..save()
          ..translate(shift + x * cell, shift + y * cell);
        _cell(canvas);
        canvas.restore();
      }
    }
  }

  /// 주사위·카드의 모서리와 하트의 둥근 정도입니다(그림 안의 치수).
  static const Radius _dieCorner = Radius.circular(_die);
  static const Radius _cardCorner = Radius.circular(_card);
  static const Radius _heartCurve = Radius.circular(_heart);
  static const double _die = 13, _card = 8, _heart = 6.5;

  /// 무늬 한 칸입니다. 치수는 시안 그림 그대로입니다.
  void _cell(Canvas canvas) {
    final fill = Paint()..color = piece, hole = Paint()..color = ground;
    canvas
      ..drawRRect(RRect.fromLTRBR(12, 14, 60, 62, _dieCorner), fill)
      ..drawPath(
        Path()
          ..addOval(Rect.fromCircle(center: const Offset(118, 33), radius: 15))
          ..addPolygon(const <Offset>[
            Offset(106, 42),
            Offset(130, 42),
            Offset(141, 69),
            Offset(95, 69),
          ], true),
        fill,
      )
      ..drawRRect(RRect.fromLTRBR(18, 98, 54, 148, _cardCorner), fill)
      ..drawCircle(const Offset(118, 124), 25, fill)
      ..drawCircle(const Offset(118, 124), 13, hole);
    for (final pip in const <Offset>[
      Offset(26, 28),
      Offset(36, 38),
      Offset(46, 48),
    ]) {
      canvas.drawCircle(pip, 5, hole);
    }
    canvas.drawPath(
      Path()
        ..moveTo(36, 133)
        ..lineTo(25, 122)
        ..arcToPoint(const Offset(36, 115), radius: _heartCurve)
        ..arcToPoint(const Offset(47, 122), radius: _heartCurve)
        ..close(),
      hole,
    );
  }

  @override
  bool shouldRepaint(_PiecePainter old) =>
      old.scale != scale || old.piece != piece || old.ground != ground;
}

/// 온몸이 보이는 캐릭터입니다. 칸 아래에 발을 맞춥니다.
class PhoneFigure extends StatelessWidget {
  const PhoneFigure({super.key, required this.characterId, this.laugh = false});

  final String? characterId;
  final bool laugh;

  /// 표정 그림은 둘레에 빈 곳이 있어 그만큼 키워야 크기가 맞습니다.
  static const double _moodZoom = 1.14;
  static const double _moodCell = 288;

  @override
  Widget build(BuildContext context) {
    final character = roomCharacterById(characterId);
    final calm = character.heroAssetPath();
    if (calm == null) {
      return Transform.scale(
        scale: _moodZoom,
        alignment: const Alignment(0, .8),
        child: FittedBox(
          alignment: Alignment.bottomCenter,
          child: CharacterMoodView(
            characterId: character.id,
            size: _moodCell,
            mood: laugh ? CharacterMood.laugh : CharacterMood.happy,
          ),
        ),
      );
    }
    Widget face(String asset, bool shown) => Positioned.fill(
      child: Opacity(
        opacity: shown ? 1 : 0,
        child: Image.asset(
          asset,
          fit: BoxFit.contain,
          alignment: Alignment.bottomCenter,
          filterQuality: FilterQuality.medium,
          gaplessPlayback: true,
          excludeFromSemantics: true,
        ),
      ),
    );
    return Stack(
      children: <Widget>[
        face(calm, !laugh),
        face(character.heroAssetPath(laugh: true)!, laugh),
      ],
    );
  }
}

/// 누르면 눈을 질끈 감고 웃으며 뛰는 캐릭터입니다.
class PhoneLiveFigure extends StatefulWidget {
  const PhoneLiveFigure({
    super.key,
    required this.characterId,
    required this.label,
    this.onTap,
    this.sway = false,
    this.cheer = 0,
  });

  final String? characterId;
  final String label;

  /// 웃는 것과 함께 할 일입니다.
  final VoidCallback? onTap;

  /// 가만히 있을 때 몸을 좌우로 살짝 흔듭니다.
  final bool sway;

  /// 값이 바뀌면 누르지 않아도 한 번 웃습니다.
  final int cheer;

  @override
  State<PhoneLiveFigure> createState() => _PhoneLiveFigureState();
}

class _PhoneLiveFigureState extends State<PhoneLiveFigure>
    with TickerProviderStateMixin {
  late final AnimationController _hop = AnimationController(
    vsync: this,
    duration: PhoneLobbySpec.hop,
  );
  late final AnimationController _sway = AnimationController(
    vsync: this,
    duration: PhoneLobbySpec.sway,
  );
  Timer? _calm;
  bool _laugh = false;

  /// 뛰어오르는 높이(칸 높이의 비율)입니다.
  static const double _height = .06;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!widget.sway || MediaQuery.disableAnimationsOf(context)) {
      _sway.stop();
    } else if (!_sway.isAnimating) {
      _sway.repeat();
    }
  }

  @override
  void didUpdateWidget(PhoneLiveFigure oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.cheer != widget.cheer) _cheer();
  }

  @override
  void dispose() {
    _calm?.cancel();
    _hop.dispose();
    _sway.dispose();
    super.dispose();
  }

  void _cheer() {
    _calm?.cancel();
    setState(() => _laugh = true);
    _calm = Timer(PhoneLobbySpec.laugh, () {
      if (mounted) setState(() => _laugh = false);
    });
    if (!MediaQuery.disableAnimationsOf(context)) {
      unawaited(_hop.forward(from: 0));
    }
  }

  @override
  Widget build(BuildContext context) => MosiPressable(
    onPressed: () {
      _cheer();
      widget.onTap?.call();
    },
    semanticLabel: widget.label,
    builder: (context, pressed) => LayoutBuilder(
      builder: (context, box) => AnimatedBuilder(
        animation: Listenable.merge(<Listenable>[_hop, _sway]),
        child: PhoneFigure(characterId: widget.characterId, laugh: _laugh),
        builder: (context, child) {
          final t = _hop.value;
          final up = t < .62 ? math.sin(t / .62 * math.pi) : 0.0;
          final squash = t > .62 && t < 1
              ? math.sin((t - .62) / .38 * math.pi)
              : 0.0;
          return Transform.translate(
            offset: Offset(0, -up * box.maxHeight * _height),
            child: Transform.rotate(
              angle:
                  math.sin(_sway.value * math.pi * 2) *
                  PhoneLobbySpec.swayAngle,
              alignment: Alignment.bottomCenter,
              child: Transform.scale(
                scaleX: 1 + squash * .07,
                scaleY: 1 - squash * .08,
                alignment: Alignment.bottomCenter,
                child: child,
              ),
            ),
          );
        },
      ),
    ),
  );
}

/// 휴대폰 로비와 방이 함께 쓰는 둥근 단추입니다.
class PhonePill extends StatelessWidget {
  const PhonePill({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.trailing,
    this.height = 62,
    this.fontSize = PhoneLobbySpec.buttonText,
    this.padding = 20,
    this.background,
    this.foreground,
    this.semanticLabel,
    this.expand = true,
    this.radius,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final IconData? trailing;
  final double height;
  final double fontSize;
  final double padding;

  /// 비우면 키 컬러 바탕에 흰 글자입니다.
  final Color? background;
  final Color? foreground;
  final String? semanticLabel;

  /// 끄면 글자 길이만큼만 차지합니다.
  final bool expand;
  final double? radius;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    final color = foreground ?? LobbyProtoStyle.surface;
    return MosiPressable(
      onPressed: onPressed,
      haptic: true,
      semanticLabel: semanticLabel ?? label,
      builder: (context, pressed) => AnimatedScale(
        scale: pressed ? .97 : 1,
        duration: MosiPressable.pressDuration,
        curve: MosiPressable.curve,
        child: AnimatedContainer(
          duration: MosiMotion.of(context, MosiMotion.state),
          width: expand ? double.infinity : null,
          height: m.px(height),
          padding: EdgeInsets.symmetric(horizontal: m.px(padding)),
          decoration: BoxDecoration(
            color: background ?? LobbyProtoStyle.primary,
            borderRadius: BorderRadius.circular(m.px(radius ?? height / 2)),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                if (icon != null) ...<Widget>[
                  Icon(icon, size: m.px(fontSize + 6), color: color),
                  SizedBox(width: m.px(8)),
                ],
                MosiText(
                  label,
                  maxLines: 1,
                  softWrap: false,
                  style: LobbyProtoStyle.text(
                    m.px(fontSize),
                    weight: FontWeight.w700,
                    color: color,
                    locale: Localizations.maybeLocaleOf(context),
                  ),
                ),
                if (trailing != null) ...<Widget>[
                  SizedBox(width: m.px(4)),
                  Icon(trailing, size: m.px(fontSize + 6), color: color),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 이름표입니다. 내 것은 노란색입니다.
class PhoneNameTag extends StatelessWidget {
  const PhoneNameTag({
    super.key,
    required this.name,
    required this.maxWidth,
    this.me = false,
    this.fontSize = PhoneLobbySpec.tagTextCrowd,
  });

  final String name;
  final double maxWidth;
  final bool me;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    return Container(
      constraints: BoxConstraints(maxWidth: m.px(maxWidth)),
      height: m.px(fontSize * 1.64),
      padding: EdgeInsets.symmetric(horizontal: m.px(9)),
      decoration: BoxDecoration(
        color: me ? PhoneLobbySpec.me : LobbyProtoStyle.surface,
        borderRadius: BorderRadius.circular(m.px(fontSize)),
      ),
      child: MosiFitText(
        name,
        style: LobbyProtoStyle.text(
          m.px(fontSize),
          weight: FontWeight.w700,
          locale: Localizations.maybeLocaleOf(context),
        ),
      ),
    );
  }
}

/// 입장 칸의 QR 찍기 표시입니다. 네 모서리와 가운데 네모입니다.
class PhoneScanMark extends StatelessWidget {
  const PhoneScanMark({super.key, required this.size});

  final double size;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(LobbyMetrics.of(context).px(size)),
    painter: const _ScanMarkPainter(LobbyProtoStyle.surface),
  );
}

class _ScanMarkPainter extends CustomPainter {
  const _ScanMarkPainter(this.color);

  final Color color;

  /// 24칸 눈금으로 그린 그림의 모서리 길이입니다.
  static const double _grid = 24;
  static const double _bracket = 2.5, _square = 1.5;
  static const Radius _bracketCorner = Radius.circular(_bracket);
  static const Radius _squareCorner = Radius.circular(_square);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / _grid);
    final line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    for (var turn = 0; turn < 4; turn++) {
      canvas
        ..save()
        ..translate(_grid / 2, _grid / 2)
        ..rotate(turn * math.pi / 2)
        ..translate(-_grid / 2, -_grid / 2)
        ..drawPath(
          Path()
            ..moveTo(3.5, 8.5)
            ..lineTo(3.5, 6)
            ..arcToPoint(const Offset(6, 3.5), radius: _bracketCorner)
            ..lineTo(8.5, 3.5),
          line,
        )
        ..restore();
    }
    canvas.drawRRect(
      RRect.fromLTRBR(8.5, 8.5, 15.5, 15.5, _squareCorner),
      line,
    );
  }

  @override
  bool shouldRepaint(_ScanMarkPainter old) => old.color != color;
}
