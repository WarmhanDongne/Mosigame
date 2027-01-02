import 'package:flutter/painting.dart';
import 'package:project00/platform/theme/lobby_prototype_style.dart';
import 'package:project00/platform/theme/platform_paints.dart';

/// 도전과제·상점·결제 요청 화면의 치수와 색입니다(디자인 캔버스 시안 px).
abstract final class LobbyCollectionSpec {
  // --- 홈 카드 -----------------------------------------------------------------
  static const double cardFace = 60;

  // --- 도전과제 시트 ------------------------------------------------------------
  static const double lockedOpacity = .55;
  static const double readyOpacity = .8;
  static const Duration reveal = Duration(milliseconds: 700);
  static const int burstCount = 12;
  static const double burstReach = 82;
  static const double burstDot = 10;

  // --- 상점 구 ------------------------------------------------------------------

  static const int gameSlot = 10;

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
