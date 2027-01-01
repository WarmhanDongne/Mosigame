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

/// 새 UI(v2, #248) 색. docs/design/eleven/v2/README.md 2·3절.
///
/// 차례인 쪽은 크림([ElevenNoirColors.creamCard] `#efe6d6`), 기다리는 쪽은 먹색([turnInk])이다.
abstract final class ElevenV2Colors {
  /// 차례 = 크림 `#efe6d6` (휴대폰 내 차례 무대, 태블릿 차례 쪽 면).
  static const turnCream = ElevenNoirColors.creamCard;

  /// 대기 = 먹색 `#1f1e1d` (휴대폰 상대 차례 무대, 태블릿 대기 쪽 면).
  static const turnInk = Color(0xFF1F1E1D);

  /// 링 타이머 바탕 선(크림 면) `#d8ccb8`. 크림 면 구분선도 같은 색.
  static const ringTrackOnCream = Color(0xFFD8CCB8);

  /// 링 타이머 바탕 선(먹색 면) `#4a4540`.
  static const ringTrackOnInk = Color(0xFF4A4540);

  /// 링 타이머 선 `#c9242a` · 마지막 10초 `#e23a3a`.
  static const ring = ElevenNoirColors.red;
  static const ringWarn = ElevenNoirColors.accentRed;

  /// 대기 쪽 흐린 글자·비활성 제출 버튼 글자 `#8f8576`.
  static const mutedOnDim = Color(0xFF8F8576);

  /// 결과 화면 어두운 칸 `#3a3734`.
  static const resultSlot = Color(0xFF3A3734);

  /// 최종 결과 글자 외곽 `#0a0a0a`.
  static const resultOutline = Color(0xFF0A0A0A);

  /// 뽑기 카드·자리 그림자 `0 5px 0 rgba(0,0,0,.45)`.
  static const cardDrop = Color(0x73000000);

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
  static const firstBadge = 8.0;
  static const plusBadge = 8.0;

  // 휴대폰
  static const tile = 12.0;
  static const tileInner = 6.0;
  static const badge = 8.0;
  static const timer = 10.0;
  static const dashedBox = 16.0;

  /// 튜토리얼 안내 글 뒤 어두운 판.
  static const caption = 16.0;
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
}

/// 기울어진 배지·선택 배지 배치(screens.md 2-2).
abstract final class ElevenNoirBadgeLayout {
  /// `.auto`(자동 제출·제출 완료): `top:-12px;left:22px;transform:rotate(8deg)`.
  static const tiltedTop = -12.0;
  static const tiltedLeft = 22.0;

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

  static const chipHeight = 52.0;

  /// 상단 안내 문구의 크기. 넘치면 [statusMinFontSize]까지 줄여 한 줄에 맞추고, 그래도
  /// 넘치면 2줄을 허용한다. 문구 앞 꼬리표(5R · 선공)는 [statusTagFontSize]로 쓴다.
  static const statusFontSize = 22.0;
  static const statusTagFontSize = 17.0;
  static const statusMinFontSize = 13.0;

  /// 2줄에서도 넘칠 때만 쓰는 마지막 하한(칩 높이 52 유지).
  static const statusTwoLineMinFontSize = 11.0;
  static const statusFontStep = .5;
  static const statusChipPadding = EdgeInsets.fromLTRB(16, 0, 8, 0);
  static const statusChipGap = 12.0;
  static const handTileGap = 16.0;

  /// 휴대폰 대시 상자 높이 56.
  static const dashedBoxHeight = 56.0;

  // 태블릿
  static const pillPadding = EdgeInsets.symmetric(horizontal: 20);

  /// 점수 숫자와 `+1` 배지 사이(시안 T07 `.plus` 왼쪽 6px).
  static const scorePlusGap = 6.0;
}

// ========================[ v3 · 원목 책상 ]======================
// 근거: docs/design/eleven/v3/README.md. 태블릿은 원목 상판, 휴대폰은 탐정의 방이다.
// 게임 고유 일러스트 색이라 앱 공용 키컬러로 바꾸지 않는다.

/// v3 그림 경로입니다.
abstract final class ElevenImages {
  static const _root = 'packages/game_eleven/assets/games/eleven/images';

  /// 차례인 쪽 상판(밝은 나무)과 기다리는 쪽 상판(어두운 나무)입니다.
  static const deskCream = '$_root/desk_cream.webp';
  static const deskBrown = '$_root/desk_brown.webp';
}

/// 태블릿 상판과 두 기기가 함께 쓰는 타일·도장·종이·장갑 색입니다.
abstract final class ElevenDeskColors {
  /// 그림을 읽기 전에 칠하는 나무 바탕색입니다.
  static const cream = Color(0xFFD6BE93);
  static const brown = Color(0xFF5E4033);

