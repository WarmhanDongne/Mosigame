import 'package:flutter/material.dart';
import 'package:game_kit/mosi_ui/mosi_pressable.dart';
import 'package:game_kit/sound/sound_effects.dart';
import 'package:project00/platform/home/newgui/common/lobby_brand.dart';
import 'package:project00/platform/home/newgui/common/lobby_canvas.dart';
import 'package:project00/platform/home/newgui/common/lobby_controls.dart';
import 'package:project00/platform/home/newgui/common/lobby_strings.dart';
import 'package:project00/platform/theme/lobby_prototype_style.dart';
import 'package:qr_flutter/qr_flutter.dart';

/// 로비 맨 위의 줄입니다. 로고 · 메뉴(상점·언어·이용 설명·개인정보) · 방 코드.
///
/// 들어온 사람은 떠다니는 캐릭터로 보이므로 여기에는 따로 그리지 않습니다.
class TabletLobbyTopBar extends StatelessWidget {
  const TabletLobbyTopBar({
    super.key,
    required this.roomCode,
    required this.onStore,
    required this.onLanguage,
    required this.onHowTo,
    required this.onRoom,
    this.onPrivacy,
  });

  final String roomCode;
  final VoidCallback? onStore;
  final VoidCallback onLanguage;
  final VoidCallback onHowTo;
  final VoidCallback onRoom;

  /// 없으면 개인정보 단추를 그리지 않습니다.
  final VoidCallback? onPrivacy;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    return SizedBox(
      height: m.px(64),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: <Widget>[
          LobbyBrandMark(height: 36, label: TabletLobbyText.logoAlt),
          _Menu(
            onStore: onStore,
            onLanguage: onLanguage,
            onHowTo: onHowTo,
            onPrivacy: onPrivacy,
          ),
          _RoomCodeButton(
            key: const ValueKey('lobby-room-code'),
            code: roomCode,
            onPressed: onRoom,
          ),
        ],
      ),
    );
  }
}

class _Menu extends StatelessWidget {
  const _Menu({
    required this.onStore,
    required this.onLanguage,
    required this.onHowTo,
    required this.onPrivacy,
  });

  final VoidCallback? onStore;
  final VoidCallback onLanguage;
  final VoidCallback onHowTo;
  final VoidCallback? onPrivacy;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    return Semantics(
      container: true,
      label: TabletLobbyText.aMenu,
      child: LobbyGlassPanel(
        radius: 24,
        opacity: .82,
        height: 64,
        padding: EdgeInsets.all(m.px(7)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            _MenuItem(
              key: const ValueKey('lobby-menu-store'),
              icon: Icons.shopping_bag_outlined,
              label: TabletLobbyText.store,
              onPressed: onStore,
            ),
            SizedBox(width: m.px(4)),
            _MenuItem(
              key: const ValueKey('lobby-menu-language'),
              icon: Icons.language,
              label: TabletLobbyText.lang,
              onPressed: onLanguage,
            ),
            SizedBox(width: m.px(4)),
            _MenuItem(
              key: const ValueKey('lobby-menu-how'),
              icon: Icons.help_outline_rounded,
              label: TabletLobbyText.how,
              onPressed: onHowTo,
            ),
            if (onPrivacy != null)
              _MenuIcon(
                key: const ValueKey('lobby-menu-privacy'),
                icon: Icons.shield_outlined,
                label: TabletLobbyText.privacyTitle,
                onPressed: onPrivacy,
              ),
            const _MusicToggle(),
          ],
        ),
      ),
    );
  }
}

/// 배경음악을 켜고 끄는 음표 단추입니다. 배경음악 크기 설정을 그대로 씁니다.
class _MusicToggle extends StatelessWidget {
  const _MusicToggle();

  @override
  Widget build(BuildContext context) {
    final sound = SoundEffects.of(context);
    if (sound == null) return const SizedBox.shrink();
    return ListenableBuilder(
      listenable: sound,
      builder: (context, _) {
        final on = sound.bgmVolume > 0;
        return _MenuIcon(
          key: const ValueKey('lobby-menu-music'),
          icon: on ? Icons.music_note_rounded : Icons.music_off_rounded,
          label: on ? TabletLobbyText.musicOff : TabletLobbyText.musicOn,
          on: on,
          onPressed: () =>
              sound.setBgmVolume(on ? 0 : LobbyProtoStyle.musicVolume),
        );
      },
    );
  }
}

