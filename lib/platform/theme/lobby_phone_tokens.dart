import 'package:flutter/animation.dart';
import 'package:project00/platform/theme/lobby_prototype_style.dart';
import 'package:project00/platform/theme/platform_paints.dart';

/// 휴대폰 로비와 방 화면의 치수·색·시간입니다(디자인 캔버스 '휴대폰 로비 2안', 390×844).
///
/// 로비는 창을 띄우지 않고 한 화면의 요소가 자리를 옮기며 바뀝니다. 그래서 자리를
/// 옮기는 시간과 곡선을 모두 이 파일의 값으로 맞춥니다.
abstract final class PhoneLobbySpec {
  /// 글자·입장 칸·캐릭터가 자리를 옮기는 시간과 곡선입니다.
  static const Duration fly = Duration(milliseconds: 600);
  static const Curve curve = Cubic(.3, 1, .35, 1);

  /// 내용이 한 줄씩 떠오르는 시간과 간격입니다.
  static const Duration rise = Duration(milliseconds: 550);
  static const Duration riseStep = Duration(milliseconds: 50);
  static const int riseSteps = 8;
  static const double riseFrom = 54;
  static const Duration fade = Duration(milliseconds: 300);

  /// 캐릭터를 눌렀을 때 웃는 시간과 뛰는 시간입니다.
  static const Duration laugh = Duration(milliseconds: 1300);
  static const Duration hop = Duration(milliseconds: 600);
  static const Duration sway = Duration(milliseconds: 3400);
  static const double swayAngle = .026;

  /// 배경의 게임 조각이 한 칸 흘러가는 시간입니다.
  static const Duration drift = Duration(seconds: 16);
  static const double patternCell = 156;

  /// 친구가 방에 떨어지듯 들어오는 시간입니다.
  static const Duration drop = Duration(milliseconds: 700);

  /// 표지가 탁자 위 태블릿으로 줄거나 화면을 채우는 시간입니다.
  static const Duration cover = Duration(milliseconds: 700);
  static const Duration seatPulse = Duration(milliseconds: 1000);

  static const double side = 20;
  static const double cardRadius = 28;

  /// 둥근 단추의 글자 크기입니다. 화면 아래의 큰 단추, 가운데 단추, 칸 안의 작은
  /// 단추 순서입니다.
  static const double buttonText = 18;
  static const double buttonTextLarge = 19;
  static const double buttonTextMedium = 17;
  static const double buttonTextSmall = 16;

  /// 이름표의 글자 크기입니다. 여러 명일 때, 적을 때, 나 혼자 크게 보일 때입니다.
  static const double tagTextCrowd = 14;
  static const double tagText = 15;
  static const double tagTextMine = 16;

  /// 방 화면의 짙은 바탕입니다. 키 컬러를 따라 행사 색으로 바뀝니다.
  static Color get night => Color.alphaBlend(
    _black.withValues(alpha: .34),
    LobbyProtoStyle.primaryDeep,
  );
  static const Color _black = Color(0xFF000000);
  static Color get nightSoft => LobbyProtoStyle.surfaceA(.86);

  /// 탁자의 밝은 테두리입니다.
  static Color get tableRim =>
      Color.alphaBlend(LobbyProtoStyle.surfaceA(.14), LobbyProtoStyle.primary);

  /// 흰 바탕 위 연보라 칸과 배경 무늬입니다.
  static Color get card => LobbyProtoStyle.primarySoft;
  static Color get pattern =>
      Color.alphaBlend(LobbyProtoStyle.surfaceA(.2), card);

  /// 내 자리·내 이름표의 노란색입니다.
  static const Color me = PlatformPaints.lobbyMeMark;
}
