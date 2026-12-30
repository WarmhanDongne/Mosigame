import 'package:flutter/animation.dart';
import 'package:flutter/painting.dart';
import 'package:project00/platform/theme/lobby_prototype_style.dart';
import 'package:project00/platform/theme/platform_paints.dart';

/// 새 로비 팝업의 치수입니다(디자인 캔버스 '모달 새 디자인').
///
/// 값은 모두 시안 px이며, 그릴 때 화면 비율(휴대폰 390×844, 태블릿
/// 1194×834)에 맞춰 줄이거나 늘립니다. 팝업 위젯은 숫자를 직접 쓰지 않고
/// 이 값을 씁니다.
final class LobbyModalSpec {
  const LobbyModalSpec._({
    required this.width,
    required this.wideWidth,
    required this.radius,
    required this.padding,
    required this.statusPadding,
    required this.badge,
    required this.badgeIcon,
    required this.badgeRing,
    required this.badgeHalo,
    required this.badgeGap,
    required this.titleSize,
    required this.messageSize,
    required this.messageGap,
    required this.actionsGap,
    required this.buttonHeight,
    required this.buttonRadius,
    required this.buttonFont,
    required this.buttonGap,
    required this.dotSize,
    required this.dotsGap,
    required this.panelRadius,
    required this.panelPadding,
    required this.smallText,
    required this.headerIcon,
    required this.headerIconRadius,
    required this.buttonPadding,
    required this.buttonIcon,
    required this.panelGap,
    required this.headerTitle,
    required this.compactText,
    required this.labelText,
    required this.listLabelWidth,
    required this.listRowPadding,
  });

  /// 누르는 곳의 최소 크기와 본문 목록의 줄 높이입니다.
  static const double touchTarget = 44;
  static const double listHeight = 1.5;
  static const double inlineGap = 4;

  /// 제목·설명의 줄 높이와 제목 자간입니다(휴대폰·태블릿 공통).
  static const double titleHeight = 1.3;
  static const double titleLetterSpacing = -.3;
  static const double messageHeight = 1.55;

  /// 카드 폭입니다. [wideWidth]는 통계 동의처럼 목록이 있는 카드에 씁니다.
  final double width;
  final double wideWidth;
  final double radius;
  final EdgeInsets padding;

  /// 진행 카드(나가는 중)는 버튼이 없어 아래 여백이 조금 깁니다.
  final EdgeInsets statusPadding;

  /// 맨 위 동그란 표시(캐릭터·아이콘)입니다.
  final double badge;
  final double badgeIcon;
  final double badgeRing;
  final double badgeHalo;
  final double badgeGap;

  final double titleSize;
  final double messageSize;
  final double messageGap;
  final double actionsGap;

  final double buttonHeight;
  final double buttonRadius;
  final double buttonFont;
  final double buttonGap;

  final double dotSize;
  final double dotsGap;

  /// 점검 시간·통계 항목처럼 카드 안에 까는 연보라 판입니다.
  final double panelRadius;
  final EdgeInsets panelPadding;
  final double smallText;

  /// 통계 동의처럼 제목 왼쪽에 두는 네모 아이콘입니다.
  final double headerIcon;
  final double headerIconRadius;

  /// 버튼 좌우 안쪽 여백과 버튼 안 아이콘 크기입니다.
  final double buttonPadding;
  final double buttonIcon;

  /// 설명 아래 연보라 판까지의 간격입니다.
  final double panelGap;

  /// 통계 동의·방침처럼 왼쪽 정렬 카드의 제목 크기입니다.
  final double headerTitle;

  /// 목록 본문·작은 설명과 항목 이름 크기입니다.
  final double compactText;
  final double labelText;

  /// 목록에서 항목 이름 칸의 폭과 한 줄의 위아래 여백입니다.
  final double listLabelWidth;
  final double listRowPadding;

  static const phone = LobbyModalSpec._(
    width: 342,
    wideWidth: 342,
    radius: 28,
    padding: EdgeInsets.fromLTRB(22, 28, 22, 20),
    statusPadding: EdgeInsets.fromLTRB(22, 28, 22, 30),
    badge: 72,
    badgeIcon: 34,
    badgeRing: 4,
    badgeHalo: 3,
    badgeGap: 18,
    titleSize: 22,
    messageSize: 14,
    messageGap: 8,
    actionsGap: 22,
    buttonHeight: 54,
    buttonRadius: 16,
    buttonFont: 16,
    buttonGap: 10,
    dotSize: 10,
    dotsGap: 20,
    panelRadius: 16,
    panelPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 4),
    smallText: 12,
    headerIcon: 48,
    headerIconRadius: 16,
    buttonPadding: 12,
    buttonIcon: 19,
    panelGap: 20,
    headerTitle: 20,
    compactText: 13,
    labelText: 12,
    listLabelWidth: 52,
    listRowPadding: 9,
  );

  static const tablet = LobbyModalSpec._(
    width: 480,
    wideWidth: 560,
    radius: 30,
    padding: EdgeInsets.fromLTRB(30, 34, 30, 26),
    statusPadding: EdgeInsets.fromLTRB(30, 34, 30, 34),
    badge: 84,
    badgeIcon: 40,
    badgeRing: 5,
    badgeHalo: 4,
    badgeGap: 18,
    titleSize: 26,
    messageSize: 16,
    messageGap: 10,
    actionsGap: 26,
    buttonHeight: 58,
    buttonRadius: 18,
    buttonFont: 17,
    buttonGap: 12,
    dotSize: 11,
    dotsGap: 22,
    panelRadius: 18,
    panelPadding: EdgeInsets.symmetric(horizontal: 18, vertical: 6),
    smallText: 13,
    headerIcon: 56,
    headerIconRadius: 18,
    buttonPadding: 12,
    buttonIcon: 20,
    panelGap: 22,
    headerTitle: 24,
    compactText: 15,
    labelText: 14,
    listLabelWidth: 64,
    listRowPadding: 11,
  );
}

