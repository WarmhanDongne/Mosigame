import 'package:flutter/material.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';

/// 외부 서비스 로고는 앱 키 컬러와 별도입니다.
abstract final class PlatformBrandColors {
  static const googleRed = Color(0xFFEA4335);
  static const googleYellow = Color(0xFFFBBC05);
  static const googleGreen = Color(0xFF34A853);
  static const googleBlue = Color(0xFF4285F4);
}

/// 플랫폼 UI가 색상 원본값이 아니라 의미를 전달할 때 사용하는 역할입니다.
/// 국기·브랜드·게임 일러스트처럼 고유 색을 가진 그림은 이 경계를 거치지
/// 않고 원본 색을 유지합니다.
enum PlatformPaintRole {
  primary,
  primaryStrong,
  surface,
  surfaceMuted,
  text,
  textMuted,
  border,
  accent,
  success,
  warning,
  danger,
  dangerSoft,
  scrim,
}

/// 기존 플랫폼 시안의 원본 색상. 화면은 resolve로 역할 팔레트를 받습니다.
abstract final class PlatformPaints {
  /// ZIP 프로토타입 로비에서 공유하는 시각 토큰입니다.
  static const lobbyCanvas = Color(0xFFF7F5FF);
  static const lobbySurface = Color(0xFFFFFFFF);
  static const lobbyText = Color(0xFF1E1B2E);
  static const lobbyTextMuted = Color(0xA81E1B2E);
  static const lobbyPrimary = Color(0xFF5B47E0);
  static const lobbyPrimarySoft = Color(0xFFEEEAFE);
  static const lobbyBorder = Color(0x1F5B47E0);
  static const lobbyShadow = Color(0x1F5B47E0);
  static const lobbyDarkSurface = Color(0xFF1E1B2E);
  static const lobbyCameraSurface = Color(0xFF4A5470);

  /// 자리 비움(연결 끊김) 표시와 새로 들어온 사람 배지입니다. 시안 고정색입니다.
  static const lobbyAway = Color(0xFFF2A93B);
  static const lobbyAwayText = Color(0xFF8A5200);
  static const lobbyFresh = Color(0xFFC81E33);

  /// 고른 게임 요약의 인원·시간 글자색입니다.
  static const lobbyMetaText = Color(0xFF4A4660);

  // 새 로비 팝업(디자인 캔버스 '모달 새 디자인')의 알림 색입니다.
  static const lobbyNoticeWarm = Color(0xFFFFF1D6);
  static const lobbyNoticeRose = Color(0xFFFDE8EF);
  static const lobbyMaintenanceText = Color(0xFF9A5B00);
  static const lobbyPrimaryDeep = Color(0xFF4B37C9);

  // '내 정보' 시트: 연결됨·통계 켜짐 표시와 Google 표시 색입니다.
  static const lobbySuccess = Color(0xFF1F9D61);
  static const lobbySuccessText = Color(0xFF1F7A50);
  static const lobbySuccessSoft = Color(0xFFE7F6EE);
  static const lobbyGoogle = Color(0xFF4285F4);

  /// 해금·상점 캐릭터의 바탕색입니다. 얼굴 그림의 동그라미와 같은 색이라 함께
  /// 바꿔야 합니다. 아직 풀지 않은 캐릭터는 [lobbyLockedTint]를 씁니다.
  static const lobbyLockedTint = Color(0xFFE9E7F2);
  static const lobbyCharacterTints = <String, Color>{
    'dubaicookie': Color(0xFFE4F0CC),
    'bubbletea': Color(0xFFF3E6DA),
    'tteokbokki': Color(0xFFFFDCCB),
    'pudding': Color(0xFFFFF3BF),
    'donut': Color(0xFFFFE1EE),
    'onigiri': Color(0xFFE9ECEF),
    'icepop': Color(0xFFD8F7F0),
    'macaron': Color(0xFFE8E2FF),
    'eiffel': Color(0xFFFFE0E6),
    'pyramid': Color(0xFFFFF0BE),
    'pisa': Color(0xFFD9EBFF),
    'moai': Color(0xFFDDE3EA),
    'bigben': Color(0xFFFBE3CC),
    'liberty': Color(0xFFD3F5E8),
    'windmill': Color(0xFFDDF1C9),
    'cheomseongdae': Color(0xFFE4DEFF),
  };

