import 'package:flutter/material.dart';
import 'package:game_kit/localization/game_locale.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:project00/platform/auth/widgets/auth_design.dart';
import 'package:project00/platform/theme/platform_paints.dart';

/// 자동으로 하던 익명 인증이 실패했을 때의 화면입니다.
class GuestSignInErrorView extends StatelessWidget {
  const GuestSignInErrorView({
    super.key,
    required this.message,
    required this.onRetry,
    required this.onUseExistingAccount,
  }) : _forTablet = false;

  /// 로그인이 없는 태블릿에서는 연결 문제로만 알리고 계정 버튼을 두지 않습니다.
  GuestSignInErrorView.tablet({super.key, required this.onRetry})
    : _forTablet = true,
      onUseExistingAccount = null,
      message = GameLocale.select(
        ko: '인터넷 연결을 확인한 뒤 다시 시도해 주세요.',
        en: 'Check your internet connection and try again.',
        zhHans: '请检查网络连接后重试。',
        zhHant: '請檢查網路連線後再試。',
      );

  final String message;
  final VoidCallback onRetry;
  final VoidCallback? onUseExistingAccount;
  final bool _forTablet;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      MosiAuthHeader(
        title: _forTablet
            ? GameLocale.select(
                ko: '서버에 연결하지 못했습니다',
                en: 'Could not connect',
                zhHans: '无法连接服务器',
                zhHant: '無法連線到伺服器',
              )
            : GameLocale.select(
                ko: '게스트로 시작하기',
                en: 'Continue as guest',
                zhHans: '以访客身份开始',
                zhHant: '以訪客身分開始',
              ),
      ),
      const SizedBox(height: 20),
      MosiNotice(message: message),
      const SizedBox(height: 20),
      MosiButton(
        key: const ValueKey('automatic-guest-retry'),
        label: '다시 시도'.localized,
        expand: true,
        background: PlatformPaints.resolve(
          MosiColorTheme.of(context),
          MosiColors.lime,
        ),
        foreground: PlatformPaints.resolve(
          MosiColorTheme.of(context),
          MosiColors.ink,
        ),
        onPressed: onRetry,
      ),
      if (onUseExistingAccount != null) ...[
        const SizedBox(height: 12),
        MosiButton(
          key: const ValueKey('automatic-guest-existing-login'),
          label: GameLocale.select(
            ko: '기존 계정으로 로그인',
            en: 'Sign in to an existing account',
            zhHans: '登录现有账号',
            zhHant: '登入現有帳號',
          ),
          expand: true,
          background: PlatformPaints.resolve(
            MosiColorTheme.of(context),
            MosiColors.white,
          ),
          foreground: PlatformPaints.resolve(
            MosiColorTheme.of(context),
            MosiColors.navy,
          ),
          onPressed: onUseExistingAccount,
        ),
      ],
    ],
  );
}
