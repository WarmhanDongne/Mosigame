import 'package:game_kit/localization/game_locale.dart';

/// 로그인·회원가입 화면의 문구입니다(디자인 캔버스 '로그인').
abstract final class AuthText {
  /// 첫 화면 제목입니다.
  static String get headline => GameLocale.select(
    ko: '모이면\n시작하는 게임',
    en: 'Get together,\nstart playing',
    zhHans: '聚在一起\n就能开玩',
    zhHant: '聚在一起\n就能開玩',
  );
  static String get subtitle => GameLocale.select(
    ko: '게스트로 먼저 놀고, 계정은 나중에 연결해도 돼요',
    en: 'Play as a guest now and link an account later',
    zhHans: '先以访客身份玩，之后再关联账号也可以',
    zhHant: '先以訪客身分玩，之後再連結帳號也可以',
  );
  static String get guest => GameLocale.select(
    ko: '게스트로 바로 시작',
    en: 'Start as a guest',
    zhHans: '以访客身份开始',
    zhHant: '以訪客身分開始',
  );
  static String get guestBusy => GameLocale.select(
    ko: '게스트로 들어가는 중',
    en: 'Signing in as a guest',
    zhHans: '正在以访客身份进入',
    zhHant: '正在以訪客身分進入',
  );

  /// 연결에 실패한 뒤의 게스트 버튼입니다.
  static String get retry => GameLocale.select(
    ko: '다시 시작하기',
    en: 'Try again',
    zhHans: '重新开始',
    zhHant: '重新開始',
  );
  static String get withAccount => GameLocale.select(
    ko: '계정으로 로그인',
    en: 'Sign in with an account',
    zhHans: '用账号登录',
    zhHant: '用帳號登入',
  );
  static String get mail =>
      GameLocale.select(ko: '이메일', en: 'Email', zhHans: '邮箱', zhHant: '電子郵件');
  static String get google => GameLocale.select(
    ko: 'Google 계정으로 로그인',
    en: 'Sign in with Google',
    zhHans: '用 Google 登录',
    zhHant: '用 Google 登入',
  );
  static String get apple => GameLocale.select(
    ko: 'Apple 계정으로 로그인',
    en: 'Sign in with Apple',
    zhHans: '用 Apple 登录',
    zhHant: '用 Apple 登入',
  );
  static String get mailLogin => GameLocale.select(
    ko: '이메일로 로그인',
    en: 'Sign in with email',
    zhHans: '用邮箱登录',
    zhHant: '用電子郵件登入',
  );
  static String get offlineTitle => GameLocale.select(
    ko: '서버에 연결하지 못했어요',
    en: 'Couldn\'t reach the server',
    zhHans: '无法连接服务器',
    zhHant: '無法連線到伺服器',
  );
  static String get offlineBody => GameLocale.select(
    ko: '인터넷 연결을 확인한 뒤 다시 시작해 주세요',
    en: 'Check your internet connection and try again',
    zhHans: '请检查网络连接后重新开始',
    zhHant: '請檢查網路連線後重新開始',
  );
  static String get signInTitle => GameLocale.select(
    ko: '이메일로 로그인',
    en: 'Sign in with email',
    zhHans: '用邮箱登录',
    zhHant: '用電子郵件登入',
  );
  static String get email =>
      GameLocale.select(ko: '이메일', en: 'Email', zhHans: '邮箱', zhHant: '電子郵件');
  static String get emailHint => GameLocale.select(
    ko: '이메일 주소',
    en: 'Email address',
    zhHans: '邮箱地址',
    zhHant: '電子郵件地址',
  );
  static String get domains => GameLocale.select(
    ko: '이메일 주소 뒷부분 고르기',
    en: 'Choose an email domain',
    zhHans: '选择邮箱后缀',
    zhHant: '選擇電子郵件後綴',
  );
  static String get password =>
      GameLocale.select(ko: '비밀번호', en: 'Password', zhHans: '密码', zhHant: '密碼');
  static String get showPassword => GameLocale.select(
    ko: '비밀번호 보기',
    en: 'Show password',
    zhHans: '显示密码',
    zhHant: '顯示密碼',
  );
  static String get hidePassword => GameLocale.select(
    ko: '비밀번호 숨기기',
    en: 'Hide password',
    zhHans: '隐藏密码',
    zhHant: '隱藏密碼',
  );
  static String get signIn =>
      GameLocale.select(ko: '로그인', en: 'Sign in', zhHans: '登录', zhHant: '登入');
  static String get signInBusy => GameLocale.select(
    ko: '로그인하는 중',
    en: 'Signing in',
    zhHans: '正在登录',
    zhHant: '正在登入',
  );
  static String get forgot => GameLocale.select(
    ko: '비밀번호 찾기',
    en: 'Forgot password',
    zhHans: '找回密码',
    zhHant: '找回密碼',
  );
  static String get signUp =>
      GameLocale.select(ko: '회원가입', en: 'Sign up', zhHans: '注册', zhHant: '註冊');
  static String get emailIncomplete => GameLocale.select(
    ko: '이메일 주소를 끝까지 적어 주세요',
    en: 'Enter your full email address',
    zhHans: '请输入完整的邮箱地址',
    zhHant: '請輸入完整的電子郵件地址',
  );
  static String get passwordMissing => GameLocale.select(
    ko: '비밀번호를 적어 주세요',
    en: 'Enter your password',
    zhHans: '请输入密码',
    zhHant: '請輸入密碼',
  );
  static String get credentialsWrong => GameLocale.select(
    ko: '이메일이나 비밀번호가 맞지 않아요',
    en: 'That email or password is not right',
    zhHans: '邮箱或密码不正确',
    zhHant: '電子郵件或密碼不正確',
  );
  static String get resetBody => GameLocale.select(
    ko: '가입한 이메일로 재설정 링크를 보내 드려요',
    en: 'We\'ll email you a link to set a new password',
    zhHans: '我们会把重设密码的链接发送到你的注册邮箱',
    zhHant: '我們會把重設密碼的連結寄到你註冊的電子郵件',
  );
  static String get resetSend => GameLocale.select(
    ko: '링크 보내기',
    en: 'Send link',
    zhHans: '发送链接',
    zhHant: '傳送連結',
  );
  static String get sending => GameLocale.select(
    ko: '보내는 중',
    en: 'Sending',
    zhHans: '正在发送',
    zhHant: '正在傳送',
  );
  static String get sentTitle => GameLocale.select(
    ko: '메일을 보냈어요',
    en: 'Email sent',
    zhHans: '邮件已发送',
    zhHant: '郵件已傳送',
  );
  static String get sentBody => GameLocale.select(
    ko: '메일에 있는 링크를 열어 비밀번호를 새로 정해 주세요',
    en: 'Open the link in the email to set a new password',
    zhHans: '请打开邮件中的链接重设密码',
    zhHant: '請開啟郵件中的連結重設密碼',
  );
  static String get resend => GameLocale.select(
    ko: '메일 다시 보내기',
    en: 'Send again',
    zhHans: '重新发送邮件',
    zhHant: '重新傳送郵件',
  );
  static String get backToSignIn => GameLocale.select(
    ko: '로그인으로 돌아가기',
    en: 'Back to sign in',
    zhHans: '返回登录',
    zhHant: '返回登入',
  );
  static String get createTitle => GameLocale.select(
    ko: '계정 만들기',
    en: 'Create account',
    zhHans: '创建账号',
    zhHant: '建立帳號',
  );
  static String get rules => GameLocale.select(
    ko: '비밀번호 조건',
    en: 'Password rules',
    zhHans: '密码要求',
    zhHant: '密碼要求',
  );
  static String get ruleMet =>
      GameLocale.select(ko: '채움', en: 'met', zhHans: '已满足', zhHant: '已符合');
  static String get ruleUnmet =>
      GameLocale.select(ko: '아직', en: 'not yet', zhHans: '未满足', zhHant: '未符合');
  static String get passwordAgain => GameLocale.select(
    ko: '비밀번호 한 번 더',
    en: 'Password again',
    zhHans: '再输入一次密码',
    zhHant: '再輸入一次密碼',
  );
  static String get passwordsMatch => GameLocale.select(
    ko: '비밀번호가 같아요',
    en: 'Passwords match',
    zhHans: '两次密码一致',
    zhHant: '兩次密碼一致',
  );
  static String get passwordsDiffer => GameLocale.select(
    ko: '비밀번호가 서로 달라요',
    en: 'Passwords are different',
    zhHans: '两次密码不一致',
    zhHant: '兩次密碼不一致',
  );
  static String get createSend => GameLocale.select(
    ko: '인증 메일 받기',
    en: 'Get verification email',
    zhHans: '获取验证邮件',
    zhHant: '取得驗證郵件',
  );
  static String get creating => GameLocale.select(
    ko: '계정을 만드는 중',
    en: 'Creating your account',
    zhHans: '正在创建账号',
    zhHant: '正在建立帳號',
  );
  static String get verifyTitle => GameLocale.select(
    ko: '메일함을 확인해 주세요',
    en: 'Check your inbox',
    zhHans: '请查看邮箱',
    zhHant: '請查看信箱',
  );
  static String get verifyBody => GameLocale.select(
    ko: '메일에 있는 링크를 누르면 가입이 끝나요',
    en: 'Tap the link in the email to finish signing up',
    zhHans: '点击邮件中的链接即可完成注册',
    zhHant: '點擊郵件中的連結即可完成註冊',
  );
  static String get verifyWaiting => GameLocale.select(
    ko: '인증을 기다리는 중',
    en: 'Waiting for verification',
    zhHans: '正在等待验证',
    zhHant: '正在等待驗證',
  );
  static String get back =>
      GameLocale.select(ko: '뒤로', en: 'Back', zhHans: '返回', zhHant: '返回');
  static String get close =>
      GameLocale.select(ko: '닫기', en: 'Close', zhHans: '关闭', zhHant: '關閉');
  static String resendIn(int seconds) => GameLocale.select(
    ko: '$seconds초 뒤에 다시 보낼 수 있어요',
    en: 'You can send again in $seconds s',
    zhHans: '$seconds 秒后可以重新发送',
    zhHant: '$seconds 秒後可以重新傳送',
  );

  /// 글자 수·영문·숫자·특수문자 순서의 비밀번호 조건입니다.
  static List<String> get passwordRules => <String>[
    GameLocale.select(
      ko: '6자 이상',
      en: '6+ characters',
      zhHans: '至少 6 位',
      zhHant: '至少 6 位',
    ),
    GameLocale.select(ko: '영문', en: 'Letter', zhHans: '字母', zhHant: '字母'),
    GameLocale.select(ko: '숫자', en: 'Number', zhHans: '数字', zhHant: '數字'),
    GameLocale.select(ko: '특수문자', en: 'Symbol', zhHans: '符号', zhHant: '符號'),
  ];
}