  /// 이용 설명 카드의 고정 일러스트 색입니다. 키 컬러로 바꾸지 않습니다.
  static const lobbyGuideTable = Color(0xFFE8D7BC);
  static const lobbyGuideScreen = Color(0xFFF4F6FF);
  static const lobbyGuideBoard = Color(0xFF2F6FD0);
  static const lobbyGuideCard = Color(0xFF2E8B57);
  static const lobbyGuideCardEdge = Color(0xFFF2EADB);
  static const lobbyGuideTurn = Color(0xFFE0243A);
  static const authDanger = Color(0xFFA82E40);
  static const authDangerSoft = Color(0xFFFDE7EA);
  static const authSuccess = Color(0xFF4C8A1E);
  static const authSuccessSoft = Color(0xFFEAF6DA);
  static const authSuccessText = Color(0xFF2F5E10);
  static const blackAlpha33 = Color(0x33000000);
  static const blackAlpha99 = Color(0x99000000);
  static const blackAlphaB3 = Color(0xB3000000);
  static const blackAlphaBF = Color(0xBF000000);
  static const bookBlue = Color(0xFFC8D0E6);
  static const bookCream = Color(0xFFF3EEE2);
  static const bookGreen = Color(0xFFC9DACD);
  static const bookLavender = Color(0xFFD9D1EE);
  static const bookNeutral = Color(0xFFDAD6CC);
  static const bookPeach = Color(0xFFEBCFC3);
  static const bookPink = Color(0xFFE2C9DD);
  static const bookSand = Color(0xFFE9DCC0);
  static const bookYellow = Color(0xFFEFE5B0);
  static const brandDeepAlpha00 = Color(0x003A22C8);
  static const brandDeepAlphaF2 = Color(0xF23A22C8);
  static const brandSoft = Color(0xFFD9D3FF);
  static const codeDangerSoft = Color(0xFFFFE4E8);
  static const codeWarningSoft = Color(0xFFFFF3C4);
  static const codeWarningText = Color(0xFF9C8C1E);
  static const divider = Color(0xFFE4E1EE);
  static const exitPaper = Color(0xFFFFF8F5);
  static const guideDevice = Color(0xFF2A2825);

  /// 첫 실행 안내 그림의 태블릿 화면은 기기 표면으로 고정합니다.
  /// 특별일 키 컬러가 바뀌어도 휴대폰 화면과 구분되는 검정 화면을 유지합니다.
  static const guideTabletScreen = Color(0xFF111111);
  static const guideRoom = Color(0xFF6B53F4);
  static const highlightGold = Color(0xFFFFD54A);
  static const highlightGoldAlpha00 = Color(0x00FFD54A);
  static const highlightGoldAlpha38 = Color(0x38FFD54A);
  static const ink = Color(0xFF111111);
  static const modalInkAlpha8C = Color(0x8C08061A);
  static const muted = Color(0xFF8C8AA8);
  static const mutedStrong = Color(0xFF4A4766);
  static const navyAlpha24 = Color(0x240E0A3D);
  static const navyAlpha66 = Color(0x660E0A3D);
  static const navyAlpha8C = Color(0x8C0E0A3D);
  static const navyAlphaE6 = Color(0xE60E0A3D);
  static const noticeBrand = Color(0xFF5B4BC4);
  static const noticeDark = Color(0xFF1E1840);
  static const noticeDarkAlpha24 = Color(0x241E1840);
  static const noticeInk = Color(0xFF0B0920);
  static const noticeInkAlpha73 = Color(0x730B0920);
  static const noticeInkAlpha80 = Color(0x800B0920);
  static const noticeMuted = Color(0xFFA9A2CC);
  static const noticeSoft = Color(0xFFC8C1EC);
  static const noticeWarningSoft = Color(0xFFFFF6D6);
  static const profileBrand = Color(0xFF7D66FF);