  /// 상판 위 글자. 밝은 나무에는 잉크, 어두운 나무에는 크림.
  static const inkOnCream = Color(0xFF2A211C);
  static const inkOnBrown = Color(0xFFEFE3CF);
  static const winOnCream = Color(0xFFC0232B);
  static const winOnBrown = Color(0xFFF49A94);

  /// 물결이 지나는 가장자리의 밝은 선과 그늘.
  static const waveFoam = Color(0xFFFFF3D6);
  static const waveShade = Color(0xFF2A1810);

  /// 타일 앞면과 옆면.
  static const blackFace = Color(0xFF383635);
  static const blackSide = Color(0xFFD8CAB4);
  static const whiteFace = Color(0xFFE9DDCF);
  static const whiteSide = Color(0xFF242120);
  static const blackNumber = Color(0xFFF7F0E4);
  static const whiteNumber = Color(0xFF1B1A18);
  static const tileDot = Color(0xFFCF2B31);
  static const backFace = Color(0xFF8A3439);
  static const backLine = Color(0xFFB98480);
  static const backEdge = Color(0xFFCDBBA6);
  static const backFrame = Color(0xFFD9A8A0);
  static const shadow = Color(0xFF1A0E08);

  /// 티켓 종이·도장.
  static const paper = Color(0xFFF3E8D0);
  static const paperLine = Color(0xFFD98C84);
  static const stampRed = Color(0xFFC9242A);
  static const stampDeepRed = Color(0xFF8E1219);
  static const stampCream = Color(0xFFEFE3CF);
  static const stampInk = Color(0xFF2A211C);

  /// 시간·차례·이긴 사람을 두르는 빨간 선.
  static const ring = Color(0xFFCB2C32);

  /// 장갑과 소매.
  static const glove = Color(0xFFFFFAF0);
  static const gloveShade = Color(0xFFD9CDBB);
  static const cuff = Color(0xFFD42A2F);
  static const sweat = Color(0xFF9ED8F2);
  static const dust = Color(0xFFFFF4E0);

  static const crown = Color(0xFFF2B531);
  static const crownShine = Color(0xFFFFF0B8);
  static const crownShade = Color(0xFFCF8A1C);
  static const confetti = [
    Color(0xFFD42A2F),
    Color(0xFF8E1A22),
    Color(0xFFF7EFDC),
    Color(0xFFE9B93C),
  ];
}

/// 게임 시작 인트로(손전등 수색)의 어둠·손전등 빛·제목 색과 진하기입니다. 두 기기가 같은 값을 씁니다.
abstract final class ElevenIntroColors {
  static const dark = Color(0xFF0B0705);
  static const beam = Color(0xFFFFDB94);
  static const title = Color(0xFFF7EAD0);

  /// 어둠, 켜지기 직전 깜박일 때, 켜진 직후에 남은 어둠.
  static const darkness = .93;
  static const flickerShade = .25;
  static const afterglow = .3;

  /// 손전등 빛의 안쪽과 가장자리 띠.
  static const beamCore = .07;
  static const beamRim = .16;
}

/// 휴대폰 '탐정의 방' 색입니다.
abstract final class ElevenRoomColors {
  static const wall = Color(0xFF3B2C26);
  static const corkEdge = Color(0xFF603F2C);
  static const corkEdgeShade = Color(0xFF4A2F22);
  static const cork = Color(0xFF956B46);
  static const corkGrain = Color(0xFF7E5736);
  static const desk = Color(0xFF80553C);
  static const deskSeam = Color(0xFF5F3C2A);
  static const deskGrain = Color(0xFF734A34);
  static const standTop = Color(0xFF74503A);
  static const standSide = Color(0xFF53372A);
  static const trayEdge = Color(0xFF4A2F26);
  static const trayInner = Color(0xFF855C42);
  static const trayLip = Color(0xFF5B3B2E);
  static const memo = Color(0xFFCDBC9C);
  static const memoPin = Color(0xFF5B3A29);
  static const note = Color(0xFFD3C2A4);
  static const pin = Color(0xFFC9242A);
  static const pinShine = Color(0xFFF2A09C);
  static const thread = Color(0xFFC9242A);
  static const photoPaper = Color(0xFFF1E4C8);
  static const photoInk = Color(0xFF1F1D1B);
  static const photoWhite = Color(0xFFFBF7EA);
  static const photoMuted = Color(0xFF8E8982);
  static const drawStamp = Color(0xFF7D5420);

  /// 위쪽 점수 칸·안내 칸과 버튼.
  static const bar = Color(0xDB1C1714);
  static const barText = Color(0xFFF5EAD8);
  static const barHot = Color(0xFFC9242A);
  static const clockWell = Color(0x6B000000);
  static const button = Color(0xFFF7F0E4);
  static const buttonLine = Color(0xFF141414);
  static const panelShadow = Color(0x73140A04);
  static const submit = Color(0xFFD42A2F);
  static const white = Color(0xFFFFFFFF);
  static const footer = Color(0xFF251914);
  static const footerLine = Color(0xFF5D4030);

