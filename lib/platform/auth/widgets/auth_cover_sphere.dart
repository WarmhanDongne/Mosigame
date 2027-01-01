import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:game_kit/core/constants/room_character.dart';
import 'package:project00/platform/home/newgui/common/lobby_cover_art.dart';
import 'package:project00/platform/theme/lobby_prototype_style.dart';

/// 로그인 뒤에서 도는 작은 구체입니다. 태블릿 로비의 구체처럼 게임 표지와
/// 캐릭터가 둥글게 떠 있고, 손으로 돌릴 수 있습니다.
///
/// 시안은 폭 390 · 높이 [designHeight]이며 [scale]로 통째로 키우고 줄입니다.
class AuthCoverSphere extends StatefulWidget {
  const AuthCoverSphere({super.key, required this.scale, this.moving = true});

  final double scale;

  /// 저절로 돌지입니다. 로그인 창이 덮으면 멈춰 배터리를 아낍니다.
  final bool moving;

  /// 시안에서 구체가 차지하는 높이와 구체 중심의 높이입니다.
  static const double designHeight = 520;
  static const double designCenter = 280;

  @override
  State<AuthCoverSphere> createState() => _AuthCoverSphereState();
}

class _AuthCoverSphereState extends State<AuthCoverSphere>
    with SingleTickerProviderStateMixin {
  static const double _tile = 128;
  static const double _radius = 300;
  static const double _perspective = 820;
  static const int _columns = 12;
  static const double _rowDegrees = 28;
  static const double _deg = math.pi / 180;

  /// 저절로 도는 빠르기(초당 각도)와 가만히 있을 때의 기울기입니다.
  static const double _spin = 5;
  static const double _restTilt = -4;

  static const List<String> _games = <String>[
    'final_call',
    'heavy_thirteen',
    'russian_roulette',
    'yut',
    'mafia',
    'strategy_yut',
  ];

  late final Ticker _ticker = createTicker(_tick);

  /// 세 칸마다 캐릭터 하나가 앉고, 줄마다 어긋나 같은 그림이 이웃하지 않습니다.
  late final List<_SphereTile> _tiles = <_SphereTile>[
    for (var row = -1; row <= 1; row++)
      for (var column = 0; column < _columns; column++)
        _SphereTile(
          longitude: column * 360 / _columns * _deg,
          latitude: -row * _rowDegrees * _deg,
          child: (column + row + 3) % 3 == 0
              ? _CharacterTile(
                  roomCharacters[(column ~/ 3 + (row + 1) * 3) %
                      math.min(8, roomCharacters.length)],
                )
              : _CoverTile(_games[(column + (row + 1) * 2) % _games.length]),
        ),
  ];

  final ValueNotifier<int> _frame = ValueNotifier<int>(0);
  Duration _last = Duration.zero;
  double _turn = -8;
  double _tilt = _restTilt;
  double _velocity = 0;
  bool _dragging = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncTicker();
  }

  @override
  void didUpdateWidget(AuthCoverSphere oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncTicker();
  }

  bool get _still => MediaQuery.disableAnimationsOf(context);

  void _syncTicker() {
    final run = widget.moving && !_still;
    if (run == _ticker.isActive) return;
    if (run) {
      _last = Duration.zero;
      _ticker.start();
    } else {
      _ticker.stop();
    }
  }

  void _tick(Duration now) {
    final seconds = math.min(.05, (now - _last).inMicroseconds / 1e6);
    _last = now;
    if (_dragging) return;
    _turn += _spin * seconds + _velocity;
    _velocity *= math.pow(.04, seconds);
    _tilt += (_restTilt - _tilt) * math.min(1, seconds * 2.5);
    _frame.value++;
  }

  void _drag(DragUpdateDetails details) {
    _velocity = details.delta.dx / widget.scale * .24;
    _turn += _velocity;
    _tilt = (_tilt - details.delta.dy / widget.scale * .16).clamp(-26.0, 20.0);
    _frame.value++;
  }

  void _release([Object? _]) {
    _dragging = false;
    if (_still) _velocity = 0;
  }

  @override
  void dispose() {
    _ticker.dispose();
    _frame.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onPanStart: (_) {
        _dragging = true;
        _velocity = 0;
      },
      onPanUpdate: _drag,
      onPanEnd: _release,
      onPanCancel: _release,
      child: RepaintBoundary(
        child: ValueListenableBuilder<int>(
          valueListenable: _frame,
          builder: (context, _, _) => Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: <Widget>[
              for (final tile in _tiles)
                if (_place(tile) case final transform?)
                  Transform(
                    alignment: Alignment.center,
                    transform: transform,
                    child: SizedBox.square(dimension: _tile, child: tile.child),
                  ),
            ],
          ),
        ),
      ),
    ),
  );

  /// 한 칸이 놓일 자리입니다. 뒤로 돌아가 등이 보이면 null입니다.
  Matrix4? _place(_SphereTile tile) {
    final spin = Matrix4.rotationX(_tilt * _deg)
      ..rotateY(_turn * _deg + tile.longitude)
      ..rotateX(tile.latitude);
    // 칸이 바라보는 방향과 눈까지의 방향이 90도 안일 때만 앞면입니다.
    final nx = spin.entry(0, 2), ny = spin.entry(1, 2), nz = spin.entry(2, 2);
    final x = nx * _radius, y = ny * _radius, z = nz * _radius - _radius;
    if (-nx * x - ny * y + nz * (_perspective - z) <= 0) return null;
    return Matrix4.diagonal3Values(widget.scale, widget.scale, 1)
      ..multiply(
        Matrix4.identity()
          ..setEntry(3, 2, -1 / _perspective)
          ..translateByDouble(0, 0, -_radius, 1),
      )
      ..multiply(spin)
      ..translateByDouble(0, 0, _radius, 1);
  }
}

class _SphereTile {
  const _SphereTile({
    required this.longitude,
    required this.latitude,
    required this.child,
  });

  final double longitude;
  final double latitude;
  final Widget child;
}

/// 구체에 놓이는 네모난 판입니다.
class _TileFrame extends StatelessWidget {
  const _TileFrame({
    required this.color,
    required this.border,
    required this.child,
  });

  static const double _radius = 28;

  final Color color;
  final BoxBorder border;
  final Widget child;

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(_radius),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: LobbyProtoStyle.inkA(.12),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Container(
        clipBehavior: Clip.antiAlias,
        foregroundDecoration: BoxDecoration(
          borderRadius: BorderRadius.circular(_radius),
          border: border,
        ),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(_radius),
        ),
        child: child,
      ),
    ),
  );
}

class _CoverTile extends StatelessWidget {
  const _CoverTile(this.gameId);

  final String gameId;

  @override
  Widget build(BuildContext context) => _TileFrame(
    color: LobbyProtoStyle.darkSurface,
    border: Border.all(color: LobbyProtoStyle.surface, width: 3),
    child:
        LobbyCoverArt.of(gameId)?.image.image(fit: BoxFit.cover) ??
        const SizedBox.expand(),
  );
}

class _CharacterTile extends StatelessWidget {
  const _CharacterTile(this.character);

  final RoomCharacter character;

  @override
  Widget build(BuildContext context) => _TileFrame(
    color: LobbyProtoStyle.surface,
    border: Border.all(color: LobbyProtoStyle.border),
    child: Padding(
      padding: const EdgeInsets.all(10),
      child: ClipOval(
        child: Image.asset(character.assetPath, fit: BoxFit.cover),
      ),
    ),
  );
}
