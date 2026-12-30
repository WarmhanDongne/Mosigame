import 'package:flutter/material.dart';
import 'package:game_kit/core/constants/room_character.dart';
import 'package:game_kit/mosi_ui/mosi_pressable.dart';
import 'package:project00/platform/home/newgui/common/lobby_canvas.dart';
import 'package:project00/platform/theme/lobby_collection_tokens.dart';
import 'package:project00/platform/theme/lobby_modal_tokens.dart';
import 'package:project00/platform/theme/lobby_prototype_style.dart';

/// 캐릭터 얼굴입니다. 잠겨 있으면 색을 빼고 흐리게 그립니다.
class LobbyCharacterFace extends StatelessWidget {
  const LobbyCharacterFace({
    super.key,
    required this.character,
    required this.diameter,
    this.opacity = 1,
    this.gray = false,
  });

  final RoomCharacter character;

  /// 시안 기준 지름입니다.
  final double diameter;
  final double opacity;
  final bool gray;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    Widget image = Image.asset(
      character.assetPath,
      width: m.px(diameter),
      height: m.px(diameter),
      excludeFromSemantics: true,
    );
    if (gray) {
      image = ColorFiltered(
        colorFilter: LobbyCollectionSpec.gray,
        child: image,
      );
    }
    return AnimatedOpacity(
      opacity: opacity,
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : LobbyCollectionSpec.reveal,
      child: image,
    );
  }
}

/// 휴대폰 위쪽 줄의 동그란 아이콘 버튼입니다(도전과제·상점).
class LobbyRoundIconButton extends StatelessWidget {
  const LobbyRoundIconButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.badge = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;

  /// 새로 할 일이 있으면 빨간 점을 붙입니다.
  final bool badge;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    final side = m.px(LobbyModalSpec.touchTarget);
    return MosiPressable(
      onPressed: onPressed,
      semanticLabel: label,
      haptic: true,
      builder: (context, pressed) => AnimatedScale(
        scale: pressed ? .94 : 1,
        duration: MosiPressable.pressDuration,
        child: Stack(
          clipBehavior: Clip.none,
          children: <Widget>[
            Container(
              width: side,
              height: side,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: LobbyProtoStyle.surfaceA(.88),
                border: Border.all(color: LobbyProtoStyle.border),
              ),
              child: Icon(icon, size: m.px(21), color: LobbyProtoStyle.ink),
            ),
            if (badge)
              Positioned(
                right: -m.px(1),
                top: -m.px(1),
                child: Container(
                  width: m.px(14),
                  height: m.px(14),
                  decoration: BoxDecoration(
                    color: LobbyProtoStyle.fresh,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: LobbyProtoStyle.surface,
                      width: m.px(2),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// 시트를 닫는 동그란 버튼입니다.
class LobbySheetCloseButton extends StatelessWidget {
  const LobbySheetCloseButton({
    super.key,
    required this.label,
    required this.onPressed,
  });

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    return MosiPressable(
      onPressed: onPressed,
      semanticLabel: label,
      builder: (context, pressed) => Container(
        width: m.px(LobbySheetSpec.closeSize),
        height: m.px(LobbySheetSpec.closeSize),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: LobbyProtoStyle.primaryA(.08),
          shape: BoxShape.circle,
        ),
        child: Icon(
          Icons.close_rounded,
          size: m.px(22),
          color: LobbyProtoStyle.ink,
        ),
      ),
    );
  }
}

/// 화면 아래에 잠깐 뜨는 검은 알림입니다. [message]가 비면 사라집니다.
class LobbyToast extends StatelessWidget {
  const LobbyToast({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    return IgnorePointer(
      child: AnimatedSwitcher(
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : LobbyModalMotionSpec.exit,
        child: message.isEmpty
            ? const SizedBox.shrink()
            : Semantics(
                key: ValueKey<String>(message),
                liveRegion: true,
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: m.px(18),
                    vertical: m.px(12),
                  ),
                  decoration: BoxDecoration(
                    color: LobbyProtoStyle.ink,
                    borderRadius: BorderRadius.circular(m.px(16)),
                    boxShadow: LobbyProtoStyle.cardShadow(m.scale),
                  ),
                  child: Text(
                    message,
                    textAlign: TextAlign.center,
                    style: LobbyProtoStyle.text(
                      m.px(14),
                      weight: FontWeight.w700,
                      color: LobbyProtoStyle.surface,
                      locale: Localizations.maybeLocaleOf(context),
                    ),
                  ),
                ),
              ),
      ),
    );
  }
}