  /// 손패 타일(흑·백)의 옆면·앞면·숫자.
  static const blackEdge = [Color(0xFFF8E8CD), Color(0xFFDCCBB0)];
  static const blackFace = Color(0xFF3B3937);
  static const blackText = Color(0xFFF7F0E4);
  static const whiteEdge = Color(0xFF35302C);
  static const whiteFace = Color(0xFFF7E9D5);
  static const whiteText = Color(0xFF1B1A18);
  static const selected = Color(0xFFE0322F);
  static const tileShadow = Color(0x80180C04);
  static const ghostRing = Color(0x8CF7F0E4);

  /// 이미 쓴 타일(흑·백)의 옆면·앞면·숫자.
  static const usedBlackEdge = Color(0x75AF9B84);
  static const usedBlackFace = Color(0x59625047);
  static const usedBlackText = Color(0xFFBEADA0);
  static const usedWhiteEdge = Color(0x755A4638);
  static const usedWhiteFace = Color(0x66C6B09D);
  static const usedWhiteText = Color(0xFF56473C);
}

/// 태블릿 상판 배치(1194×834). 아래 사람 기준이고 위 사람은 가운데를 중심으로 180° 돌린다.
abstract final class ElevenDeskLayout {
  static const size = Size(1194, 834);
  static const center = Offset(597, 417);

  /// 라운드 칸: 왼쪽 여백, 작은 칸·큰 칸이 차지하는 폭.
  static const columnsLeft = 44.5;
  static const smallCell = 94.0;
  static const bigCell = 164.0;
  static const smallSlot = Size(75.5, 102);
  static const smallTile = Size(82, 107.5);
  static const bigTile = Size(133, 179);
  static const smallY = 526.5;
  static const bigY = 535.0;
  static const wordY = 600.0;
  static const wordSize = 25.0;

  /// 큰 칸을 두르는 시간 선.
  static const timerInset = 15.5;
  static const timerWidth = 9.5;
  static const timerRadius = 24.0;

  /// 선공 뽑기: 카드 11장 한 줄과 뽑은 카드 자리.
  static const deckLeft = 65.5;
  static const deckPitch = 106.3;
  static const deckTile = Size(93.5, 123);
  static const pickedTile = Size(119, 159);
  static const pickedY = 607.0;
  static const orderStamp = Offset(764, 609);
  static const orderStampSize = Size(168, 96);

  static const seatFoot = 708.0;
  static const seatRing = Offset(597, 755);
  static const seatRingRadius = 65.0;
  static const characterHeight = 117.0;

  /// 게임 시작 인트로: 나무 위 ELEVEN 글자와, 캐릭터가 숨어 걷기 시작하는 곳·들키는 곳(가운데에서 떨어진 거리).
  static const introTitle = Offset(597, 564);
  static const introTitleSize = Size(453, 129);
  static const introSneakFrom = 376.0;
  static const introCaughtAt = 200.0;
  static const introShake = 2.7;

  /// 종이 표: 오른쪽 아래.
  static const ticketRight = 1170.0;
  static const ticketCenterY = 783.0;
  static const ticketHeight = 62.4;
  static const ticketTilt = -0.0175;
  static const ticketWidth = 343.0;
  static const drawTicketPadding = 58.0;
  static const ticketText = 23.0;
  static const ticketNumber = 40.0;
  static const ticketSwatch = Size(26, 36);
  static const ticketGap = 10.0;

  /// 끝난 화면.
  static const endStamp = Offset(597, 460);
  static const endStampSize = Size(164, 76);
  static const endDrawStampSize = Size(204, 72);
  static const endLabelY = 512.0;
  static const endScoreY = 594.0;
  static const endScoreGap = 90.0;
  static const endScoreSize = 118.0;
  static const endColonGap = 14.5;
  static const endColonRadius = 7.5;
  static const endFoot = 782.0;
  static const endRing = Offset(597, 726);
  static const endButtonsRight = 24.0;
  static const endButtonsBottom = 24.0;
  static const endButtonHeight = 64.0;
  static const endRestartWidth = 179.0;
  static const endHomeWidth = 147.0;
}

/// 휴대폰 방 배치(844×390).
abstract final class ElevenRoomLayout {
  static const size = Size(844, 390);
  static const boardBottom = 241.5;
  static const deskTop = 243.0;
  static const stand = Rect.fromLTWH(345, 233, 154, 40);
  static const tray = Rect.fromLTWH(36, 272.5, 772.5, 98.5);