  /// 프로필 이미지 에셋 바깥의 여백 프레임입니다. 이미지 자체 색상이나
  /// 특별일 키 컬러가 프레임으로 번지지 않도록 투명하게 유지합니다.
  static const profileAvatarFrame = Color(0x00000000);
  static const profileDanger = Color(0xFFC2283C);
  static const profileDangerDeep = Color(0xFF7E1020);
  static const profileSky = Color(0xFF7FD4FF);
  static const profileWarningSoft = Color(0xFFFFF8C7);
  static const roomActionDanger = Color(0xFFE72D42);
  static const roomBrandSoft = Color(0xFFE2DBFD);
  static const roomDanger = Color(0xFFC91F3B);
  static const roomDangerLight = Color(0xFFFF6B62);
  static const roomDangerSoft = Color(0xFFFFD0D8);
  static const roomSuccess = Color(0xFF3FAE5A);
  static const saleRed = Color(0xFFFF0000);
  static const saleSoft = Color(0xFFFF8A8A);
  static const scannerInside = Color(0xFF1B1650);
  static const shelfEdge = Color(0xFFE2C48F);
  static const shelfGold = Color(0xFFF2D58F);
  static const shelfGoldAlpha55 = Color(0x55F2D58F);
  static const shelfWall = Color(0xFFE9DFCC);
  static const shelfWood = Color(0xFF6E4B28);
  static const shelfWoodDeep = Color(0xFF5A3E1E);
  static const shelfWoodHighlight = Color(0xFFCDA873);
  static const shelfWoodLight = Color(0xFFC99A5B);
  static const startupBrand = Color(0xFF5B47E0);
  static const storeBrandDeep = Color(0xFF1E1470);
  static const storeCoral = Color(0xFFD45349);
  static const storeCoralAlpha77 = Color(0x77D45349);
  static const storeDanger = Color(0xFFFF4D4D);
  static const storeDangerAlpha40 = Color(0x40FF4D4D);
  static const storeDangerDeep = Color(0xFF3A1418);
  static const storeGold = Color(0xFFFFC400);
  static const storeGoldAlpha2E = Color(0x2EFFC400);
  static const storeHighlight = Color(0xFFFBF8F0);
  static const storeInk = Color(0xFF0A0D12);
  static const storeInkAlpha33 = Color(0x330A0D12);
  static const storeInkAlpha8C = Color(0x8C0A0D12);
  static const storeInkAlphaC7 = Color(0xC70A0D12);
  static const storeInkAlphaEB = Color(0xEB0A0D12);
  static const storeMuted = Color(0xFF9AA6B5);
  static const storeNavy = Color(0xFF151E58);
  static const storePanel = Color(0xFF1E242C);
  static const storePanelBlue = Color(0xFF1E2A3A);
  static const storePanelMuted = Color(0xFF1F2A3A);
  static const storePaper = Color(0xFFE8EEF5);
  static const storeRaised = Color(0xFF10131A);
  static const storeSlate = Color(0xFF24314A);
  static const storeSoft = Color(0xFFC9D2DD);
  static const storeSuccess = Color(0xFF39754C);
  static const waitingBrand = Color(0xFF2B1E6B);

