import 'package:game_kit/mosi_ui/mosi_design.dart';
// [noir_tokens.dart] 는 ELEVEN 시안 A(느와르 카드룸)의 색·간격·반경·테두리·그림자·글꼴 토큰 파일이다.
//
// - [Package] : ELEVEN
// - [Design] : docs/design/eleven/screens.md 1절 공통 토큰 표의 값만 옮긴다.
//
// 화면(lib/phone, lib/tablet)은 색·글꼴·TextStyle을 직접 만들지 않고 이 파일을 쓴다
// (test/shared/design_guard_test.dart가 검사). 표에 없는 값은 추가하지 않는다.
// 값이 필요하면 screens.md 근거를 먼저 확인하고 이 파일에 출처와 함께 둔다.

// ========================[ import ]==========================
import 'package:flutter/painting.dart';

// ============================================================

/// screens.md 1-1 색. 이름은 그 문서가 붙인 이름을 따른다.
abstract final class ElevenNoirColors {
  /// 잉크: 굵은 테두리, 단단한 그림자, 기본 글자, 태그·타이머 배경, 토스트 외곽 획.
  static const ink = Color(0xFF141414);

  /// 크림: 칩·pill·메뉴 버튼·휴대폰 패널, 백 타일 바탕, 흑 타일·빨강 위 글자, 기본 토스트 글자.
  static const cream = Color(0xFFF7F0E4);

  /// 크림-카드: 태블릿 중앙 카드, P05 요약줄.
  static const creamCard = Color(0xFFEFE6D6);

  /// 아바타 크림: 휴대폰 상단 아바타 원.
  static const avatarCream = Color(0xFFE7DCCB);

  /// 밝은 회크림: 태블릿 legend/note, P10/P11 하단 안내.
  static const lightGreyCream = Color(0xFFE9E1D3);

  /// 회베이지: 빈 슬롯·빈 전적칸·대시 상자 점선, 잠긴 버튼 테두리, fhLabel, “—”.
  static const greyBeige = Color(0xFFB9AE9C);

  /// 보조 글자: resRn/colHead/resTie, 휴대폰 안내 본문·라벨, “vs”.
  static const mutedText = Color(0xFF6E655A);

  /// 테이블 배경: `.stage` 바탕.
  static const table = Color(0xFF262524);

  /// 흑 타일/슬롯/전적칸 바탕.
  static const blackTile = Color(0xFF1B1B1B);

  /// 휴대폰 상단 점수 칩의 상대 아바타 원 바탕(시안 P05-W `#1b1b1b`, 흑 타일과 같은 값).
  static const opponentAvatar = blackTile;

  /// 백 타일 바탕(크림과 같은 값).
  static const whiteTile = cream;

  /// 주 빨강: pillOn, 휴대폰 “내 차례” 칩, 점수 숫자, 선 배지, A/B 표식, 제출하기 버튼.
  static const red = Color(0xFFC9242A);

  /// 강조 빨강: cToastOn 글자, 승리·선택 외곽선, `+1`, 선택 배지, 왕관, WINNER.
  static const accentRed = Color(0xFFE23A3A);

  /// 경고 빨강: pillWarn, 자동 제출·제출 완료 배지, 카드 모서리 점, 다시하기 버튼,
  /// 시간 바 기본색(S5-0b 결정 3).
  static const warnRed = Color(0xFFD42A2F);

  /// 카드 뒷면 사선 두 색(`repeating-linear-gradient(45deg,#7d1d22 0 8px,#9b262c 8px 16px)`).
  static const backStripeDark = Color(0xFF7D1D22);
  static const backStripeLight = Color(0xFF9B262C);

  /// `.stage` 사선 무늬 `rgba(255,255,255,.035)`.
  static const stageStripe = Color(0x09FFFFFF);

  /// 빈 슬롯 바탕 `rgba(255,255,255,.08)`.
  static const emptySlot = Color(0x14FFFFFF);

  /// 승리 번짐 `rgba(226,58,58,.22)`.
  static const winGlow = Color(0x38E23A3A);

