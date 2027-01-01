/// 플랫폼 화면의 공통 글자·컨트롤 치수 원본입니다.
/// 같은 크기의 용도별 토큰을 한 곳에서 조절하며 화면 좌표/반응형 계산은 화면이 소유합니다.
abstract final class PlatformUiDimensions {
  // 의미 기반 토큰입니다. 기존 숫자 별칭은 호환을 위해 유지하고, 새 화면은
  // 아래 역할명을 사용해 같은 역할의 크기를 함께 조절합니다.
  static const double sectionTitleSize = text17;
  static const double bodySize = text14;

  // 휴대폰 첫 실행 프로필 설정 창(닉네임 → 캐릭터)

  // 태블릿 신규 로비(구체 갤러리) 공통 치수입니다. 화면 위젯이 임의의
  // 숫자를 반복하지 않고, 시안의 비율을 모든 태블릿 크기에 맞춰 줄여 씁니다.

  static const double buttonFontSize13 = 13;
  static const double buttonFontSize14 = 14;
  static const double buttonHeight48 = 48;
  static const double buttonShadowOffset3 = 3;
  static const double text10 = 10;
  static const double text12 = 12;
  static const double text13 = 13;
  static const double text14 = 14;
  static const double text15 = 15;
  static const double text16 = 16;
  static const double text17 = 17;
  static const double text18 = 18;
  static const double text22 = 22;
  static const double text24 = 24;
  static const double text25 = 25;
  static const double text26 = 26;
  static const double text30 = 30;
  static const double text8 = 8;
}
