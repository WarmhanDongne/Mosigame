import 'package:flutter/widgets.dart';

/// 플랫폼 화면의 공통 글자·컨트롤 치수 원본입니다.
/// 같은 크기의 용도별 토큰을 한 곳에서 조절하며 화면 좌표/반응형 계산은 화면이 소유합니다.
abstract final class PlatformUiDimensions {
  // 의미 기반 토큰입니다. 기존 숫자 별칭은 호환을 위해 유지하고, 새 화면은
  // 아래 역할명을 사용해 같은 역할의 크기를 함께 조절합니다.
  static const double primaryActionHeight = buttonHeight52;
  static const double compactActionHeight = buttonHeight48;
  static const double sectionTitleSize = text17;
  static const double modalTitleSize = text21;
  static const double bodySize = text14;

  /// 참가 인원 필터와 책 묶음 사이에 유지하는 세로 간격입니다.
  static const double tabletShelfPlayableFilterVerticalGap = 16;

  /// 태블릿 로비의 책 묶음과 아래 게임 이름 사이에 유지하는 세로 간격입니다.
  static const double tabletShelfBookInfoGap = 28;

  /// 태블릿 로비 왼쪽 세로 줄(프로필·언어·상점·도움말)의 치수입니다.
  static const double tabletLobbyRailLogoSize = 38;
  static const double tabletLobbyRailProfileSize = 84;
  static const double tabletLobbyRailProfileSizeCompact = 64;
  static const double tabletLobbyRailProfileRingWidth = 3;
  static const double tabletLobbyRailProfileRingGap = 4;
  static const double tabletLobbyRailIconSize = 44;
  static const double tabletLobbyRailIconBorderWidth = 2;
  static const double tabletLobbyRailProfileGap = 12;
  static const double tabletLobbyRailIconGap = 10;

  /// 왼쪽 줄 바탕 판의 좌우 안쪽 여백과 본문 쪽 테두리 두께입니다.
  static const double tabletLobbyRailSidePadding = 12;
  static const double tabletLobbyRailBorderWidth = 3;

  /// 태블릿 로비 왼쪽 위 로고 메뉴의 치수입니다.
  static const double tabletLogoMenuHeight = 56;
  static const double tabletLogoMenuCaretSize = 24;
  static const double tabletLogoMenuItemHeight = 52;
  static const double tabletLogoMenuIconSlot = 34;
  static const double tabletLogoMenuIconSize = 28;
  static const double tabletLogoMenuTextSize = text18;
  static const double tabletLogoMenuItemGap = 14;

  /// 로고 메뉴 목록이 로고 아래로 떨어지는 거리와 항목이 하나씩 늦게
  /// 나오는 간격입니다.
  static const double tabletLogoMenuDrop = 18;
  static const Duration tabletLogoMenuStagger = Duration(milliseconds: 60);

  /// 버튼과 그 버튼에서 연 말풍선(프로필·언어) 사이 간격입니다.
  static const double lobbyPopoverGap = 16;

  // 휴대폰 첫 실행 프로필 설정 창(닉네임 → 캐릭터)
  static const double profileSetupCardWidth = 358;
  static const EdgeInsets profileSetupDialogPadding = EdgeInsets.all(18);
  static const double profileSetupTitleGridGap = 8;
  static const double profileSetupGridMainAxisGap = 8;
  static const double profileSetupGridCrossAxisGap = 6;
  static const double profileSetupActionGap = 12;
  static const double profileSetupFieldHeight = 64;
  static const double lobbyPopoverMaxAnchorHeight = 160;

  /// ZIP 기반 새 로비의 공용 레이아웃 치수입니다.
  static const double newLobbyHeaderHeight = 48;
  static const double newLobbyHeaderInset = 20;
  static const double newLobbyPillHeight = 44;
  static const double newLobbyPillRadius = 999;
  static const double newLobbyCardRadius = 18;
  static const double newLobbyScannerRadius = 30;
  static const double newLobbyScannerMaxSize = 300;
  static const double newLobbyCodeBoxHeight = 68;
  static const double newLobbyCodeBoxRadius = 18;
  static const double newLobbyActionHeight = 58;