  /// 타일 안쪽 1px 선 `color-mix(in srgb,#141414 55%,transparent)`.
  static const innerLineOnLight = Color(0x8C141414);

  /// 흑 타일 안쪽 1px 선 `color-mix(in srgb,#f7f0e4 45%,transparent)`.
  static const innerLineOnDark = Color(0x73F7F0E4);
}

/// 자리 배치 화면 펠트 테이블 색(보드 `SeatTableC1-tae6` 테이블 C1 펠트 각인).
abstract final class ElevenFeltColors {
  /// 금색 각인 선·리벳 `#c9a24a`.
  static const gold = Color(0xFFC9A24A);

  /// 펠트 가운데 밝은 쪽 `#3a3632` → `#2a2724` → 가장자리 `#1c1a18`.
  static const feltLight = Color(0xFF3A3632);
  static const feltMid = Color(0xFF2A2724);
  static const feltDark = Color(0xFF1C1A18);

  /// 각인 숫자 `#1f1d1b`.
  static const engrave = Color(0xFF1F1D1B);

  /// 테이블 아래 그림자 `#0b0b0b`.
  static const tableShadow = Color(0xFF0B0B0B);
}

/// 새 UI(v2, #248) 색. docs/design/eleven/v2/README.md 2·3절.
///
/// 차례인 쪽은 크림([ElevenNoirColors.creamCard] `#efe6d6`), 기다리는 쪽은 먹색([turnInk])이다.
abstract final class ElevenV2Colors {
  /// 차례 = 크림 `#efe6d6` (휴대폰 내 차례 무대, 태블릿 차례 쪽 면).
  static const turnCream = ElevenNoirColors.creamCard;

  /// 대기 = 먹색 `#1f1e1d` (휴대폰 상대 차례 무대, 태블릿 대기 쪽 면).
  static const turnInk = Color(0xFF1F1E1D);

  /// 결과 딤 `#0e0d0c` 86%.
  static const dim = Color(0xDB0E0D0C);

  /// 링 타이머 바탕 선(크림 면) `#d8ccb8`. 크림 면 구분선도 같은 색.
  static const ringTrackOnCream = Color(0xFFD8CCB8);

  /// 링 타이머 바탕 선(먹색 면) `#4a4540`.
  static const ringTrackOnInk = Color(0xFF4A4540);

  /// 링 타이머 선 `#c9242a` · 마지막 10초 `#e23a3a`.
  static const ring = ElevenNoirColors.red;
  static const ringWarn = ElevenNoirColors.accentRed;

  /// 대기 쪽 흐린 글자·비활성 제출 버튼 글자 `#8f8576`.
  static const mutedOnDim = Color(0xFF8F8576);

  /// 비활성 제출 버튼 면 `#e7dccb`.
  static const buttonOff = ElevenNoirColors.avatarCream;

  /// 결과 화면 어두운 칸 `#3a3734`.
  static const resultSlot = Color(0xFF3A3734);

  /// 최종 결과 글자 외곽 `#0a0a0a`.
  static const resultOutline = Color(0xFF0A0A0A);

  /// 뽑기 카드·자리 그림자 `0 5px 0 rgba(0,0,0,.45)`.
  static const cardDrop = Color(0x73000000);

  /// P10 장식 카드 그림자 `0 5px 0 #000`.
  static const decorDrop = Color(0xFF000000);

  /// T13 HOME 버튼 그림자 `0 5px 0 #0a0a0a`.
  static const homeDrop = Color(0xFF0A0A0A);

  /// 결과 문구 색: WIN `#e23a3a` · LOSE `#b9ae9c` · DRAW 크림.
  static const win = ElevenNoirColors.accentRed;
  static const lose = ElevenNoirColors.greyBeige;
  static const drawWord = ElevenNoirColors.cream;
}