  /// 위쪽 줄, 정렬 버튼, 제출하기 버튼, 끝난 화면 아래 띠.
  static const topBar = Rect.fromLTWH(20, 14, 804, 52);
  static const topBarGap = 12.0;
  static const barRadius = 18.0;
  static const button = Size(52, 48);
  static const buttonRadius = 16.0;
  static const buttonDepth = 4.0;
  static const sort = Rect.fromLTWH(20, 204, 68, 54);
  static const sortRadius = 14.0;

  /// 정렬 버튼 옆으로 펼쳐지는 세 칸과, 버튼까지 합친 자리.
  static const sortPanel = Rect.fromLTWH(98, 200, 234, 62);
  static const sortPanelRadius = 17.0;
  static const sortPanelShadow = Offset(0, 12);
  static const sortPanelBlur = 22.0;
  static const sortOption = Size(72, 48);
  static const sortOptionRadius = 11.0;
  static const sortOptionGap = 2.0;

  /// 정렬 그림 속 작은 타일.
  static const sortGlyphRadius = 3.2;
  static const sortArea = Rect.fromLTRB(20, 200, 332, 262);
  static const submit = Rect.fromLTWH(644, 206, 180, 52);
  static const submitDepth = 5.0;
  static const footerHeight = 62.0;

  /// 손패가 놓이는 띠(가로는 화면 전체).
  static const hand = Rect.fromLTWH(0, 268, 844, 122);

  /// 손가락이 닿는 칸은 그림보다 조금 크다.
  static const tileTouch = Size(66, 92);

  /// 손패 타일: 가운데 y, 간격, 첫 자리.
  static const tile = Size(59, 78);
  static const tileY = 329.0;
  static const tileFirstGrouped = 85.0;
  static const tileFirstEven = 92.0;
  static const tilePitch = 66.0;
  static const tileGroupGap = 14.0;

  /// 손패 받침의 바깥 나무와 안쪽 홈.
  static const trayRadius = 17.0;
  static const trayWellRadius = 12.0;

  /// 손패 타일의 바깥 판·안쪽 면·낸 순서 표.
  static const tileBackRadius = 10.5;
  static const tileFaceRadius = 8.5;
  static const tileOrderRadius = 8.0;

  /// 캐릭터 발이 닿는 자리와 키.
  static const characterFoot = Offset(422, 251);
  static const characterHeight = 108.0;
  static const pushHeight = 104.0;

  /// 낸 카드를 밀기 시작하는 자리.
  static const pushStart = Offset(422, 311);

  /// 안내 종이가 없을 때 붙어 있는 빈 메모 두 장(네 꼭짓점과 핀).
  static const memos = [
    (
      [
        Offset(123.5, 98),
        Offset(193, 94.5),
        Offset(202.5, 175),
        Offset(134, 178.5),
      ],
      Offset(159.5, 105),
    ),
    (
      [
        Offset(650.5, 94.5),
        Offset(720.5, 98),
        Offset(710, 178.5),
        Offset(642, 175),
      ],
      Offset(684, 105),
    ),
  ];

  /// 끝난 화면: 내 사진·상대 사진·가운데 종이의 네 꼭짓점과 사진 속 그림.
  static const minePhoto = [
    Offset(144, 40),
    Offset(281, 34),
    Offset(297, 206),
    Offset(165, 213.5),
  ];
  static const minePicture = [
    Offset(156.5, 52.5),
    Offset(271, 46),
    Offset(283, 165.5),
    Offset(171, 172),
  ];
  static const verdictPaper = [
    Offset(306, 79),
    Offset(535.5, 76),
    Offset(534, 207.5),
    Offset(312, 211),
  ];
  static const verdictStamp = Offset(422, 130);
  static const verdictStampSize = Size(126, 78);
  static const verdictDrawStampSize = Size(168, 72);
  static const verdictWord = Offset(422, 191);
  static const threadPins = [Offset(216, 43), Offset(422, 78), Offset(628, 43)];
  static const photoNumber = Offset(221, 114);
  static const photoNumberSize = 100.0;
  static const photoName = Offset(229, 190);
  static const photoCircle = Offset(221, 122);
  static const photoCircleRadius = 86.0;
  static const crownFoot = Offset(422, 303);
  static const crownWidth = 74.0;

  /// 코르크판에 붙는 안내 종이의 네 꼭짓점.
  static const note = [
    Offset(102, 72.5),
    Offset(743, 80),
    Offset(727.5, 230.5),
    Offset(114, 223.5),
  ];
  static const notePins = [Offset(117.5, 84), Offset(727, 91.5)];

  /// 종이 안에서 글이 놓이는 칸과 함께 보여 주는 타일.
  static const noteText = Rect.fromLTWH(136, 92, 572, 122);
  static const noteTile = Size(92, 122);
  static const noteGap = 26.0;
}