  // 태블릿 신규 로비(구체 갤러리) 공통 치수입니다. 화면 위젯이 임의의
  // 숫자를 반복하지 않고, 시안의 비율을 모든 태블릿 크기에 맞춰 줄여 씁니다.
  static const double newLobbyTabletHeaderHeight = 64;
  static const double newLobbyTabletHeaderInset = 40;
  static const double newLobbyTabletCardSize = 280;
  static const double newLobbyTabletCardRadius = 28;
  static const double newLobbyTabletOrbitRadius = 270;
  static const double newLobbyTabletSummaryHeight = 136;
  static const double newLobbyTabletSummaryRadius = 32;
  static const double newLobbyTabletStartHeight = 80;
  static const double newLobbyTabletMenuRadius = 24;

  /// 휴대폰 홈 헤더의 도움말·언어·프로필 원형 버튼 지름입니다.
  /// 세 컨트롤은 같은 행에서 같은 시각적 무게로 보여야 하므로 이 토큰을
  /// 함께 사용합니다.
  static const double lobbyHeaderCircleDiameter = 40;
  static const double lobbyHeaderIconSize = 24;
  static const double helpIconDiameter = 36;
  static const double helpIconBorderWidth = 1.5;
  static const double helpIconSpacing = 8;
  static const double buttonBorderWidth2 = 2;
  static const double buttonFontSize13 = 13;
  static const double buttonFontSize14 = 14;
  static const double buttonFontSize14_5 = 14.5;
  static const double buttonFontSize15 = 15;
  static const double buttonFontSize16 = 16;
  static const double buttonFontSize17 = 17;
  static const double buttonFontSize18 = 18;
  static const double buttonHeight34 = 34;
  static const double buttonHeight40 = 40;
  static const double buttonHeight42 = 42;
  static const double buttonHeight44 = 44;
  static const double buttonHeight46 = 46;
  static const double buttonHeight48 = 48;
  static const double buttonHeight50 = 50;
  static const double buttonHeight52 = 52;
  static const double buttonHeight54 = 54;
  static const double buttonHeight56 = 56;
  static const double buttonHeight60 = 60;
  static const double buttonRadius10 = 10;
  static const double buttonRadius12 = 12;
  static const double buttonRadius14 = 14;
  static const double buttonRadius16 = 16;
  static const double buttonRadius6 = 6;
  static const double buttonRadius8 = 8;
  static const double buttonRadius999 = 999;
  static const double buttonShadowOffset3 = 3;
  static const double buttonShadowOffset4 = 4;
  static const double buttonShadowOffset5 = 5;
  static const double shadowBlurRadius10 = 10;
  static const double shadowBlurRadius13 = 13;
  static const double shadowBlurRadius14 = 14;
  static const double shadowBlurRadius18 = 18;
  static const double shadowBlurRadius26 = 26;
  static const double shadowBlurRadius60 = 60;
  static const double shadowSpreadRadius1 = 1;
  static const double text10 = 10;
  static const double text10_5 = 10.5;
  static const double text11 = 11;
  static const double text11_5 = 11.5;
  static const double text12 = 12;
  static const double text12_5 = 12.5;
  static const double text13 = 13;
  static const double text13_5 = 13.5;
  static const double text14 = 14;
  static const double text15 = 15;
  static const double text16 = 16;
  static const double text17 = 17;
  static const double text18 = 18;
  static const double text19 = 19;
  static const double text20 = 20;
  static const double text21 = 21;
  static const double text22 = 22;
  static const double text23 = 23;
  static const double text24 = 24;
  static const double text25 = 25;
  static const double text26 = 26;
  static const double text28 = 28;
  static const double text30 = 30;
  static const double text32 = 32;
  static const double text34 = 34;
  static const double text36 = 36;
  static const double text52 = 52;
  static const double text70 = 70;
  static const double text8 = 8;
  static const double text9 = 9;
  static const double text88 = 88;
}