/// screens.md 1-2 글꼴.
///
/// 숫자 글꼴 StardosStencil(700)은 루트 pubspec에 등록되어 있다. 생성 상수
/// `FontFamily.stardosStencil`(lib/gen)은 앱 소유라 게임 package가 import할 수 없으므로
/// 같은 이름을 문자열로 둔다(tool/check_package_boundaries.py).
///
/// 본문 “Noto Sans KR”은 앱에 번들되어 있지 않다. 기기에 있으면 그 글꼴을, 없으면
/// 시스템 한글 글꼴을 쓴다. 번들 추가는 새 asset이라 승인 대상이다(S5-0b 보고).
abstract final class ElevenNoirFonts {
  static const number = 'StardosStencil';
  static const numberWeight = FontWeight.w700;
  static const body = 'Noto Sans KR';
  static const bodyFallback = [
    'Noto Sans CJK KR',
    'Apple SD Gothic Neo',
    'sans-serif',
  ];
}

/// screens.md 1-3 모서리 반경(px).
abstract final class ElevenNoirRadius {
  // 태블릿
  static const pill = 18.0;
  static const tabletButton = 18.0;
  static const slot = 18.0;
  static const slotInner = 9.0;
  static const drawCard = 12.0;
  static const historyCell = 8.0;
  static const historyCellInner = 4.0;
  static const tag = 8.0;
  static const firstBadge = 8.0;
  static const plusBadge = 8.0;

  // 휴대폰
  static const chip = 16.0;
  static const phonePanel = 24.0;
  static const guideCard = 32.0;
  static const tile = 12.0;
  static const tileInner = 6.0;
  static const phoneButton = 16.0;
  static const badge = 8.0;
  static const timer = 10.0;
  static const dashedBox = 16.0;
}

/// screens.md 1-4 테두리 두께(px).
abstract final class ElevenNoirBorder {
  /// 칩·pill·타일·슬롯·버튼·메뉴.
  static const regular = 3.0;

  /// 중앙 카드·아바타 링.
  static const heavy = 4.0;

  /// 선 배지·`+1`·배지·휴대폰 아바타·전적칸.
  static const thin = 2.0;

  /// 타일 안쪽선.
  static const inner = 1.0;
}

/// screens.md 1-4 단단한 그림자(블러 0, 아래로만).
abstract final class ElevenNoirShadow {
  /// `0 5px 0`: pill·메뉴버튼·휴대폰 칩·타일·휴대폰 버튼.
  static const regular = [
    BoxShadow(color: ElevenNoirColors.ink, offset: Offset(0, 5)),
  ];

  /// `0 6px 0`: 슬롯·태블릿 버튼.
  static const raised = [
    BoxShadow(color: ElevenNoirColors.ink, offset: Offset(0, 6)),
  ];

  /// 전적칸: 플레이어 쪽으로만 `-3px 0 0`(A) / `3px 0 0`(B).
  static List<BoxShadow> historyCell({
    required bool towardLeft,
    MosiColorTheme mosiTheme = MosiColorTheme.base,
  }) => [
    BoxShadow(
      color: mosiTheme.pick(MosiColorRole.text, ElevenNoirColors.ink),
      offset: Offset(towardLeft ? -3 : 3, 0),
    ),
  ];

  /// 승리 번짐 `0 0 0 7px rgba(226,58,58,.22)`(전적행 6px).
  static List<BoxShadow> winGlow({bool inHistoryRow = false}) => [
    BoxShadow(
      color: ElevenNoirColors.winGlow,
      spreadRadius: inHistoryRow ? 6 : 7,
    ),
  ];
}

/// screens.md 1-4 흐림 값.
abstract final class ElevenNoirOpacity {
  /// 쓴 타일 `.used`.
  static const used = 0.28;

  /// 대기(잠김) `.wait`.
  static const wait = 0.6;

  /// 진 전적칸 `.loseT`.
  static const lose = 0.38;

  /// 뽑기 후 남은 카드 `.dim`.
  static const dim = 0.35;

  /// 안내 카드 그림 줄의 진 타일(G4·G5 `opacity:.45`).
  static const guideLoser = 0.45;

  /// G6 그림 줄의 타일(`opacity:.4`).
  static const guideLoserRoundResult = 0.4;
}

