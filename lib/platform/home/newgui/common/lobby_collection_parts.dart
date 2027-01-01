import 'dart:async';

import 'package:flutter/material.dart';
import 'package:game_kit/core/constants/room_character.dart';
import 'package:game_kit/mosi_ui/mosi_pressable.dart';
import 'package:game_kit/mosi_ui/mosi_text.dart';
import 'package:project00/platform/home/newgui/common/lobby_canvas.dart';
import 'package:project00/platform/home/newgui/common/lobby_welcome_strings.dart';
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

/// 홈 카드 왼쪽의 동그란 캐릭터입니다. 아직 얻지 못했거나 보여 줄 것이 없으면
/// [colored]를 꺼서 옅은 회색으로 둡니다.
class LobbyCardFace extends StatelessWidget {
  const LobbyCardFace({
    super.key,
    required this.character,
    required this.colored,
    this.diameter = LobbyCollectionSpec.cardFace,
  });

  final RoomCharacter character;
  final bool colored;

  /// 시안 기준 지름입니다.
  final double diameter;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    return Container(
      width: m.px(diameter),
      height: m.px(diameter),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: colored
            ? LobbyCollectionSpec.tint(character.id)
            : LobbyCollectionSpec.lockedTint,
      ),
      child: LobbyCharacterFace(
        character: character,
        diameter: diameter,
        gray: !colored,
        opacity: colored ? 1 : LobbyCollectionSpec.lockedOpacity,
      ),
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

/// 아래에서 올라오는 시트 맨 위의 손잡이입니다.
class LobbySheetHandle extends StatelessWidget {
  const LobbySheetHandle({super.key});

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    return Container(
      width: m.px(LobbySheetSpec.handleWidth),
      height: m.px(LobbySheetSpec.handleHeight),
      decoration: BoxDecoration(
        color: LobbyProtoStyle.inkA(.18),
        borderRadius: BorderRadius.circular(m.px(3)),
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

/// 화면을 거의 다 덮고 올라오는 긴 시트의 틀입니다(내 정보·도전과제·내 게임).
class LobbyTallSheet extends StatelessWidget {
  const LobbyTallSheet({super.key, required this.child, this.semanticLabel});

  final Widget child;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    final media = MediaQuery.of(context);
    return Semantics(
      scopesRoute: semanticLabel != null,
      namesRoute: semanticLabel != null,
      explicitChildNodes: true,
      label: semanticLabel,
      child: Material(
        type: MaterialType.transparency,
        child: Padding(
          // 키보드가 올라오면 그만큼 위로 밀립니다.
          padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
          child: Container(
            height:
                media.size.height -
                media.padding.top -
                m.px(LobbySheetSpec.top),
            decoration: BoxDecoration(
              color: LobbyProtoStyle.canvasTint,
              borderRadius: BorderRadius.vertical(
                top: Radius.circular(m.px(LobbySheetSpec.radius)),
              ),
              boxShadow: LobbyProtoStyle.floatShadow(m.scale),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// 긴 시트 맨 위의 손잡이·제목·닫기입니다.
class LobbySheetHeader extends StatelessWidget {
  const LobbySheetHeader({
    super.key,
    required this.title,
    required this.closeLabel,
    required this.onClose,
    this.subtitle,
    this.badge,
    this.closeKey,
  });

  final String title;
  final String? subtitle;

  /// 제목 옆 개수 표시입니다(예: `5개`).
  final String? badge;
  final String closeLabel;
  final VoidCallback onClose;
  final Key? closeKey;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    final locale = Localizations.maybeLocaleOf(context);
    final subtitle = this.subtitle, badge = this.badge;
    return Padding(
      padding: m.insets(left: 20, top: 12, right: 20, bottom: 12),
      child: Column(
        children: <Widget>[
          const LobbySheetHandle(),
          SizedBox(height: m.px(8)),
          Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Flexible(
                          child: Semantics(
                            header: true,
                            child: MosiText(
                              title,
                              style: LobbyProtoStyle.text(
                                m.px(24),
                                weight: FontWeight.w900,
                                letterSpacing: m.px(-.5),
                                locale: locale,
                              ),
                            ),
                          ),
                        ),
                        if (badge != null) ...<Widget>[
                          SizedBox(width: m.px(9)),
                          LobbyCountBadge(badge),
                        ],
                      ],
                    ),
                    if (subtitle != null)
                      MosiText(
                        subtitle,
                        style: LobbyProtoStyle.text(
                          m.px(14),
                          color: LobbyProtoStyle.textMuted,
                          locale: locale,
                        ),
                      ),
                  ],
                ),
              ),
              LobbySheetCloseButton(
                key: closeKey,
                label: closeLabel,
                onPressed: onClose,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// `5개` 같은 개수를 담는 둥근 표시입니다.
class LobbyCountBadge extends StatelessWidget {
  const LobbyCountBadge(this.label, {super.key});

  final String label;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    return Container(
      padding: m.insets(left: 11, top: 5, right: 11, bottom: 5),
      decoration: BoxDecoration(
        color: LobbyProtoStyle.primarySoft,
        borderRadius: BorderRadius.circular(m.px(999)),
      ),
      child: MosiText(
        label,
        style: LobbyProtoStyle.text(
          m.px(14),
          weight: FontWeight.w700,
          color: LobbyProtoStyle.primaryDeep,
          locale: Localizations.maybeLocaleOf(context),
        ),
      ),
    );
  }
}

/// 서버에서 목록을 받아 오는 동안의 자리입니다. 오래 걸리면 저절로 다시 하고
/// 있다고 알려, 멈춘 화면처럼 보이지 않게 합니다.
class LobbyLoadingNote extends StatefulWidget {
  const LobbyLoadingNote({super.key});

  /// 이만큼 기다려도 안 오면 안내를 보입니다.
  static const Duration slowAfter = Duration(seconds: 5);

  @override
  State<LobbyLoadingNote> createState() => _LobbyLoadingNoteState();
}

class _LobbyLoadingNoteState extends State<LobbyLoadingNote> {
  bool _slow = false;
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(
      LobbyLoadingNote.slowAfter,
      () => setState(() => _slow = true),
    );
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          CircularProgressIndicator(color: LobbyProtoStyle.primary),
          if (_slow) ...<Widget>[
            SizedBox(height: m.px(16)),
            MosiText(
              LobbyLoadingText.slow,
              textAlign: TextAlign.center,
              style: LobbyProtoStyle.text(
                m.px(15),
                height: 22 / 15,
                color: LobbyProtoStyle.textMuted,
                locale: Localizations.maybeLocaleOf(context),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