/// 팝업 맨 위 동그란 표시의 색 묶음입니다.
final class LobbyModalTone {
  const LobbyModalTone._({
    required this.background,
    required this.foreground,
    this.halo,
  });

  final Color background;
  final Color foreground;

  /// 동그라미 바깥 연한 테두리입니다. 없으면 그리지 않습니다.
  final Color? halo;

  /// 기본 보라(공지·카메라·통계).
  static LobbyModalTone get primary => LobbyModalTone._(
    background: LobbyProtoStyle.primarySoft,
    foreground: LobbyProtoStyle.primary,
  );

  /// 캐릭터 얼굴 둘레(나가기 확인).
  static LobbyModalTone get avatar => LobbyModalTone._(
    background: PlatformPaints.lobbySurface,
    foreground: LobbyProtoStyle.primary,
    halo: LobbyProtoStyle.primarySoft,
  );

  /// 시즌 공지입니다.
  static LobbyModalTone get season => LobbyModalTone._(
    background: PlatformPaints.lobbyNoticeWarm,
    foreground: LobbyProtoStyle.primary,
    halo: PlatformPaints.lobbyNoticeRose,
  );

  /// 서버 점검입니다.
  static const maintenance = LobbyModalTone._(
    background: PlatformPaints.lobbyNoticeWarm,
    foreground: PlatformPaints.lobbyMaintenanceText,
  );
}

/// 새 로비 팝업이 뜨고 닫히는 움직임입니다(시안: 원형 대신 아래에서 살짝
/// 떠오르며 나타나고, 시트는 아래에서 올라옵니다).
abstract final class LobbyModalMotionSpec {
  /// 가운데 카드: 아래로 [rise]만큼, [scaleFrom] 크기에서 시작해 제자리로 옵니다.
  static const Duration enter = Duration(milliseconds: 320);
  static const Duration exit = Duration(milliseconds: 220);
  static const double rise = 24;
  static const double scaleFrom = .96;

  /// 아래에서 올라오는 시트(내 정보·언어)입니다.
  static const Duration sheetEnter = Duration(milliseconds: 420);
  static const Duration sheetExit = Duration(milliseconds: 340);

  /// 로비 시트와 같은 감속 곡선입니다(시안 cubic-bezier(.32,.72,0,1)).
  static const Curve enterCurve = Cubic(.32, .72, 0, 1);
  static const Curve exitCurve = Curves.easeInCubic;
}

/// 아래에서 올라오는 '내 정보' 시트의 치수입니다(휴대폰 시안 px).
abstract final class LobbySheetSpec {
  /// 화면 맨 위에서 시트가 시작하는 거리입니다(상태 표시줄 아래).
  static const double top = 44;
  static const double radius = 32;
  static const double handleWidth = 44;
  static const double handleHeight = 5;
  static const EdgeInsets headerPadding = EdgeInsets.fromLTRB(20, 12, 20, 10);
  static const EdgeInsets bodyPadding = EdgeInsets.fromLTRB(16, 4, 16, 28);
  static const double titleSize = 22;
  static const double closeSize = 44;
  static const double sectionGap = 12;
  static const double sectionRadius = 24;
  static const EdgeInsets sectionPadding = EdgeInsets.all(16);
  static const double avatar = 72;
  static const double fieldHeight = 50;
  static const double fieldRadius = 16;
  static const double fieldText = 18;
  static const double labelText = 13;
  static const double smallText = 12;
  static const double bodyText = 15;
  static const double rowTitle = 16;
  static const double rowHeight = 56;
  static const double switchWidth = 52;
  static const double switchHeight = 32;
  static const double gridGap = 12;
  static const double providerHeight = 50;
  static const double providerMark = 30;
  static const double buttonHeight = 54;
  static const double buttonRadius = 16;
  static const double buttonFont = 16;
  static const double rollPadding = 13;
}
