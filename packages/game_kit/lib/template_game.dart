// [template_game.dart] 는 모든 게임이 따라야 하는 공통 규칙을 정의하는 파일이다.
//
// - [GameCatalog] : 등록된 게임 목록 관리
// - [GameGateway] : 게임 시작, 상태 구독 등 서버 통신 규칙
// - [TemplateGame] : 실제 게임들이 공통으로 구현해야 하는 전체 규칙
//
// [FinalCallGame], [LiarsPokerGame] 같은 실제 게임은 [TemplateGame]을 상속하며,
// 템플릿에 선언된 필수 함수와 값을 구현해야 한다.
//
// - [abstract] : 직접 생성하지 않고 상속해서 사용
// - [interface] : 구현해야 할 규칙 정의
// - [final] : 다른 클래스가 상속하지 못하게 함
// - [Widget] : Flutter 화면 요소를 반환하는 타입
//
// 즉, 게임마다 구조가 달라지는 것을 막고
// 플랫폼에서 모든 게임을 같은 방식으로 다루기 위해 필요한 파일이다.

// ========================[ import ]==========================
import 'package:flutter/widgets.dart';
import 'package:game_kit/core/layout/app_orientation.dart';
import 'package:game_kit/player_layouts/models/player_layout.dart';
import 'package:game_kit/player_layouts/services/player_slot_positions.dart';
import 'package:game_kit/models/game_room_context.dart';
import 'package:game_kit/tutorial/game_tutorial.dart';

// ============================================================

//==========[ 게임 목록 관리 규칙 ]==========
abstract interface class GameCatalog {
  //[목록조회] 등록되어 있는 전체 게임
  Iterable<TemplateGame> get games;

  //[게임검색] id로 등록된 게임 찾기
  TemplateGame? find(String id);
}

//==========[ 비어 있는 기본 카탈로그 ]==========
final class EmptyGameCatalog implements GameCatalog {
  const EmptyGameCatalog();

  //[목록조회] 등록된 게임 없음
  @override
  Iterable<TemplateGame> get games => const <TemplateGame>[];

  //[게임검색] 항상 null 반환
  @override
  TemplateGame? find(String id) => null;
}

//==========[ 서버 통신 규칙 ]==========
abstract interface class GameGateway {
  //[시작요청] 서버에 게임 시작 요청
  Future<void> startGame(String roomCode, {Map<String, Object?>? options});

  //[상태구독] 서버의 게임 상태 실시간 감시
  Stream<String?> watchStatus(String roomCode);
}

//==========[ 게임 공통 규칙 ]==========
abstract class TemplateGame implements GameGateway {
  const TemplateGame();

  //==========[ 기본 정보 ]==========

  //[식별정보] 서버에서 사용하는 게임 id
  String get id;

  //[표시정보] 사용자에게 보여주는 게임 이름
  String get title;

  //[에셋버전] 게임 실행에 필요한 에셋 버전
  // 번들 게임이면 0
  // 다운로드 게임이면 해당 게임이 요구하는 버전
  int get requiredAssetVersion => 0;

  //[인원설정] 게임에 필요한 플레이어 인원
  // 고정 인원이면 => 고정 숫자
  // Firestore의 최소/최대 인원을 사용할 경우 => null
  int? get fixedPlayerCount => null;

  /// 지원 인원이 불연속일 때 사용합니다. null이면 기존 고정 인원/카탈로그를 따릅니다.
  List<int>? get supportedPlayerCounts =>
      fixedPlayerCount == null ? null : [fixedPlayerCount!];

  //[퇴장처리] 게임 도중 퇴장할 때 사용할 Cloud Function 이름
  String get leaveFunctionName;

  //[화면방향] 휴대폰에서 지원하는 화면 방향
  // 가로 / 세로 / 둘 다
  PhoneGameOrientation get phoneOrientation;

  //==========[ 에셋 ]==========
  //없으면 null => 기본 이미지나 아이콘 사용

  //[테이블색상]
  Color get tableColor;

  //[테이블배경]
  ImageProvider? get tableBackgroundImage;

  //[테이블이미지]
  ImageProvider? get layoutTableImage => null;

  /// 게임별 자리 배치 좌표입니다. null이면 공용 원형 좌표를 사용합니다.
  SeatingCardPositionsBuilder? get layoutSeatPositionsBuilder => null;

  /// 공용 자리 배치 화면에서 `섞기` 버튼을 표시할지입니다.
  /// 게임별로 false를 재정의하면 해당 기능만 숨깁니다.
  bool get showSeatShuffleButton => true;

  /// 공용 자리 배치 화면에서 `모서리 자리 / 면 자리` 전환 버튼을 표시할지입니다.
  /// 게임별로 false를 재정의해 고정 배치만 사용할 수 있습니다.
  bool get showSeatLayoutModeButton => true;

