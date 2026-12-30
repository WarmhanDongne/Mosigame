import 'package:flutter/material.dart';
import 'package:game_kit/mosi_ui/mosi_pressable.dart';
import 'package:game_kit/mosi_ui/mosi_text.dart';
import 'package:project00/platform/home/newgui/common/lobby_canvas.dart';
import 'package:project00/platform/home/newgui/common/lobby_models.dart';
import 'package:project00/platform/home/newgui/common/lobby_party.dart';
import 'package:project00/platform/theme/lobby_prototype_style.dart';

/// 시안이 쓰는 보라색 큰 버튼입니다(시작·구매하기·다음·완료).
class LobbyPrimaryButton extends StatelessWidget {
  const LobbyPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.trailingIcon,
    this.height = 64,
    this.radius = 20,
    this.fontSize = 19,
    this.horizontalPadding = 30,
    this.letterSpacing,
    this.fontWeight = FontWeight.w700,
    this.semanticLabel,
    this.enabled = true,
    this.color,
  });

  final String label;
  final VoidCallback? onPressed;
  final Widget? icon;
  final Widget? trailingIcon;

  /// 바탕색입니다. 비우면 보라입니다(되돌릴 수 없는 동작은 빨강).
  final Color? color;
  final double height;
  final double radius;
  final double fontSize;
  final double horizontalPadding;
  final double? letterSpacing;
  final FontWeight fontWeight;
  final String? semanticLabel;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    final active = enabled && onPressed != null;
    return MosiPressable(
      onPressed: active ? onPressed : null,
      semanticLabel: semanticLabel,
      haptic: true,
      builder: (context, pressed) => AnimatedScale(
        scale: pressed ? .97 : 1,
        duration: MosiPressable.pressDuration,
        curve: MosiPressable.curve,
        child: Container(
          height: m.px(height),
          padding: EdgeInsets.symmetric(horizontal: m.px(horizontalPadding)),
          decoration: BoxDecoration(
            color: active
                ? (color ?? LobbyProtoStyle.primary)
                : LobbyProtoStyle.primaryA(.35),
            borderRadius: BorderRadius.circular(m.px(radius)),
            boxShadow: active
                ? LobbyProtoStyle.tintShadow(
                    color ?? LobbyProtoStyle.primary,
                    m.scale,
                  )
                : const <BoxShadow>[],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              if (icon != null) ...<Widget>[icon!, SizedBox(width: m.px(10))],
              MosiText(
                label,
                style: LobbyProtoStyle.text(
                  m.px(fontSize),
                  weight: fontWeight,
                  color: LobbyProtoStyle.surface,
                  letterSpacing: letterSpacing == null
                      ? null
                      : m.px(letterSpacing!),
                ),
              ),
              if (trailingIcon != null) ...<Widget>[
                SizedBox(width: m.px(8)),
                trailingIcon!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// 연보라 테두리의 보조 버튼입니다(설명 보기·취소).
class LobbyGhostButton extends StatelessWidget {
  const LobbyGhostButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.height = 44,
    this.radius = 16,
    this.fontSize = 15,
    this.horizontalPadding = 16,
    this.semanticLabel,
    this.expand = false,
    this.fontWeight = FontWeight.w700,
    this.foreground,
  });

  final String label;
  final VoidCallback? onPressed;
  final Widget? icon;
  final double height;
  final double radius;
  final double fontSize;
  final double horizontalPadding;
  final String? semanticLabel;
  final bool expand;
  final FontWeight fontWeight;
  final Color? foreground;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    final color = foreground ?? LobbyProtoStyle.primary;
    return MosiPressable(
      onPressed: onPressed,
      semanticLabel: semanticLabel,
      haptic: true,
      builder: (context, pressed) => AnimatedScale(
        scale: pressed ? .97 : 1,
        duration: MosiPressable.pressDuration,
        curve: MosiPressable.curve,
        child: Container(
          height: m.px(height),
          width: expand ? double.infinity : null,
          padding: EdgeInsets.symmetric(horizontal: m.px(horizontalPadding)),
          decoration: BoxDecoration(
            color: LobbyProtoStyle.primaryA(.06),
            borderRadius: BorderRadius.circular(m.px(radius)),
            border: Border.all(color: LobbyProtoStyle.borderStrong),
          ),
          child: Row(
            mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              if (icon != null) ...<Widget>[icon!, SizedBox(width: m.px(6))],
              MosiText(
                label,
                style: LobbyProtoStyle.text(
                  m.px(fontSize),
                  weight: fontWeight,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 유리 느낌의 작은 알약 버튼입니다(대기실·언어·나가기).
class LobbyPillButton extends StatelessWidget {
  const LobbyPillButton({
    super.key,
    required this.child,
    this.onPressed,
    this.height = 48,
    this.horizontalPadding = 16,
    this.semanticLabel,
    this.borderColor,
    this.borderWidth = 1,
    this.background,
  });

  final Widget child;
  final VoidCallback? onPressed;
  final double height;
  final double horizontalPadding;
  final String? semanticLabel;
  final Color? borderColor;
  final double borderWidth;
  final Color? background;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    final body = Container(
      height: m.px(height),
      padding: EdgeInsets.symmetric(horizontal: m.px(horizontalPadding)),
      decoration: BoxDecoration(
        color: background ?? LobbyProtoStyle.surfaceA(.82),
        borderRadius: BorderRadius.circular(m.px(999)),
        border: Border.all(
          color: borderColor ?? LobbyProtoStyle.border,
          width: borderWidth,
        ),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: <Widget>[child]),
    );
    if (onPressed == null) return body;
    return MosiPressable(
      onPressed: onPressed,
      semanticLabel: semanticLabel,
      haptic: true,
      builder: (context, pressed) => AnimatedScale(
        scale: pressed ? .97 : 1,
        duration: MosiPressable.pressDuration,
        curve: MosiPressable.curve,
        child: body,
      ),
    );
  }
}

/// 설명 넘기기에 쓰는 동그란 화살표 버튼입니다.
class LobbyCircleButton extends StatelessWidget {
  const LobbyCircleButton({
    super.key,
    required this.icon,
    required this.onPressed,
    this.semanticLabel,
    this.diameter = 48,
  });

  final IconData icon;
  final VoidCallback? onPressed;
  final String? semanticLabel;
  final double diameter;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    final enabled = onPressed != null;
    return Opacity(
      opacity: enabled ? 1 : .35,
      child: MosiPressable(
        onPressed: onPressed,
        semanticLabel: semanticLabel,
        builder: (context, pressed) => Container(
          width: m.px(diameter),
          height: m.px(diameter),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: LobbyProtoStyle.surfaceA(.9),
            border: Border.all(color: LobbyProtoStyle.primaryA(.16)),
          ),
          child: Icon(icon, size: m.px(20), color: LobbyProtoStyle.primary),
        ),
      ),
    );
  }
}

/// 유리판입니다. 상단 메뉴·요약 바·모달이 모두 이 모양을 씁니다.
class LobbyGlassPanel extends StatelessWidget {
  const LobbyGlassPanel({
    super.key,
    required this.child,
    this.radius = 24,
    this.opacity = .9,
    this.padding,
    this.shadow,
    this.bordered = true,
    this.fill,
    this.width,
    this.height,
  });

  final Widget child;
  final double radius;
  final double opacity;
  final EdgeInsets? padding;
  final List<BoxShadow>? shadow;
  final bool bordered;
  final Color? fill;
  final double? width;
  final double? height;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    return Container(
      width: width == null ? null : m.px(width!),
      height: height == null ? null : m.px(height!),
      padding: padding,
      decoration: LobbyProtoStyle.glass(
        m.scale,
        radius: radius,
        opacity: opacity,
        bordered: bordered,
        fill: fill,
        shadow: shadow,
      ),
      child: child,
    );
  }
}

/// 방 코드를 한 글자씩 보여 주는 칸입니다.
class LobbyRoomCodeBoxes extends StatelessWidget {
  const LobbyRoomCodeBoxes({
    super.key,
    required this.code,
    this.boxWidth = 40,
    this.boxHeight = 48,
    this.radius = 12,
    this.fontSize = 22,
    this.gap = 5,
  });

  final String code;
  final double boxWidth;
  final double boxHeight;
  final double radius;
  final double fontSize;
  final double gap;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        for (var i = 0; i < code.length; i++) ...<Widget>[
          if (i > 0) SizedBox(width: m.px(gap)),
          Container(
            width: m.px(boxWidth),
            height: m.px(boxHeight),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: LobbyProtoStyle.primaryA(.08),
              borderRadius: BorderRadius.circular(m.px(radius)),
            ),
            child: MosiText(
              code[i],
              style: LobbyProtoStyle.text(
                m.px(fontSize),
                weight: FontWeight.w900,
                color: LobbyProtoStyle.primary,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// 사람 한 명의 동그란 캐릭터 그림입니다.
///
/// 내보내기 확인·자리 배치·휴대폰 참여자 목록이 모두 이 위젯을 씁니다.
class LobbyAvatar extends StatelessWidget {
  const LobbyAvatar({
    super.key,
    required this.player,
    required this.diameter,
    this.ringWidth = 0,
    this.ringColor,
    this.showAwayBadge = false,
    this.awayBadgeSize = 16,
  });

  final LobbyPlayerView player;

  /// 시안 기준 지름입니다.
  final double diameter;
  final double ringWidth;
  final Color? ringColor;

  /// 연결이 끊긴 사람에게 주황 점을 붙일지입니다.
  final bool showAwayBadge;
  final double awayBadgeSize;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    final side = m.px(diameter);
    final ring = ringColor ?? LobbyProtoStyle.surface;
    Widget image = Container(
      width: side,
      height: side,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        image: DecorationImage(
          image: AssetImage(player.characterAsset),
          fit: BoxFit.cover,
        ),
        boxShadow: <BoxShadow>[
          if (ringWidth > 0)
            BoxShadow(color: ring, spreadRadius: m.px(ringWidth)),
        ],
      ),
    );
    if (player.offline) {
      image = Opacity(
        opacity: .55,
        child: ColorFiltered(
          colorFilter: const ColorFilter.matrix(<double>[
            0.2126, 0.7152, 0.0722, 0, 0, //
            0.2126, 0.7152, 0.0722, 0, 0, //
            0.2126, 0.7152, 0.0722, 0, 0, //
            0, 0, 0, 1, 0,
          ]),
          child: image,
        ),
      );
    }
    image = LobbyPartyHatOn(
      show: player.birthday,
      diameter: side,
      child: image,
    );
    if (!showAwayBadge || !player.offline) return image;
    return Stack(
      clipBehavior: Clip.none,
      children: <Widget>[
        image,
        Positioned(
          right: -m.px(2),
          bottom: -m.px(2),
          child: Container(
            width: m.px(awayBadgeSize),
            height: m.px(awayBadgeSize),
            decoration: BoxDecoration(
              color: LobbyProtoStyle.away,
              shape: BoxShape.circle,
              border: Border.all(
                color: LobbyProtoStyle.surface,
                width: m.px(2),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// 언어 한 줄입니다. 태블릿과 휴대폰이 같은 모양을 씁니다.
class LobbyLanguageTile extends StatelessWidget {
  const LobbyLanguageTile({
    super.key,
    required this.option,
    required this.selected,
    required this.onPressed,
    this.height = 56,
  });

  final LobbyLanguageOption option;
  final bool selected;
  final VoidCallback onPressed;
  final double height;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    return MosiPressable(
      onPressed: onPressed,
      haptic: true,
      builder: (context, pressed) => Container(
        height: m.px(height),
        padding: EdgeInsets.symmetric(horizontal: m.px(16)),
        decoration: BoxDecoration(
          color: selected
              ? LobbyProtoStyle.primaryA(.08)
              : LobbyProtoStyle.surface,
          borderRadius: BorderRadius.circular(m.px(16)),
          border: Border.all(
            color: selected
                ? LobbyProtoStyle.primary
                : LobbyProtoStyle.inkA(.1),
            width: m.px(selected ? 2 : 1),
          ),
        ),
        child: Row(
          children: <Widget>[
            Container(
              width: m.px(36),
              height: m.px(36),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: LobbyProtoStyle.inkA(.06),
                shape: BoxShape.circle,
              ),
              child: MosiText(
                option.short,
                style: LobbyProtoStyle.text(m.px(13), weight: FontWeight.w700),
              ),
            ),
            SizedBox(width: m.px(12)),
            Expanded(
              child: MosiText(
                option.label,
                style: LobbyProtoStyle.text(
                  m.px(17),
                  weight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ),
            if (selected)
              Icon(
                Icons.check_rounded,
                size: m.px(22),
                color: LobbyProtoStyle.primary,
              ),
          ],
        ),
      ),
    );
  }
}

/// 게임의 인원과 시간을 아이콘과 함께 한 줄로 보여 줍니다.
///
/// 태블릿의 고른 게임 카드와 휴대폰 대기 화면이 같은 모양을 씁니다.
class LobbyGameMeta extends StatelessWidget {
  const LobbyGameMeta({
    super.key,
    required this.players,
    required this.minutes,
    this.size = 20,
  });

  final String players;
  final String minutes;

  /// 시안 기준 글자 크기입니다. 아이콘과 간격도 이 값을 따릅니다.
  final double size;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        ..._item(context, m, Icons.group_outlined, players),
        SizedBox(width: m.px(size)),
        ..._item(context, m, Icons.schedule, minutes),
      ],
    );
  }

  List<Widget> _item(
    BuildContext context,
    LobbyMetrics m,
    IconData icon,
    String label,
  ) => <Widget>[
    Icon(icon, size: m.px(size), color: LobbyProtoStyle.primary),
    SizedBox(width: m.px(size * .3)),
    MosiText(
      label,
      style: LobbyProtoStyle.text(
        m.px(size),
        weight: FontWeight.w700,
        color: LobbyProtoStyle.metaText,
        locale: Localizations.maybeLocaleOf(context),
      ),
    ),
  ];
}
