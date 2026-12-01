// game_eleven.dart: ELEVEN 등록 정보와 두 기기의 board를 연결합니다.
//
// - [Package] : ELEVEN (기획명 '흑과 백 리버스')
// - [GameEntry] : 게임 패키지를 플랫폼에 연결하는 진입 계약을 구현함
//
// 계약: docs/engineering/ELEVEN_GAME_CONTRACT.md · 작업: ELEVEN-01 S4

// ========================[ import ]==========================
import 'package:flutter/material.dart';
import 'package:game_kit/core/layout/app_orientation.dart';
import 'package:game_kit/localization/game_locale.dart';
import 'package:game_kit/models/game_room_context.dart';
import 'package:game_kit/player_layouts/models/player_layout.dart';
import 'package:game_kit/player_layouts/services/player_slot_positions.dart';
import 'package:game_kit/recovery/widgets/critical_network_guard.dart';
import 'package:game_kit/template_game.dart';
import 'package:game_kit/tutorial/game_tutorial.dart';
import 'package:game_eleven/game_copy.dart';
import 'package:game_eleven/phone/phone_board.dart';
import 'package:game_eleven/preview/seat_layout.dart';
import 'package:game_eleven/preview/seat_positions.dart';
import 'package:game_eleven/shared/noir/noir_tokens.dart';
import 'package:game_eleven/shared/services/command_service.dart';
import 'package:game_eleven/shared/services/game_service.dart';
import 'package:game_eleven/tablet/tablet_board.dart';
import 'package:game_eleven/tutorial/eleven_tutorial.dart';

// ============================================================

class ElevenGame extends TemplateGame {
  const ElevenGame();

  @override
  String get id => 'eleven';

  @override
  String get title => ElevenCopy.title;

  /// 정확히 2명. 서버도 다른 인원은 시작을 거절합니다(계약 1절).
  @override
  int? get fixedPlayerCount => 2;

  @override
  String get leaveFunctionName => ElevenFunctions.leaveGame;

  /// 로비 상세 '게임 설명 전체 보기'에서 여는 1분 요약(자동 진행)입니다.
  @override
  GameTutorial get tutorial => const ElevenQuickTutorial();

  /// 게임 시작 전 자동 진행과 게임 안 룰북 '게임 설명 다시 보기'에서 여는
  /// 첫 플레이 튜토리얼입니다(안내·연습). 완료 기록은 1분 요약과 따로 남깁니다.
  @override
  GameTutorial get firstPlayTutorial => const ElevenFirstPlayTutorial();

  /// 노션 개발 계획: 휴대폰은 시안의 가로 플레이 화면(목업 비율 약 2:1).
  /// 플랫폼 대기 화면이 이 값으로 [AppOrientation.applyPhoneGame]을 호출합니다.
  @override
  PhoneGameOrientation get phoneOrientation =>
      PhoneGameOrientation.landscapeOnly;

  /// 자리 배치 뒤 테이블이 화면을 덮는 색입니다. 게임 테이블(`.stage`)과 같은 먹색입니다.
  @override
  Color get tableColor => ElevenNoirColors.table;

  @override
  ImageProvider? get tableBackgroundImage => null;

  /// 자리 배치 화면 가운데 태블릿 표시를 기본 가로 모양(회전 없음)으로 둡니다.
  /// 시안 SeatEleven: 두 사람이 태블릿의 긴 변을 사이에 두고 위·아래로 앉습니다.
  /// 회전하지 않으므로 '태블릿'·'테이블 중앙' 글자도 똑바로 읽힙니다.
  @override
  int get layoutTabletMarkerQuarterTurns => 0;

  /// 2인 고정 게임이라 섞기·모서리 자리 전환이 필요 없습니다(시안 SeatEleven).
  @override
  bool get layoutShowsSeatTools => false;

  /// 시안: 대기실·설정 완료 버튼 모두 화면 가장자리에서 24.
  @override
  double? get layoutEdgeMargin => 24;

  /// 시안: 이름 카드를 테이블 위·아래에 같은 간격(44)으로 둡니다.
  @override
  SeatingCardPositionsBuilder? get layoutSeatPositionsBuilder =>
      elevenSeatingCardTopLeftPositions;

  /// 자리 배치 완료 연출: 흑·백 사선 원탁과 가운데 물음표 카드.
  @override
  Widget? buildLayoutTable(BuildContext context) => const ElevenLayoutTable();

  /// 자리 배치 완료 연출: 첫 자리는 흑 카드, 둘째 자리는 백 카드.
  @override
  Widget? buildLayoutChair(BuildContext context, int seatIndex) =>
      ElevenLayoutSeat(seatIndex: seatIndex);

  @override
  Future<void> startGame(String roomCode, {Map<String, Object?>? options}) =>
      ElevenService().command.startGame(roomCode: roomCode);

  @override
  Stream<String?> watchStatus(String roomCode) => ElevenService().query
      .watchStatus(roomCode)
      .map((event) => event.snapshot.value as String?);

  @override
  Widget buildPhoneScreen({
    required String roomCode,
    required GameRoomContext provider,
    required Future<bool> Function() onExitRoom,
  }) => Builder(
    builder: (context) => CriticalNetworkGuard(
      provider: provider,
      onExit: () => Navigator.of(context).maybePop(),
      child: ElevenPhoneGame(
        roomCode: roomCode,
        provider: provider,
        onExitRoom: onExitRoom,
      ),
    ),
  );

  @override
  Widget buildTabletScreen({
    required PlayerLayoutModel playerLayout,
    required GameRoomContext provider,
    required String roomCode,
  }) => Builder(
    builder: (context) => CriticalNetworkGuard(
      provider: provider,
      exitLabel: GameLocale.select(
        ko: '대기실로',
        en: 'To lobby',
        zhHans: '返回大厅',
        zhHant: '返回大廳',
      ),
      onExit: () => Navigator.of(context).maybePop(),
      child: ElevenTabletGame(roomCode: roomCode, provider: provider),
    ),
  );
}
