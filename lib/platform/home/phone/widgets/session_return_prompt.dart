import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:game_kit/characters/character_mood.dart';
import 'package:game_kit/characters/character_top_art.dart';
import 'package:game_kit/core/constants/room_character.dart';
import 'package:game_kit/mosi_ui/mosi_pressable.dart';
import 'package:game_kit/mosi_ui/mosi_text.dart';
import 'package:project00/gen/assets.gen.dart';
import 'package:project00/platform/home/newgui/common/lobby_brand.dart';
import 'package:project00/platform/home/newgui/common/lobby_canvas.dart';
import 'package:project00/platform/home/newgui/common/lobby_strings.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_lobby_steps.dart';
import 'package:project00/platform/theme/lobby_prototype_style.dart';

/// 앱을 다시 켰을 때 있던 그룹으로 돌아갈지 묻습니다(디자인 캔버스 '다시 켰을 때').
///
/// 친구들이 둘러앉은 탁자에 내 자리만 비어 있고, 돌아가기를 누르면 내 캐릭터가
/// 그 자리에 올라옵니다. 진행 중이던 게임은 묻지 않고 바로 이어 열므로 이 화면은
/// 대기실에서만 나옵니다. 태블릿은 자기 방으로 묻지 않고 돌아가므로 쓰지 않습니다.
///
/// **서버에 쓰기 전에 묻습니다.** `restorePlayerRoom()`은 참가자 노드를 되살리고
/// heartbeat를 시작합니다. 묻기도 전에 부르면 사용자가 거절해도 이미 방에 들어가
/// 있게 됩니다. 그래서 `detectRestorableSession()`으로 판정만 먼저 합니다.
class SessionReturnPrompt extends StatefulWidget {
  const SessionReturnPrompt({
    super.key,
    required this.onReturn,
    required this.onDecline,
    this.isBusy = false,
    this.failed = false,
    this.roomCode,
    this.characterId,
  });

  final VoidCallback onReturn;
  final VoidCallback onDecline;

  /// 요청이 서버로 가 있는 중입니다.
  final bool isBusy;

  /// 방금 돌아가기에 실패했습니다.
  final bool failed;
  final String? roomCode;

  /// 그 방에서 쓰던 내 캐릭터입니다.
  final String? characterId;

  /// 캐릭터가 자리에 다 올라오는 데 걸리는 시간입니다. 부르는 쪽은 이만큼은
  /// 기다렸다가 다음 화면을 엽니다.
  static const Duration seating = Duration(milliseconds: 700);

  @override
  State<SessionReturnPrompt> createState() => _SessionReturnPromptState();
}

class _SessionReturnPromptState extends State<SessionReturnPrompt> {
  /// 지금 기다리는 요청이 돌아가기인지입니다. 나가는 중에는 앉지 않습니다.
  bool _returning = false;