/// 글자 없는 네모 단추입니다. 켜져 있으면([on]) 보라로 칠합니다.
class _MenuIcon extends StatelessWidget {
  const _MenuIcon({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.on = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final bool on;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    return Padding(
      padding: EdgeInsets.only(left: m.px(4)),
      child: MosiPressable(
        haptic: true,
        semanticLabel: label,
        onPressed: onPressed,
        builder: (context, pressed) => AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          width: m.px(50),
          height: m.px(50),
          decoration: BoxDecoration(
            color: on ? LobbyProtoStyle.primary : LobbyProtoStyle.primarySoft,
            borderRadius: BorderRadius.circular(m.px(17)),
          ),
          child: Icon(
            icon,
            size: m.px(22),
            color: on ? LobbyProtoStyle.surface : LobbyProtoStyle.primary,
          ),
        ),
      ),
    );
  }
}

class _MenuItem extends StatelessWidget {
  const _MenuItem({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    final locale = Localizations.maybeLocaleOf(context);
    return MosiPressable(
      onPressed: onPressed,
      haptic: true,
      builder: (context, pressed) => Opacity(
        opacity: onPressed == null ? .45 : 1,
        child: Container(
          height: m.px(50),
          padding: EdgeInsets.only(left: m.px(14), right: m.px(18)),
          decoration: BoxDecoration(
            color: pressed ? LobbyProtoStyle.primarySoft : Colors.transparent,
            borderRadius: BorderRadius.circular(m.px(17)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(icon, size: m.px(22), color: LobbyProtoStyle.primary),
              SizedBox(width: m.px(8)),
              Text(
                label,
                style: LobbyProtoStyle.text(
                  m.px(15),
                  weight: FontWeight.w700,
                  locale: locale,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 방 코드와 QR입니다. 멀리서도 읽히게 글자마다 칸을 나누고, 누르면 크게 봅니다.
/// 방이 아직 없으면 더하기만 보입니다.
class _RoomCodeButton extends StatelessWidget {
  const _RoomCodeButton({
    super.key,
    required this.code,
    required this.onPressed,
  });

  final String code;
  final VoidCallback onPressed;

  /// 칸과 QR의 높이입니다.
  static const double _side = 44;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    return MosiPressable(
      onPressed: onPressed,
      haptic: true,
      semanticLabel: code.isEmpty
          ? TabletLobbyText.aAdd
          : '${TabletLobbyText.aAdd} · $code',
      builder: (context, pressed) => AnimatedScale(
        scale: pressed ? .97 : 1,
        duration: MosiPressable.pressDuration,
        curve: MosiPressable.curve,
        child: LobbyGlassPanel(
          radius: 24,
          opacity: .88,
          height: 64,
          padding: EdgeInsets.symmetric(horizontal: m.px(9)),
          child: ExcludeSemantics(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: code.isEmpty
                  ? <Widget>[
                      Icon(
                        Icons.add_rounded,
                        size: m.px(_side),
                        color: LobbyProtoStyle.primary,
                      ),
                    ]
                  : <Widget>[
                      LobbyRoomCodeBoxes(
                        code: code,
                        boxWidth: 32,
                        boxHeight: _side,
                        radius: 11,
                        fontSize: 20,
                      ),
                      SizedBox(width: m.px(18)),
                      SizedBox.square(
                        dimension: m.px(_side),
                        child: QrImageView(
                          data: code,
                          padding: EdgeInsets.zero,
                          eyeStyle: const QrEyeStyle(
                            eyeShape: QrEyeShape.square,
                            color: LobbyProtoStyle.ink,
                          ),
                          dataModuleStyle: const QrDataModuleStyle(
                            dataModuleShape: QrDataModuleShape.square,
                            color: LobbyProtoStyle.ink,
                          ),
                        ),
                      ),
                      SizedBox(width: m.px(7)),
                    ],
            ),
          ),
        ),
      ),
    );
  }
}
