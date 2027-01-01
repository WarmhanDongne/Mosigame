import 'package:flutter/material.dart';
import 'package:game_kit/mosi_ui/mosi_text.dart';
import 'package:project00/platform/home/newgui/common/lobby_canvas.dart';
import 'package:project00/platform/home/newgui/common/lobby_controls.dart';
import 'package:project00/platform/home/newgui/common/lobby_modal.dart';
import 'package:project00/platform/home/newgui/common/lobby_models.dart';
import 'package:project00/platform/home/newgui/common/lobby_strings.dart';
import 'package:project00/platform/theme/lobby_prototype_style.dart';
import 'package:qr_flutter/qr_flutter.dart';

/// 입장 화면입니다. 들어온 사람은 QR 둘레를 도는 대신 자기 캐릭터로 화면을
/// 떠다닙니다(`TabletLobbyFloatLayer`).
class TabletLobbyJoinLayer extends StatelessWidget {
  const TabletLobbyJoinLayer({
    super.key,
    required this.roomCode,
    required this.onPickGame,
  });

  final String roomCode;
  final VoidCallback onPickGame;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    final locale = Localizations.maybeLocaleOf(context);
    return Stack(
      children: <Widget>[
        Positioned(
          left: 0,
          right: 0,
          top: m.px(40),
          child: MosiText(
            TabletLobbyText.joinTitle,
            textAlign: TextAlign.center,
            style: LobbyProtoStyle.text(
              m.px(36),
              weight: FontWeight.w700,
              letterSpacing: m.px(-.8),
              locale: locale,
            ),
          ),
        ),
        // QR은 구의 정면 칸([TabletLobbyQrTile])에 붙어 함께 굴러 옵니다.
        Positioned(
          left: m.px(48),
          top: m.px(746),
          child: Row(
            children: <Widget>[
              MosiText(
                TabletLobbyText.roomCode,
                style: LobbyProtoStyle.text(
                  m.px(15),
                  color: LobbyProtoStyle.textMuted,
                  locale: locale,
                ),
              ),
              SizedBox(width: m.px(10)),
              LobbyRoomCodeBoxes(code: roomCode),
            ],
          ),
        ),
        Positioned(
          right: m.px(48),
          bottom: m.px(32),
          child: LobbyPrimaryButton(
            key: const ValueKey('lobby-pick-game'),
            label: TabletLobbyText.pickGame,
            onPressed: onPickGame,
            horizontalPadding: 34,
          ),
        ),
      ],
    );
  }
}

/// 입장 화면의 QR 칸입니다. 구의 빈 칸과 같은 자리·크기로 구 위에 붙어
/// 있어서, 구가 굴러 멈추면 정면 가운데에 그대로 놓입니다.
class TabletLobbyQrTile extends StatelessWidget {
  const TabletLobbyQrTile({super.key, required this.code});

  final String code;

  /// 칸(280) 안에서 QR이 차지하는 비율입니다(시안 220/280).
  static const double _qrFraction = 220 / 280;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    return DecoratedBox(
      key: const ValueKey('lobby-join-qr'),
      decoration: BoxDecoration(
        color: LobbyProtoStyle.surface,
        borderRadius: BorderRadius.circular(m.px(28)),
        border: Border.all(color: LobbyProtoStyle.primaryA(.14)),
        boxShadow: LobbyProtoStyle.glassShadow(m.scale),
      ),
      child: Center(
        child: FractionallySizedBox(
          widthFactor: _qrFraction,
          heightFactor: _qrFraction,
          child: Semantics(
            label: TabletLobbyText.aQR,
            image: true,
            child: QrImageView(
              data: code,
              padding: EdgeInsets.zero,
              errorCorrectionLevel: QrErrorCorrectLevel.H,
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
        ),
      ),
    );
  }
}

/// 내보내기 확인 창입니다.
class TabletLobbyKickDialog extends StatelessWidget {
  const TabletLobbyKickDialog({
    super.key,
    required this.player,
    required this.onCancel,
    required this.onConfirm,
  });

  final LobbyPlayerView player;
  final VoidCallback onCancel;
  final VoidCallback onConfirm;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    final locale = Localizations.maybeLocaleOf(context);
    return Stack(
      children: <Widget>[
        Positioned.fill(
          child: GestureDetector(
            onTap: onCancel,
            child: ColoredBox(color: LobbyProtoStyle.scrim),
          ),
        ),
        Center(
          child: LobbyModalCardMotion(
            child: Container(
              width: m.px(420),
              padding: EdgeInsets.fromLTRB(
                m.px(28),
                m.px(30),
                m.px(28),
                m.px(24),
              ),
              decoration: BoxDecoration(
                color: LobbyProtoStyle.surfaceA(.96),
                borderRadius: BorderRadius.circular(m.px(28)),
                border: Border.all(color: LobbyProtoStyle.primaryA(.14)),
                boxShadow: <BoxShadow>[
                  BoxShadow(
                    color: LobbyProtoStyle.primaryA(.22),
                    blurRadius: m.px(60),
                    offset: Offset(0, m.px(24)),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  LobbyAvatar(
                    player: player,
                    diameter: 76,
                    ringWidth: 3,
                    ringColor: LobbyProtoStyle.primaryA(.14),
                  ),
                  SizedBox(height: m.px(16)),
                  MosiText(
                    TabletLobbyText.kickQuestion(player.name),
                    textAlign: TextAlign.center,
                    style: LobbyProtoStyle.text(
                      m.px(24),
                      weight: FontWeight.w900,
                      letterSpacing: m.px(-.5),
                      locale: locale,
                    ),
                  ),
                  SizedBox(height: m.px(8)),
                  MosiText(
                    TabletLobbyText.kickDescription(player.name),
                    textAlign: TextAlign.center,
                    style: LobbyProtoStyle.text(
                      m.px(15),
                      color: LobbyProtoStyle.textMuted,
                      height: 1.55,
                      locale: locale,
                    ),
                  ),
                  SizedBox(height: m.px(22)),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: LobbyGhostButton(
                          label: TabletLobbyText.cancel,
                          onPressed: onCancel,
                          height: 56,
                          fontSize: 17,
                          fontWeight: FontWeight.w500,
                          foreground: LobbyProtoStyle.ink,
                          expand: true,
                        ),
                      ),
                      SizedBox(width: m.px(10)),
                      Expanded(
                        child: LobbyPrimaryButton(
                          label: TabletLobbyText.kick,
                          onPressed: onConfirm,
                          height: 56,
                          radius: 16,
                          fontSize: 17,
                          horizontalPadding: 10,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
