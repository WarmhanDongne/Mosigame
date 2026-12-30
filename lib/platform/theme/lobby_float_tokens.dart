import 'package:flutter/animation.dart';

/// 로비에서 떠다니는 참가자 캐릭터의 치수·힘·시간입니다.
///
/// 길이는 태블릿 시안(1194×834) px, 속도는 초당 px입니다. 움직임을 손볼 때는
/// 계산 코드 대신 이 파일의 값만 바꿉니다.
abstract final class LobbyFloatSpec {
  // --- 그림 -----------------------------------------------------------------

  /// 움직임 그림 한 장의 칸 수입니다. 가로는 왼쪽→오른쪽 시선입니다.
  static const int sheetColumns = 5;
  static const int sheetRows = 5;

  /// 세로 줄의 뜻입니다.
  static const int rowUp = 0;
  static const int rowFront = 1;
  static const int rowDown = 2;
  static const int rowBlink = 3;
  static const int rowArmsUp = 4;

  /// 화면에 그리는 그림 한 칸의 크기입니다(캐릭터 둘레의 빈 곳 포함).
  static const double cell = 186;

  /// 움직임 그림이 없는 예전 캐릭터를 동그란 얼굴로 그릴 때의 지름입니다.
  static const double fallbackDiameter = 118;

  // --- 자리 -----------------------------------------------------------------

  /// 캐릭터 한 명이 차지하는 반지름입니다. 손으로 잡는 넓이이기도 합니다.
  static const double radius = 76;

  /// 화면 가장자리에서 떨어지는 거리입니다.
  static const double edge = radius * 1.15;

  /// 다른 캐릭터·버튼을 피할 때 쓰는 몸 크기입니다.
  static const double body = radius * .86;

  /// 이 거리보다 가까워지면 서로 비켜납니다.
  static const double personal = radius * 2.05;

  /// 이름표가 차지하는 높이입니다.
  static const double tagRoom = 40;

  // --- 떠다니기 ---------------------------------------------------------------

  static const double driftX = 26;
  static const double driftXSlow = 20;
  static const double driftY = 24;
  static const double driftYFast = 12;
  static const double push = 9;
  static const double heldPush = 26;
  static const double edgePull = 22;
  static const double avoidBase = 170;
  static const double avoidSlope = 9;
  static const double avoidDepth = 70;

  /// 천천히 흐를 때와 세게 밀렸을 때 속도가 줄어드는 정도입니다.
  static const double calmDrag = .9;
  static const double fastDrag = 1.7;
  static const double fastSpeed = 120;

  /// 위아래로 살짝 출렁이는 폭입니다.
  static const double bob = 7;

  /// 한 번에 계산하는 가장 긴 시간(초)입니다. 화면이 잠깐 멈췄다 돌아와도
  /// 캐릭터가 튀지 않습니다.
  static const double maxStep = .05;

  /// 처음 보일 때 미리 흘려 두는 시간(초)입니다.
  static const double settleSeconds = 6;

  // --- 손으로 만지기 ----------------------------------------------------------

  /// 이만큼 누르고 있으면 잡힙니다.
  static const Duration hold = Duration(milliseconds: 200);

  /// 이보다 많이 끌면 바로 잡힙니다.
  static const double holdSlop = 9;

  /// 톡 쳤을 때 밀려나는 속도와 도는 속도입니다.
  static const double tapPush = 560;
  static const double tapSpin = 5.5;

  /// 던질 때의 가장 빠른 속도입니다.
  static const double throwLimit = 900;
  static const double heldScale = 1.16;
  static const double followRate = 20;

  // --- 표정 -----------------------------------------------------------------

  static const double gazeRate = 9;
  static const double gazeHoldMin = 1.1;
  static const double gazeHoldRange = 1.9;

