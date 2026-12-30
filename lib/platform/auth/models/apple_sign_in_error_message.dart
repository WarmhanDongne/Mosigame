import 'package:game_kit/localization/game_locale.dart';
import 'package:project00/platform/auth/models/firebase_sign_in_error_message.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

/// 애플 로그인 실패를 사용자에게 보여 줄 문구로 바꿉니다.
///
/// 사용자가 직접 취소한 경우([AuthorizationErrorCode.canceled])는 오류가
/// 아니므로 호출한 쪽에서 조용히 넘깁니다. 그 밖에는 문구 끝에 짧은 코드를
/// 붙이고, 영어로 된 내부 오류는 화면에 보이지 않습니다.
abstract final class AppleSignInErrorMessage {
  static String fromApple(SignInWithAppleException error) => switch (error) {
    SignInWithAppleNotSupportedException() => GameLocale.select(
      ko: '이 기기에서는 애플 로그인을 쓸 수 없습니다. 다른 방법으로 로그인해 주세요.',
      en: 'Apple sign-in is not available on this device. Try another sign-in method.',
      zhHans: '此设备无法使用 Apple 登录，请使用其他方式登录。',
      zhHant: '此裝置無法使用 Apple 登入，請使用其他方式登入。',
    ),
    // 기기에 Apple 계정이 로그인되어 있지 않을 때도 이 코드로 옵니다.
    SignInWithAppleAuthorizationException(
      code: AuthorizationErrorCode.unknown,
    ) =>
      _withCode(
        GameLocale.select(
          ko: '애플 로그인을 완료하지 못했습니다. 기기 설정에서 Apple 계정에 로그인되어 있는지 확인한 뒤 다시 시도해 주세요.',
          en: 'Apple sign-in could not be completed. Check that you are signed in to your Apple Account in Settings, then try again.',
          zhHans: '无法完成 Apple 登录。请在设备设置中确认已登录 Apple 账户后重试。',
          zhHant: '無法完成 Apple 登入。請在裝置設定中確認已登入 Apple 帳號後再試。',
        ),
        codeOf(error),
      ),
    _ => _withCode(generic, codeOf(error)),
  };

  static String fromFirebase(String code) =>
      firebaseSignInErrorMessage(code) ?? _withCode(generic, code);

  /// 애플이 인증 토큰을 주지 않은 경우입니다.
  static String get missingToken => _withCode(generic, 'missingToken');

  /// 안내 문구와 오류 기록에 남길 짧은 코드입니다.
  static String codeOf(SignInWithAppleException error) => switch (error) {
    SignInWithAppleAuthorizationException(:final code) => code.name,
    SignInWithAppleNotSupportedException() => 'notSupported',
    SignInWithAppleCredentialsException() => 'credentialsError',
    _ => 'unknownError',
  };

  static String get generic => GameLocale.select(
    ko: '애플 로그인을 완료하지 못했습니다. 잠시 후 다시 시도해 주세요.',
    en: 'Apple sign-in could not be completed. Please try again later.',
    zhHans: '无法完成 Apple 登录，请稍后重试。',
    zhHant: '無法完成 Apple 登入，請稍後再試。',
  );

  static String _withCode(String message, String code) => '$message ($code)';
}