  /// 휴대폰 대기실에 그리는 태블릿은 플랫폼 키 컬러와 별도인 기기 아트입니다.
  /// 특별일 테마가 활성화돼도 몸체·화면·그림자는 검정 계열을 유지합니다.
  static const waitingTabletFrame = Color(0xFF1B1B1F);
  static const waitingTabletScreen = Color(0xFF111111);
  static const waitingTabletShadow = Color(0xFF08061A);
  static const waitingMuted = Color(0xFFBDB7D9);
  static const whiteAlpha12 = Color(0x12FFFFFF);
  static const whiteAlpha14 = Color(0x14FFFFFF);
  static const whiteAlpha1F = Color(0x1FFFFFFF);
  static const whiteAlpha22 = Color(0x22FFFFFF);
  static const whiteAlpha26 = Color(0x26FFFFFF);
  static const whiteAlpha33 = Color(0x33FFFFFF);
  static const whiteAlpha38 = Color(0x38FFFFFF);
  static const whiteAlpha40 = Color(0x40FFFFFF);
  static const whiteAlpha59 = Color(0x59FFFFFF);
  static const whiteAlpha66 = Color(0x66FFFFFF);
  static const whiteAlpha77 = Color(0x77FFFFFF);
  static const whiteAlpha80 = Color(0x80FFFFFF);
  static const whiteAlpha99 = Color(0x99FFFFFF);
  static const whiteAlphaBB = Color(0xBBFFFFFF);
  static const whiteAlphaCC = Color(0xCCFFFFFF);
  static const whiteAlphaD9 = Color(0xD9FFFFFF);
  static const whiteAlphaE0 = Color(0xE0FFFFFF);
  static const whiteAlphaE6 = Color(0xE6FFFFFF);

  /// 알려진 원본 색상에 의존하지 않는 의미 기반 색상 진입점입니다.
  static Color role(
    MosiColorTheme theme,
    PlatformPaintRole role, {
    required Color fallback,
  }) {
    if (!theme.enabled) return fallback;
    return switch (role) {
      PlatformPaintRole.primary => theme.primary,
      PlatformPaintRole.primaryStrong => theme.pick(
        MosiColorRole.primaryStrong,
        fallback,
      ),
      PlatformPaintRole.surface => theme.surface,
      PlatformPaintRole.surfaceMuted => theme.surfaceMuted,
      PlatformPaintRole.text => theme.text,
      PlatformPaintRole.textMuted => theme.textMuted,
      PlatformPaintRole.border => theme.border,
      PlatformPaintRole.accent => theme.warning,
      PlatformPaintRole.success => theme.success,
      PlatformPaintRole.warning => theme.warning,
      PlatformPaintRole.danger => theme.danger,
      PlatformPaintRole.dangerSoft => Color.lerp(
        theme.surface,
        theme.danger,
        .12,
      )!,
      PlatformPaintRole.scrim => theme.scrim,
    };
  }

