import 'package:game_kit/localization/game_locale.dart';

/// 구글·애플 로그인이 함께 쓰는 Firebase 인증 오류 문구입니다.
///
/// 따로 안내할 말이 없는 코드는 null이며, 로그인 방법마다 자기 문구를 씁니다.
String? firebaseSignInErrorMessage(String code) => switch (code) {
  'network-request-failed' => GameLocale.select(
    ko: '네트워크 연결을 확인한 뒤 다시 시도해 주세요.',
    en: 'Check your network connection and try again.',
    zhHans: '请检查网络连接后重试。',
    zhHant: '請檢查網路連線後再試。',
  ),
  'user-disabled' => GameLocale.select(
    ko: '사용이 중지된 계정입니다. 문의처로 연락해 주세요.',
    en: 'This account has been disabled. Please contact support.',
    zhHans: '此账号已被停用，请联系客服。',
    zhHant: '此帳號已停用，請聯絡客服。',
  ),
  'account-exists-with-different-credential' => GameLocale.select(
    ko: '이 이메일은 다른 로그인 방법으로 가입되어 있습니다. 처음 가입한 방법으로 로그인해 주세요.',
    en: 'This email is registered with another sign-in method. Please use the method you signed up with.',
    zhHans: '此邮箱已通过其他登录方式注册，请使用注册时的方式登录。',
    zhHant: '此電子郵件已透過其他登入方式註冊，請使用註冊時的方式登入。',
  ),
  _ => null,
};
