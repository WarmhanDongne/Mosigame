import 'package:flutter/animation.dart';
import 'package:flutter/painting.dart';
import 'package:project00/platform/theme/lobby_prototype_style.dart';
import 'package:project00/platform/theme/platform_paints.dart';

/// 도전과제·상점·결제 요청 화면의 치수와 색입니다(디자인 캔버스 시안 px).
abstract final class LobbyCollectionSpec {
  // --- 홈 카드 -----------------------------------------------------------------
  static const double cardHeight = 84;
  static const double cardRadius = 24;
  static const double cardFace = 60;

  // --- 도전과제 시트 ------------------------------------------------------------
  static const double statHeight = 34;
  static const double pipHeight = 7;
  static const double itemFace = 128;
  static const double itemStage = 136;
  static const double itemRadius = 22;
  static const double itemStageRadius = 16;
  static const double itemGap = 12;
  static const double itemHeight = 282;
  static const double actionHeight = 44;
  static const double actionRadius = 14;
  static const double lockedOpacity = .55;
  static const double readyOpacity = .8;
  static const Duration reveal = Duration(milliseconds: 700);
  static const int burstCount = 12;
  static const double burstReach = 82;
  static const double burstDot = 10;

  /// 알림이 떠 있는 시간입니다.
  static const Duration toast = Duration(milliseconds: 1800);

  // --- 상점 구 ------------------------------------------------------------------

  /// 한 바퀴 스무 칸입니다. 캐릭터는 0번 칸부터, 게임은 [gameSlot]번 칸부터
  /// 앉습니다.
  static const double slotDegrees = 18;
  static const int gameSlot = 10;
  static const int gameSlots = 10;
  static const double shelfRadius = 712;
  static const double shelfPerspective = 900;
  static const double shelfHeight = 268;
  static const double shelfTile = 212;
  static const double shelfTileRadius = 26;

  /// 이보다 돌아간 칸은 뒷면이거나 화면 밖이라 그리지 않습니다.
  static const double shelfVisibleDegrees = 50;

  /// 한 칸을 넘기는 데 필요한 손가락 거리입니다.
  static const double dragPerSlot = 190;
  static const Duration shelfStep = Duration(milliseconds: 500);
  static const Duration shelfTurn = Duration(milliseconds: 850);
  static const Curve shelfCurve = Cubic(.32, .72, 0, 1);
  static const double thumb = 64;

  // --- 결제할 사람 ---------------------------------------------------------------
  static const double payerFace = 130;
  static const double payerWidth = 150;
  static const double payerFont = 20;

  /// 랜덤 뽑기가 한 사람씩 옮겨 가는 간격입니다. 뒤로 갈수록 느려집니다.
  static const List<int> drawIntervals = <int>[
    70, 70, 70, 70, 80, 80, 90, 100, 120, 140, 170, 210, 260, 330, 420, //
  ];

  /// 캐릭터마다 다른 바탕색입니다. 얼굴 그림의 동그라미와 같은 색입니다.
  static Color tint(String characterId) =>
      PlatformPaints.lobbyCharacterTints[characterId] ??
      LobbyProtoStyle.primarySoft;

  /// 아직 풀지 않은 캐릭터의 바탕입니다.
  static const Color lockedTint = PlatformPaints.lobbyLockedTint;

  /// 해금할 때 터지는 색종이입니다.
  static List<Color> get burstColors => <Color>[
    LobbyProtoStyle.primary,
    PlatformPaints.lobbyAway,
    PlatformPaints.lobbyNoticeRose,
    PlatformPaints.lobbySuccess,
    PlatformPaints.lobbyGoogle,
  ];

  /// 색을 뺀 그림입니다(잠긴 캐릭터·연결이 끊긴 사람).
  static const ColorFilter gray = ColorFilter.matrix(<double>[
    0.2126, 0.7152, 0.0722, 0, 0, //
    0.2126, 0.7152, 0.0722, 0, 0, //
    0.2126, 0.7152, 0.0722, 0, 0, //
    0, 0, 0, 1, 0,
  ]);
}
