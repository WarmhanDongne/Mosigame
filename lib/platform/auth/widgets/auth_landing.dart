import 'package:flutter/material.dart';
import 'package:game_kit/mosi_ui/mosi_pressable.dart';
import 'package:game_kit/mosi_ui/mosi_text.dart';
import 'package:project00/platform/auth/services/auth_service.dart';
import 'package:project00/platform/auth/widgets/auth_text.dart';
import 'package:project00/platform/home/newgui/common/lobby_canvas.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_lobby_steps.dart';
import 'package:project00/platform/theme/lobby_prototype_style.dart';

/// 첫 화면에서 보여 줄 실패입니다. [message]가 없으면 인터넷 연결 문제입니다.
@immutable
class AuthLandingFailure {
  const AuthLandingFailure({this.message});

  /// 인터넷 문제는 서버의 글 대신 정해 둔 안내를 씁니다.
  AuthLandingFailure.from(AuthServiceException error)
    : message = switch (error.code) {
        'network-request-failed' || 'unavailable' => null,
        _ => error.message,
      };

  final String? message;
}

/// 로그인 첫 화면의 아래쪽입니다. 큰 제목, 게스트 버튼, 계정 버튼 줄입니다.
class AuthLanding extends StatelessWidget {
  const AuthLanding({
    super.key,
    required this.accounts,
    required this.onGuest,
    this.failure,
    this.guestFailed = false,
    this.guestBusy = false,
    this.busy = false,
  });

  /// Google·Apple·이메일 버튼([AuthAccountButton])입니다.
  final List<Widget> accounts;
  final VoidCallback onGuest;
  final AuthLandingFailure? failure;

  /// 게스트 시작이 실패했으면 버튼이 '다시 시작하기'가 됩니다.
  final bool guestFailed;
  final bool guestBusy;

  /// 로그인하는 중이라 다른 버튼을 막을지입니다.
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    final locale = Localizations.maybeLocaleOf(context);
    final failure = this.failure;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        AuthHeadline(AuthText.headline),
        SizedBox(height: m.px(8)),
        // 안내가 실패 카드로 바뀌어도 아래 버튼이 움직이지 않게 높이를 맞춥니다.
        ConstrainedBox(
          constraints: BoxConstraints(minHeight: m.px(56)),
          child: Align(
            alignment: Alignment.topLeft,
            heightFactor: 1,
            child: failure != null
                ? AuthFailureCard(failure)
                : MosiText(
                    AuthText.subtitle,
                    style: LobbyProtoStyle.text(
                      m.px(15),
                      height: 1.53,
                      color: LobbyProtoStyle.textBody,
                      locale: locale,
                    ),
                  ),
          ),
        ),
        SizedBox(height: m.px(14)),
        PhonePrimaryButton(
          key: const Key('login-guest-button'),
          label: guestBusy
              ? AuthText.guestBusy
              : guestFailed
              ? AuthText.retry
              : AuthText.guest,
          busy: guestBusy,
          onPressed: busy ? null : onGuest,
        ),
        SizedBox(height: m.px(20)),
        MosiText(
          AuthText.withAccount,
          textAlign: TextAlign.center,
          style: LobbyProtoStyle.text(
            m.px(14),
            weight: FontWeight.w700,
            height: 1.43,
            color: LobbyProtoStyle.textMuted,
            locale: locale,
          ),
        ),
        SizedBox(height: m.px(10)),
        Row(
          children: <Widget>[
            for (final (index, account) in accounts.indexed) ...<Widget>[
              if (index > 0) SizedBox(width: m.px(8)),
              Expanded(child: account),
            ],
          ],
        ),
      ],
    );
  }
}

/// 첫 화면의 큰 두 줄 제목입니다.
class AuthHeadline extends StatelessWidget {
  const AuthHeadline(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    return Semantics(
      header: true,
      child: MosiText(
        text,
        style: LobbyProtoStyle.text(
          m.px(34),
          weight: FontWeight.w900,
          height: 1.265,
          letterSpacing: -m.px(1),
          locale: Localizations.maybeLocaleOf(context),
        ),
      ),
    );
  }
}

/// 실패를 알리는 분홍 카드입니다.
class AuthFailureCard extends StatelessWidget {
  const AuthFailureCard(this.failure, {super.key});

  final AuthLandingFailure failure;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    final locale = Localizations.maybeLocaleOf(context);
    final message = failure.message;
    return Semantics(
      liveRegion: true,
      child: Container(
        constraints: BoxConstraints(minHeight: m.px(56)),
        padding: m.insets(left: 14, top: 8, right: 14, bottom: 8),
        decoration: BoxDecoration(
          color: Color.alphaBlend(
            LobbyProtoStyle.fresh.withValues(alpha: .09),
            LobbyProtoStyle.surface,
          ),
          borderRadius: BorderRadius.circular(m.px(18)),
        ),
        child: Row(
          children: <Widget>[
            Icon(
              message == null
                  ? Icons.wifi_off_rounded
                  : Icons.error_outline_rounded,
              size: m.px(24),
              color: LobbyProtoStyle.fresh,
            ),
            SizedBox(width: m.px(12)),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  MosiText(
                    message ?? AuthText.offlineTitle,
                    style: LobbyProtoStyle.text(
                      m.px(15),
                      weight: FontWeight.w700,
                      height: 1.4,
                      color: LobbyProtoStyle.fresh,
                      locale: locale,
                    ),
                  ),
                  if (message == null)
                    MosiText(
                      AuthText.offlineBody,
                      style: LobbyProtoStyle.text(
                        m.px(13),
                        height: 1.46,
                        color: LobbyProtoStyle.textBody,
                        locale: locale,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Google·Apple·이메일처럼 계정으로 들어가는 버튼입니다.
///
/// [onPressed]가 없으면 눌리지 않습니다. 두 번 눌러 인증이 두 번 시작되면 계정
/// 연결이 꼬이므로, 로그인하는 동안에는 반드시 비웁니다.
class AuthAccountButton extends StatelessWidget {
  const AuthAccountButton({
    super.key,
    required this.label,
    required this.semanticLabel,
    required this.icon,
    required this.onPressed,
    this.busy = false,
  });

  final String label;
  final String semanticLabel;
  final Widget icon;
  final VoidCallback? onPressed;

  /// 이 버튼으로 로그인하는 중이면 그림 대신 도는 표시를 보여 줍니다.
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    return MosiPressable(
      onPressed: busy ? null : onPressed,
      semanticLabel: semanticLabel,
      haptic: true,
      builder: (context, pressed) => AnimatedScale(
        scale: pressed ? .97 : 1,
        duration: MosiPressable.pressDuration,
        curve: MosiPressable.curve,
        child: Opacity(
          opacity: onPressed == null && !busy ? .5 : 1,
          child: Container(
            height: m.px(60),
            padding: m.insets(left: 6, right: 6),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: LobbyProtoStyle.surface,
              borderRadius: BorderRadius.circular(m.px(18)),
              border: Border.all(color: LobbyProtoStyle.border),
              boxShadow: LobbyProtoStyle.glassShadow(m.scale),
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  if (busy)
                    LobbyBusyMark(size: 20, color: LobbyProtoStyle.primary)
                  else
                    icon,
                  SizedBox(width: m.px(8)),
                  MosiText(
                    label,
                    style: LobbyProtoStyle.text(
                      m.px(15),
                      weight: FontWeight.w700,
                      locale: Localizations.maybeLocaleOf(context),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
