import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:game_kit/core/constants/room_character.dart';
import 'package:game_kit/mosi_ui/mosi_motion.dart';
import 'package:project00/platform/home/newgui/common/lobby_canvas.dart';
import 'package:project00/platform/theme/lobby_float_tokens.dart';
import 'package:project00/platform/theme/lobby_prototype_style.dart';

/// 프로필에서 고른 캐릭터를 크게 보여 줍니다. 태블릿에서처럼 살짝 떠 있습니다.
class PhoneCharacterPortrait extends StatefulWidget {
  const PhoneCharacterPortrait({super.key, required this.character});

  final RoomCharacter character;

  @override
  State<PhoneCharacterPortrait> createState() => _PhoneCharacterPortraitState();
}

class _PhoneCharacterPortraitState extends State<PhoneCharacterPortrait>
    with SingleTickerProviderStateMixin {
  late final AnimationController _float = AnimationController(
    vsync: this,
    duration: LobbyFloatSpec.portraitCycle,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _float.stop();
    } else if (!_float.isAnimating) {
      _float.repeat();
    }
  }

  @override
  void dispose() {
    _float.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    return AnimatedBuilder(
      animation: _float,
      builder: (context, child) {
        final wave = math.sin(_float.value * math.pi * 2);
        return Transform.translate(
          offset: Offset(0, wave * m.px(LobbyFloatSpec.portraitBob)),
          child: Transform.rotate(
            angle: wave * LobbyFloatSpec.portraitTilt,
            child: child,
          ),
        );
      },
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: LobbyProtoStyle.surface,
          shape: BoxShape.circle,
          boxShadow: <BoxShadow>[
            BoxShadow(color: LobbyProtoStyle.surface, spreadRadius: m.px(5)),
            BoxShadow(color: LobbyProtoStyle.primary, spreadRadius: m.px(8)),
          ],
        ),
        child: AnimatedSwitcher(
          duration: MosiMotion.state,
          switchInCurve: MosiMotion.curve,
          child: Image.asset(
            widget.character.assetPath,
            key: ValueKey<String>(widget.character.id),
            width: m.px(LobbyFloatSpec.portrait),
            height: m.px(LobbyFloatSpec.portrait),
            semanticLabel: widget.character.localizedLabel,
          ),
        ),
      ),
    );
  }
}