/// 기울어진 배지·선택 배지 배치(screens.md 2-2).
abstract final class ElevenNoirBadgeLayout {
  /// `.auto`(자동 제출·제출 완료): `top:-12px;left:22px;transform:rotate(8deg)`.
  static const tiltedTop = -12.0;
  static const tiltedLeft = 22.0;

  /// P04 제출 완료 배지는 인라인 `left:30px`.
  static const tiltedLeftP04 = 30.0;
  static const tiltedDegrees = 8.0;

  /// 손패 선택 배지 `.badge`: `bottom:-16px; rotate(-3deg)`(타일 자체도 −3°).
  static const selectedBottom = -16.0;

  /// 선택 배지가 타일 좌우로 넘칠 수 있는 폭(긴 번역 문구가 한 줄로 보이게).
  static const selectedOverhang = 40.0;
  static const selectedDegrees = -3.0;
}

/// 선 아이콘 크기·굵기(screens.md 2-1·2-2).
abstract final class ElevenNoirIconSpec {
  /// 휴대폰 아이콘 버튼 안 svg 22×22, stroke 2.6. 버튼은 52×52.
  static const phoneSize = 22.0;
  static const phoneStroke = 2.6;

  /// 태블릿 메뉴 버튼 안 svg 34×34, stroke 2.4. 버튼은 72×72.
  static const tabletSize = 34.0;
  static const tabletStroke = 2.4;
}

/// screens.md 1-5 간격과 부품 고정 크기(px).
abstract final class ElevenNoirSpacing {
  // 휴대폰 stage
  /// 상단 줄(시안 P05-W): 화면 padding 16/20, 줄 높이 56, 부품 간격 14.
  static const topBarInset = EdgeInsets.fromLTRB(20, 16, 20, 0);
  static const topBarHeight = 56.0;
  static const topBarGap = 14.0;

  /// 점수 칩: [내 아바타] [내점수 : 상대점수] [상대 아바타], padding 6, 간격 10.
  static const playerChipPadding = EdgeInsets.all(6);
  static const playerChipGap = 10.0;
  static const avatarSize = 38.0;
  static const avatarFaceSize = 34.0;
  static const chipHeight = 52.0;

  /// 휴대폰 메뉴 버튼(?·나가기) 52×52.
  static const menuButtonSize = 52.0;

  /// 상태 문구는 17에서 이 크기까지 줄여 한 줄에 맞추고, 그래도 넘치면 2줄을 허용한다.
  static const statusFontSize = 17.0;
  static const statusMinFontSize = 13.0;

  /// 2줄에서도 넘칠 때만 쓰는 마지막 하한(칩 높이 52 유지).
  static const statusTwoLineMinFontSize = 11.0;
  static const statusFontStep = .5;
  static const statusChipPadding = EdgeInsets.fromLTRB(16, 0, 8, 0);
  static const statusChipGap = 12.0;
  static const handRowGap = 22.0;
  static const handTileGap = 16.0;
  static const phonePanelWidth = 268.0;
  static const phonePanelPadding = 18.0;

  /// 휴대폰 대시 상자 높이 56.
  static const dashedBoxHeight = 56.0;

  static const guideCardSize = Size(680, 240);
  static const guideCardPadding = EdgeInsets.symmetric(
    vertical: 16,
    horizontal: 40,
  );

  /// 안내 카드 세로 간격: 그림 줄 `margin:14px 0 4px; gap:10px`, 본문 `margin-top:12px`,
  /// 보조 `margin-top:4px`.
  static const guideImageTop = 14.0;
  static const guideImageBottom = 4.0;
  static const guideImageGap = 10.0;
  static const guideBodyTop = 12.0;
  static const guideSubTop = 4.0;

  // 태블릿
  static const pillPadding = EdgeInsets.symmetric(horizontal: 20);

  /// 점수 숫자와 `+1` 배지 사이(시안 T07 `.plus` 왼쪽 6px).
  static const scorePlusGap = 6.0;
}
