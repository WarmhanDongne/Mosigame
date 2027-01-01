import 'dart:async';

import 'package:flutter/material.dart';
import 'package:game_kit/phone/widgets/rotate_hint.dart';
import 'package:project00/platform/home/newgui/common/lobby_canvas.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_room_steps.dart';
import 'package:project00/platform/home/newgui/phone/phone_room_wait_connector.dart';
import 'package:project00/platform/home/room/providers/room_provider.dart';
import 'package:project00/platform/theme/lobby_prototype_style.dart';
import 'package:project00/platform/theme/lobby_motion_tokens.dart';

/// 태블릿이 자리를 맞추고 게임을 여는 동안 휴대폰이 보여 주는 화면입니다.
///
/// 대기 화면([NewGuiPhoneRoomWait])과 같은 바탕·위쪽 줄을 써서 이어져 보입니다.
/// 가로 전용 게임이면 먼저 휴대폰을 눕히라는 안내를 잠깐 보여 줍니다.
class NewGuiPhoneRoomSeat extends StatefulWidget {
  const NewGuiPhoneRoomSeat({
    super.key,
    required this.provider,
    required this.myUid,
    required this.onLeave,
    this.starting = false,
    this.showLandscapeIntro = false,
  });

  final RoomProvider provider;
  final String? myUid;
  final ValueChanged<Rect?> onLeave;

  /// 자리 배치가 끝나고 게임 화면을 여는 중인지입니다.
  final bool starting;
  final bool showLandscapeIntro;

  @override
  State<NewGuiPhoneRoomSeat> createState() => _NewGuiPhoneRoomSeatState();
}

class _NewGuiPhoneRoomSeatState extends State<NewGuiPhoneRoomSeat> {
  static const Duration _introTime = Duration(milliseconds: 2400);
  static const Duration _swap = LobbyMotion.swap;

  /// 누른 뒤 '여기가 내 자리예요'를 보여 주는 시간입니다.
  static const Duration _foundTime = Duration(milliseconds: 2400);

  Timer? _introTimer;
  Timer? _foundTimer;
  bool _found = false;
  late bool _intro = widget.showLandscapeIntro && !widget.starting;

  @override
  void initState() {
    super.initState();
    _scheduleIntro();
  }

  @override
  void didUpdateWidget(NewGuiPhoneRoomSeat oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.starting || !widget.showLandscapeIntro) {
      _introTimer?.cancel();
      _intro = false;
    } else if (!oldWidget.showLandscapeIntro) {
      _intro = true;
      _scheduleIntro();
    }
  }

  void _scheduleIntro() {
    _introTimer?.cancel();
    if (!_intro) return;
    _introTimer = Timer(_introTime, () {
      if (mounted) setState(() => _intro = false);
    });
  }

  /// 태블릿에서 내 캐릭터가 손을 들게 합니다.
  Future<void> _showSeat() async {
    if (_found) return;
    setState(() => _found = true);
    final shown = await widget.provider.showMySeat();
    if (!mounted) return;
    _foundTimer?.cancel();
    if (!shown) {
      setState(() => _found = false);
      return;
    }
    _foundTimer = Timer(_foundTime, () {
      if (mounted) setState(() => _found = false);
    });
  }

  @override
  void dispose() {
    _introTimer?.cancel();
    _foundTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.maybeLocaleOf(context) ?? const Locale('ko');
    final provider = widget.provider;
    final game = provider.selectedGame;
    final landscape =
        MediaQuery.orientationOf(context) == Orientation.landscape;
    final Widget body = _intro
        ? Center(
            key: const Key('phone-seating-rotate-hint'),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: PhoneRotateLandscapeHint(
                color: LobbyProtoStyle.ink,
                accent: LobbyProtoStyle.primary,
              ),
            ),
          )
        : PhoneSeatStep(
            key: Key(
              landscape
                  ? 'phone-seating-landscape-content'
                  : 'phone-seating-portrait-content',
            ),
            game: game == null ? null : phoneLobbyGame(game, locale),
            players: provider.players
                .where((player) => player.isActive && player.isPlayer)
                .map((player) => phoneLobbyPlayer(player, widget.myUid))
                .toList(growable: false),
            roomCode: provider.roomCode ?? '',
            starting: widget.starting,
            found: _found,
            onFindMe: widget.starting ? null : () => unawaited(_showSeat()),
            landscape: landscape,
          );
    // 대기실 route에는 Scaffold가 없으므로 글자 기본 모양을 받을 바탕을 깝니다.
    return Material(
      type: MaterialType.transparency,
      child: LobbyCanvas(
        design: landscape
            ? LobbyProtoStyle.phoneCanvas.flipped
            : LobbyProtoStyle.phoneCanvas,
        builder: (context, metrics) {
          final safe = MediaQuery.paddingOf(context);
          final edge = metrics.px(landscape ? 44 : 20);
          return Stack(
            children: <Widget>[
              Positioned.fill(
                child: AnimatedSwitcher(
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : _swap,
                  child: body,
                ),
              ),
              Positioned(
                left: safe.left > edge ? safe.left : edge,
                right: safe.right > edge ? safe.right : edge,
                top: metrics.px(landscape ? 14 : 54),
                height: metrics.px(48),
                child: PhoneRoomBar(onLeave: widget.onLeave),
              ),
            ],
          );
        },
      ),
    );
  }
}