  /// 시선이 이보다 위·아래로 가면 그 줄의 그림을 씁니다.
  static const double gazeRowSplit = .35;
  static const double blinkSeconds = .17;
  static const double blinkGapMin = 1.6;
  static const double blinkGapRange = 3.4;

  /// 톡 치인 뒤 팔을 들고 있는 시간(초)과 출렁이는 폭입니다.
  static const double pokeSeconds = .9;
  static const double pokeArms = .45;
  static const double pokeSquash = .22;

  /// 다른 사람과 이만큼 겹치게, 이보다 빠르게 부딪히면 놀랍니다.
  static const double bumpOverlap = radius * .35;
  static const double bumpSpeed = 380;
  static const double bumpGap = 3;

  /// 이보다 빠르게 던지면 어지러워합니다.
  static const double flingSpeed = 700;

  /// 이만큼(초) 아무 일이 없으면 졸고, 이만큼 졸면 깹니다.
  static const double calmSeconds = 45;
  static const double napSeconds = 14;

  /// 생일인 사람이 들어왔을 때 모두 웃는 시간(초)입니다.
  static const double cheerSeconds = 6;

  // --- 나타나기·회색 ----------------------------------------------------------

  /// 들어온 사람이 톡 튀어나오는 시간(초)입니다.
  static const double popSeconds = .7;

  /// 색이 빠지거나 돌아오는 빠르기입니다.
  static const double grayRate = 4;
  static const double grayGain = .86;
  static const double grayLift = .1;

  /// 방에서 나간 사람이 작아지며 사라지는 시간(초)입니다.
  static const double leaveSeconds = .32;

  static const Duration fade = Duration(milliseconds: 420);

  // --- 이름표 ----------------------------------------------------------------

  static const double tagTop = radius * 1.02;
  static const double tagHeight = 32;
  static const double tagPadding = 13;
  static const double tagGap = 6;
  static const double tagEdge = 12;
  static const double nameFont = 15;
  static const double noteFont = 13;
  static const double newFont = 11;
  static const double nameMaxWidth = 130;
  static const double kickIcon = 24;
  static const double kickTouch = 44;
  static const Duration tagIn = Duration(milliseconds: 450);
  static const Curve tagCurve = Interval(.5, 1, curve: Curves.easeOut);

  // --- 휴대폰 프로필 ---------------------------------------------------------

  /// 고른 캐릭터를 크게 보여 주는 동그라미입니다(휴대폰 시안 px).
  static const double portrait = 120;
  static const double portraitBob = 4;
  static const double portraitTilt = .035;
  static const Duration portraitCycle = Duration(milliseconds: 3600);

  // --- 비켜 갈 자리 -----------------------------------------------------------

  /// 오른쪽 위의 '○○ 님이 들어왔어요' 알약 자리입니다.
  static Rect _notice(Size size) =>
      Rect.fromLTRB(size.width - 280, 0, size.width, 156);

  /// 입장 화면: 제목·QR·방 코드·게임 고르기·알림입니다.
  static List<Rect> joinObstacles(Size size) => <Rect>[
    Rect.fromLTWH(size.width / 2 - 277, 0, 554, 96),
    Rect.fromCenter(
      center: Offset(size.width / 2, size.height / 2),
      width: 314,
      height: 314,
    ),
    Rect.fromLTRB(0, 730, 350, size.height),
    Rect.fromLTRB(size.width - 264, size.height - 110, size.width, size.height),
    _notice(size),
  ];

  /// 게임 선택 화면: 위쪽 줄·게임 표지·고른 게임 판·알림입니다.
  static List<Rect> lobbyObstacles(Size size) => <Rect>[
    Rect.fromLTRB(0, 0, size.width, 100),
    Rect.fromLTRB(
      size.width / 2 - 372,
      size.height / 2 - 132,
      size.width / 2 + 378,
      size.height,
    ),
    Rect.fromLTRB(size.width - 504, size.height - 234, size.width, size.height),
    _notice(size),
  ];
}
