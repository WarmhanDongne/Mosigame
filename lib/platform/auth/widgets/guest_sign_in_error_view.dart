import 'package:flutter/material.dart';
import 'package:project00/platform/auth/widgets/auth_design.dart';
import 'package:project00/platform/auth/widgets/auth_landing.dart';
import 'package:project00/platform/auth/widgets/auth_text.dart';
import 'package:project00/platform/home/newgui/common/lobby_canvas.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_lobby_steps.dart';

/// 태블릿이 서버에 연결하지 못했을 때의 카드입니다.
///
/// 태블릿에는 로그인이 없어 계정 버튼을 두지 않습니다. 휴대폰은 로그인 첫 화면이
/// 같은 안내를 보여 줍니다([AuthLanding]).
class GuestSignInErrorView extends StatelessWidget {
  const GuestSignInErrorView({super.key, required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        MosiAuthHeader(title: AuthText.offlineTitle),
        SizedBox(height: m.px(8)),
        AuthBody(AuthText.offlineBody),
        SizedBox(height: m.px(22)),
        PhonePrimaryButton(
          key: const ValueKey('automatic-guest-retry'),
          label: AuthText.retry,
          onPressed: onRetry,
        ),
      ],
    );
  }
}