  static Color resolve(MosiColorTheme theme, Color original) {
    if (!theme.enabled) return original;
    final rgb = original.toARGB32() & 0x00FFFFFF;
    final color = switch (rgb) {
      0x000000 => theme.pick(MosiColorRole.border, original),
      0x08061A => theme.pick(MosiColorRole.text, original),
      0x0A0D12 => theme.pick(MosiColorRole.darkSurface, original),
      0x0B0920 => theme.pick(MosiColorRole.darkSurface, original),
      0x0E0A3D => theme.pick(MosiColorRole.text, original),
      0x10131A => theme.pick(MosiColorRole.darkSurface, original),
      0x111111 => theme.pick(MosiColorRole.border, original),
      0x151E58 => theme.pick(MosiColorRole.darkSurface, original),
      0x1B1650 => theme.pick(MosiColorRole.primaryStrong, original),
      0x1B1B1F => theme.pick(MosiColorRole.text, original),
      0x1E1470 => theme.pick(MosiColorRole.primaryStrong, original),
      0x1E1840 => theme.pick(MosiColorRole.darkSurface, original),
      0x1E242C => theme.pick(MosiColorRole.darkSurface, original),
      0x1E2A3A => theme.pick(MosiColorRole.darkSurface, original),
      0x1F2A3A => theme.pick(MosiColorRole.darkSurface, original),
      0x24314A => theme.pick(MosiColorRole.darkSurface, original),
      0x2A2825 => theme.pick(MosiColorRole.text, original),
      0x2B1E6B => theme.pick(MosiColorRole.primaryStrong, original),
      0x2F5E10 => theme.success,
      0x39754C => theme.success,
      0x3A1418 => theme.danger,
      0x3A22C8 => theme.pick(MosiColorRole.primaryStrong, original),
      0x3FAE5A => theme.success,
      0x4A4766 => theme.pick(MosiColorRole.textMuted, original),
      0x4C8A1E => theme.success,
      0x5A3E1E => theme.pick(MosiColorRole.primaryStrong, original),
      0x5B47E0 => theme.pick(MosiColorRole.primary, original),
      0x5B4BC4 => theme.pick(MosiColorRole.primary, original),
      0x6B53F4 => theme.pick(MosiColorRole.primary, original),
      0x6E4B28 => theme.pick(MosiColorRole.primaryStrong, original),
      0x7D66FF => theme.pick(MosiColorRole.primary, original),
      0x7E1020 => theme.danger,
      0x7FD4FF => theme.primarySoft,
      0x8C8AA8 => theme.pick(MosiColorRole.textMuted, original),
      0x9AA6B5 => theme.pick(MosiColorRole.textMuted, original),
      0x9C8C1E => theme.warning,
      0xA82E40 => theme.danger,
      0xA9A2CC => theme.pick(MosiColorRole.textMuted, original),
      0xBDB7D9 => theme.pick(MosiColorRole.textMuted, original),
      0xC2283C => theme.danger,
      0xC8C1EC => theme.pick(MosiColorRole.surfaceMuted, original),
      0xC8D0E6 => theme.pick(MosiColorRole.surfaceMuted, original),
      0xC91F3B => theme.danger,
      0xC99A5B => theme.primarySoft,
      0xC9D2DD => theme.pick(MosiColorRole.surfaceMuted, original),
      0xC9DACD => theme.pick(MosiColorRole.surfaceMuted, original),
      0xCDA873 => theme.primarySoft,
      0xD45349 => theme.danger,
      0xD9D1EE => theme.pick(MosiColorRole.surfaceMuted, original),
      0xD9D3FF => theme.primarySoft,
      0xDAD6CC => theme.pick(MosiColorRole.surfaceMuted, original),
      0xE2C48F => theme.primarySoft,
      0xE2C9DD => theme.pick(MosiColorRole.surfaceMuted, original),
      0xE2DBFD => theme.primarySoft,
      0xE4E1EE => theme.pick(MosiColorRole.border, original),
      0xE72D42 => theme.danger,
      0xE8EEF5 => theme.pick(MosiColorRole.surface, original),
      0xE9DCC0 => theme.pick(MosiColorRole.surfaceMuted, original),
      0xE9DFCC => theme.pick(MosiColorRole.surfaceMuted, original),
      0xEAF6DA => Color.lerp(theme.surface, theme.success, .12)!,
      0xEBCFC3 => theme.pick(MosiColorRole.surfaceMuted, original),
      0xEFE5B0 => theme.pick(MosiColorRole.surfaceMuted, original),
      0xF2D58F => theme.pick(MosiColorRole.accent, original),
      0xF3EEE2 => theme.pick(MosiColorRole.surfaceMuted, original),
      0xFBF8F0 => theme.pick(MosiColorRole.surface, original),
      0xFDE7EA => Color.lerp(theme.surface, theme.danger, .12)!,
      0xFF0000 => theme.danger,
      0xFF4D4D => theme.danger,
      0xFF6B62 => Color.lerp(theme.surface, theme.danger, .12)!,
      0xFF8A8A => Color.lerp(theme.surface, theme.danger, .12)!,
      0xFFC400 => theme.pick(MosiColorRole.accent, original),
      0xFFD0D8 => Color.lerp(theme.surface, theme.danger, .12)!,
      0xFFD54A => theme.pick(MosiColorRole.accent, original),
      0xFFE4E8 => Color.lerp(theme.surface, theme.danger, .12)!,
      0xFFF3C4 => Color.lerp(theme.surface, theme.warning, .12)!,
      0xFFF6D6 => Color.lerp(theme.surface, theme.warning, .12)!,
      0xFFF8C7 => Color.lerp(theme.surface, theme.warning, .12)!,
      0xFFF8F5 => theme.pick(MosiColorRole.surface, original),
      0xFFFFFF => theme.pick(MosiColorRole.surface, original),
      _ => theme.resolve(original),
    };
    return color.withValues(alpha: original.a);
  }
}