  @override
  void didUpdateWidget(SessionReturnPrompt oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isBusy && !widget.isBusy) _returning = false;
  }

  void _return() {
    setState(() => _returning = true);
    widget.onReturn();
  }

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: SystemUiOverlayStyle.dark,
    child: Scaffold(
      backgroundColor: LobbyProtoStyle.canvasTint,
      body: LobbyCanvas(
        design: LobbyProtoStyle.phoneCanvas,
        builder: (context, m) => SafeArea(child: _content(m)),
      ),
    ),
  );

  Widget _content(LobbyMetrics m) => Padding(
    padding: m.insets(top: 10, bottom: 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Padding(padding: m.insets(left: 20, right: 20), child: _header(m)),
        SizedBox(height: m.px(12)),
        // 탁자는 화면 양 끝까지 씁니다.
        Expanded(child: _scene()),
        SizedBox(height: m.px(14)),
        Padding(padding: m.insets(left: 24, right: 24), child: _text(m)),
        SizedBox(height: m.px(24)),
        Padding(padding: m.insets(left: 20, right: 20), child: _buttons(m)),
      ],
    ),
  );

  Widget _header(LobbyMetrics m) {
    final code = widget.roomCode;
    return SizedBox(
      height: m.px(48),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: <Widget>[
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: LobbyBrandMark(height: 26),
            ),
          ),
          SizedBox(width: m.px(8)),
          if (code != null && code.isNotEmpty) _RoomCodePill(code: code),
        ],
      ),
    );
  }

  Widget _scene() => FittedBox(
    child: _TableScene(
      characterId: widget.characterId,
      seated: _returning && widget.isBusy,
    ),
  );

  Widget _text(LobbyMetrics m) {
    final locale = Localizations.maybeLocaleOf(context);
    final failed = widget.failed && !widget.isBusy;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        MosiText(
          RoomReturnText.title,
          style: LobbyProtoStyle.text(
            m.px(34),
            weight: FontWeight.w900,
            height: 43 / 34,
            letterSpacing: m.px(-1),
            locale: locale,
          ),
        ),
        SizedBox(height: m.px(10)),
        Semantics(
          liveRegion: failed,
          child: MosiText(
            failed ? RoomReturnText.failed : RoomReturnText.body,
            style: LobbyProtoStyle.text(
              m.px(16),
              height: 25 / 16,
              weight: failed ? FontWeight.w700 : FontWeight.w500,
              color: failed ? LobbyProtoStyle.fresh : LobbyProtoStyle.textBody,
              locale: locale,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buttons(LobbyMetrics m) {
    final busy = widget.isBusy;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        PhonePrimaryButton(
          key: const ValueKey('session-return-accept'),
          label: busy && _returning
              ? RoomReturnText.returning
              : RoomReturnText.back,
          busy: busy && _returning,
          onPressed: busy ? null : _return,
        ),
        SizedBox(height: m.px(4)),
        MosiPressable(
          key: const ValueKey('session-return-decline'),
          onPressed: busy ? null : widget.onDecline,
          semanticLabel: RoomReturnText.leave,
          builder: (context, pressed) => Container(
            height: m.px(48),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: pressed ? LobbyProtoStyle.primaryA(.06) : null,
              borderRadius: BorderRadius.circular(m.px(16)),
            ),
            child: Opacity(
              opacity: busy ? .4 : 1,
              child: MosiText(
                busy && !_returning
                    ? RoomReturnText.leaving
                    : RoomReturnText.leave,
                maxLines: 1,
                style: LobbyProtoStyle.text(
                  m.px(16),
                  weight: FontWeight.w700,
                  color: LobbyProtoStyle.textBody,
                  locale: Localizations.maybeLocaleOf(context),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// 오른쪽 위의 방 코드입니다.
class _RoomCodePill extends StatelessWidget {
  const _RoomCodePill({required this.code});

  final String code;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    final locale = Localizations.maybeLocaleOf(context);
    return Container(
      height: m.px(44),
      padding: m.insets(left: 14, right: 14),
      decoration: BoxDecoration(
        color: LobbyProtoStyle.surface,
        borderRadius: BorderRadius.circular(m.px(22)),
        border: Border.all(color: LobbyProtoStyle.primaryA(.12)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          MosiText(
            TabletLobbyText.roomCode,
            style: LobbyProtoStyle.text(
              m.px(13),
              color: LobbyProtoStyle.textBody,
              locale: locale,
            ),
          ),
          SizedBox(width: m.px(6)),
          MosiText(
            code,
            style: LobbyProtoStyle.text(
              m.px(15),
              weight: FontWeight.w700,
              letterSpacing: m.px(2),
            ),
          ),
        ],
      ),
    );
  }
}

/// 친구들이 둘러앉은 탁자와 그 뒤의 내 자리입니다. 시안 치수로 그리고 바깥에서
/// 화면에 맞춥니다.
class _TableScene extends StatefulWidget {
  const _TableScene({required this.characterId, required this.seated});

  final String? characterId;
  final bool seated;

  @override
  State<_TableScene> createState() => _TableSceneState();
}

class _TableSceneState extends State<_TableScene>
    with TickerProviderStateMixin {
  static const Size _size = Size(390, 414);

  /// 탁자 그림 위에 이름표가 놓일 만큼 비워 둔 높이입니다.
  static const double _head = 36;

  late final AnimationController _seat = AnimationController(
    vsync: this,
    duration: SessionReturnPrompt.seating,
    value: widget.seated ? 1 : 0,
  );
  late final AnimationController _wait = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _wait.stop();
    } else if (!_wait.isAnimating) {
      _wait.repeat();
    }
  }

  @override
  void didUpdateWidget(_TableScene oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.seated == oldWidget.seated) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _seat.value = widget.seated ? 1 : 0;
    } else if (widget.seated) {
      _seat.forward(from: 0);
    } else {
      _seat.reverse();
    }
  }

  @override
  void dispose() {
    _seat.dispose();
    _wait.dispose();
    super.dispose();
  }

  String get _character =>
      roomCharacterById(widget.characterId ?? roomCharacters.first.id).id;

  /// 내 캐릭터가 이미 앉아 있는 친구와 겹치면 친구를 바꾼 그림을 씁니다.
  AssetGenImage get _table => switch (_character) {
    'hedgehog' => Assets.images.guide.roomReturnPuzzle,
    'kindbear' => Assets.images.guide.roomReturnChip,
    _ => Assets.images.guide.roomReturn,
  };

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.maybeLocaleOf(context);
    return ExcludeSemantics(
      child: SizedBox.fromSize(
        size: _size,
        child: AnimatedBuilder(
          animation: Listenable.merge(<Listenable>[
            _seat,
            _wait,
            CharacterTopArt.instance,
          ]),
          builder: (context, table) {
            final wave = (1 - math.cos(_wait.value * math.pi * 2)) / 2;
            final empty = (1 - _seat.value * 4).clamp(0.0, 1.0);
            return Stack(
              clipBehavior: Clip.none,
              children: <Widget>[
                Positioned.fill(
                  child: CustomPaint(
                    painter: _SeatPainter(
                      characterId: _character,
                      rise: _seat.value,
                      empty: empty * (.62 + .38 * wave),
                    ),
                  ),
                ),
                table!,
                if (empty > 0)
                  Positioned(
                    left: 0,
                    width: _SeatPainter.center * 2,
                    top: -5 * wave,
                    child: Opacity(
                      opacity: empty,
                      child: Center(child: _seatTag(locale)),
                    ),
                  ),
              ],
            );
          },
          child: Positioned(
            left: 0,
            top: _head,
            width: _size.width,
            height: _size.height - _head,
            child: _table.image(fit: BoxFit.fill),
          ),
        ),
      ),
    );
  }

  Widget _seatTag(Locale? locale) => Container(
    height: 30,
    padding: const EdgeInsets.symmetric(horizontal: 13),
    decoration: BoxDecoration(
      color: LobbyProtoStyle.ink,
      borderRadius: BorderRadius.circular(15),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        MosiText(
          RoomReturnText.mySeat,
          maxLines: 1,
          style: LobbyProtoStyle.text(
            14,
            weight: FontWeight.w700,
            color: LobbyProtoStyle.surface,
            locale: locale,
          ),
        ),
      ],
    ),
  );
}

/// 탁자 뒤의 빈자리(캐릭터 모양 테두리)와 올라오는 캐릭터를 그립니다.
class _SeatPainter extends CustomPainter {
  _SeatPainter({
    required this.characterId,
    required this.rise,
    required this.empty,
  });

  final String characterId;
  final double rise;
  final double empty;

  /// 시안에서 내 자리의 가로 가운데와 발이 닿는 높이입니다.
  static const double center = 187;
  static const double _foot = 159;
  static const double _unit = 193 / CharacterTopArt.cellUnits;

  /// 탁자 뒤에 숨어 있을 때 내려가 있는 거리입니다.
  static const double _hidden = 150;
  static const double _outline = 2;

  void _paint(Canvas canvas, Offset shift) => CharacterTopArt.instance.paint(
    canvas,
    characterId: characterId,
    foot: const Offset(center, _foot) + shift,
    unit: _unit,
    mood: CharacterMood.happy,
  );

  /// 한 색으로 칠합니다. 유리처럼 비치는 부분도 꽉 채워 안쪽 무늬가 안 보입니다.
  void _tinted(Canvas canvas, Size size, Color color, VoidCallback paint) {
    canvas.saveLayer(
      Offset.zero & size,
      Paint()
        ..colorFilter = ColorFilter.matrix(<double>[
          0, 0, 0, 0, color.r * 255, //
          0, 0, 0, 0, color.g * 255, //
          0, 0, 0, 0, color.b * 255, //
          0, 0, 0, 6, 0,
        ]),
    );
    paint();
    canvas.restore();
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (empty > 0) {
      canvas.saveLayer(
        Offset.zero & size,
        Paint()..color = Colors.black.withValues(alpha: empty),
      );
      _tinted(canvas, size, LobbyProtoStyle.primary, () {
        for (var i = 0; i < 12; i++) {
          _paint(canvas, Offset.fromDirection(i * math.pi / 6, _outline));
        }
      });
      _tinted(
        canvas,
        size,
        LobbyProtoStyle.primarySoft,
        () => _paint(canvas, Offset.zero),
      );
      canvas.restore();
    }
    if (rise > 0) {
      final up = const Cubic(.3, 1.55, .5, 1).transform(rise);
      _paint(canvas, Offset(0, _hidden * (1 - up)));
    }
  }

  @override
  bool shouldRepaint(_SeatPainter old) => true;
}