  /// true면 자리 배치 뒤 테이블 확대 대신 한지 창호문이 닫혔다 열리며
  /// 게임 화면을 공개합니다(윷놀이 디자인의 입장 연출).
  bool get usesDoorEntrance => false;

  /// 자리 배치 화면 가운데 '태블릿' 표시를 시계 방향으로 돌릴 횟수(90도 단위)입니다.
  /// 실제 태블릿을 놓는 방향에 맞춥니다. 0이면 가로로 둔 기본 모양입니다.
  int get layoutTabletMarkerQuarterTurns => 0;

  /// 자리 배치 화면 상단의 '섞기'·'모서리 자리' 버튼을 보일지입니다.
  /// false면 버튼을 숨기고 자리 방식을 게임 기본 방식으로 고정합니다.
  bool get layoutShowsSeatTools => true;

  /// 자리 배치 화면의 대기실·설정 완료 버튼이 화면 가장자리에서 떨어질 여백입니다.
  /// null이면 공용 기본 여백을 씁니다.
  double? get layoutEdgeMargin => null;

  //[의자이미지]
  ImageProvider? get layoutChairImage => null;

  /// 자리 배치 완료 연출의 가운데 테이블을 그림 대신 위젯으로 그립니다.
  /// null이면 [layoutTableImage] 또는 [tableColor] 원형 테이블을 씁니다.
  Widget? buildLayoutTable(BuildContext context) => null;

  /// 자리 배치 완료 연출의 의자 자리를 위젯으로 그립니다. 테이블을 향해
  /// 돌리지 않고 똑바로 세워 둡니다. null이면 [layoutChairImage]를 씁니다.
  Widget? buildLayoutChair(BuildContext context, int seatIndex) => null;

  //==========[ 튜토리얼 ]==========

  //[첫플레이] 자리 배치가 끝난 뒤 게임 시작 전에 보여 줄 튜토리얼
  // 없으면 null => 바로 게임 시작
  // 참가자 중 한 명이라도 이 게임 튜토리얼을 안 봤으면 태블릿·휴대폰에 함께 띄웁니다.
  GameTutorial? get tutorial => null;

  /// 게임 시작 전 자동 진행과 게임 안 룰북 '게임 설명 다시 보기'에 쓰는 튜토리얼입니다.
  ///
  /// 기본값은 [tutorial]입니다. 로비 상세의 짧은 요약([tutorial])과 게임 안의
  /// 첫 플레이 튜토리얼을 따로 두는 게임만 덮어씁니다. 두 튜토리얼의
  /// [GameTutorial.progressId]는 서로 달라야 합니다.
  GameTutorial? get firstPlayTutorial => tutorial;

  /// 등록된 튜토리얼을 자리 배치 직후 자동으로 실행할지입니다.
  ///
  /// false여도 게임 상세와 게임 내부에서 수동으로 여는 설명은 유지됩니다.
  /// 실제 게임 화면이 준비된 뒤 개인 조작 안내를 보여 주는 게임에서만 끕니다.
  bool get runsTutorialBeforeGameStart => tutorial != null;

  //==========[ 게임 시작 ]==========

  //[게임시작] 좌석 배치 또는 시작 설정 완료 후 서버에 게임 시작 요청
  // roomCode => 시작할 방 코드
  // options => 게임별 추가 시작 설정
  @override
  Future<void> startGame(String roomCode, {Map<String, Object?>? options});

  //==========[ 게임 상태 ]==========

  //[상태구독]
  //[waiting / starting / playing / result / finished]
  @override
  Stream<String?> watchStatus(String roomCode);

  // ========================[ 게임 화면 ]==========================

  //=============[ 게임 진입 ]=============
  //[     좌석 위치 지정 / 게임 시작 요청     ]
  Widget? buildStartSetupScreen({
    //[Dto] 좌석정보
    required PlayerLayoutModel layout,

    //[요청] 좌석 저장/게임 준비
    required Future<bool> Function(
      PlayerLayoutModel layout, {
      Map<String, Object?>? options,
    })
    onPrepare,
    //[이동] 게임 화면 이동
    required void Function(PlayerLayoutModel layout) onComplete,

    //[요청] 퇴장/종료
    required Future<bool> Function() onCancel,
  }) => null;

  //==========[ UI ]==========

  //[휴대폰]
  Widget buildPhoneScreen({
    required String roomCode,
    required GameRoomContext provider,
    required Future<bool> Function() onExitRoom,
  });

  //[태블릿]
  Widget buildTabletScreen({
    required PlayerLayoutModel playerLayout,
    required GameRoomContext provider,
    required String roomCode,
  });
}
