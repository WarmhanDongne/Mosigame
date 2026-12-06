// [game_liars_poker.dart] 라이어스 포커의 기본 정보와
// 휴대폰·태블릿 보드를 앱의 게임 등록 시스템에 연결하는 파일이다.

// ========================[ import ]==========================
import 'package:flutter/widgets.dart';
import 'package:game_kit/core/layout/app_orientation.dart';
import 'package:game_kit/localization/game_locale.dart';
import 'package:game_kit/template_game.dart';
import 'package:game_liars_poker/phone/phone_board.dart';
import 'package:game_liars_poker/tablet/tablet_board.dart';
import 'package:game_liars_poker/shared/services/game_service.dart';
import 'package:game_kit/player_layouts/models/player_layout.dart';
import 'package:game_kit/models/game_room_context.dart';
import 'package:game_liars_poker/game_assets.dart';
import 'package:game_liars_poker/gen/assets.gen.dart';
import 'package:game_kit/recovery/widgets/critical_network_guard.dart';
import 'package:game_kit/shared/widgets/game_route_exit.dart';
import 'package:game_kit/tutorial/game_tutorial.dart';
import 'package:game_liars_poker/tutorial/liars_tutorial.dart';

// ============================================================

// LiarsPokerGame
// │
// ├─ ① 게임 기본 정보 → id, 이름, 인원, 이미지
// ├─ ② 서버 연결 → 시작·퇴장 명령과 서비스
// └─ ③ 기기별 화면 → phone_board·tablet_board

// ---------------------------------------------------------------------------
// 라이어스포커 플랫폼 연결
// ---------------------------------------------------------------------------
class LiarsPokerGame extends TemplateGame {
  const LiarsPokerGame();

  // ---------------------------------------------------------------------------
  // 게임 목록에 보여줄 기본 정보
  // ---------------------------------------------------------------------------
  @override
  String get id => 'liars_poker';
  @override
  String get title =>
      GameLocale.select(ko: '라이어스', en: 'Liars', zhHans: '说谎者', zhHant: '說謊者');
  @override
  String get leaveFunctionName => 'game_liars_poker_leave_game';
  @override
  PhoneGameOrientation get phoneOrientation =>
      PhoneGameOrientation.portraitAndLandscape;
  @override
  Color get tableColor => const Color(0xFF351707);
  @override
  ImageProvider? get tableBackgroundImage => null;
  // 자리 배치 완료 연출은 게임의 월넛 테이블과 이어지는 '월넛 살롱' 시안
  // (월넛 상판·빨간 가죽 띠·진실/거짓 카드, 월넛 등받이·빨간 가죽 의자)을 씁니다.
  @override
  ImageProvider get layoutTableImage =>
      Assets.games.liarsPoker.images.layout.layoutTable.game.provider();

  @override
  ImageProvider get layoutChairImage =>
      Assets.games.liarsPoker.images.layout.layoutChair.game.provider();

  // 자리 배치 뒤 처음 하는 사람이 있으면 태블릿·휴대폰 튜토리얼을 먼저 봅니다.
  @override
  GameTutorial get tutorial => const LiarsPokerQuickTutorial();

  // 자동 안내는 실제 손패가 모두 펼쳐진 뒤 휴대폰 게임 화면 위에서 실행합니다.
  // 게임 상세·게임 내부에서 수동으로 여는 규칙 설명은 그대로 유지합니다.
  @override
  bool get runsTutorialBeforeGameStart => false;

  // ---------------------------------------------------------------------------
  // 서버 게임 시작과 상태 구독
  // ---------------------------------------------------------------------------
  /// Cloud Functions의 게임 시작 명령을 호출하는 쓰기 전용 서비스입니다.
  @override
  Future<void> startGame(String roomCode, {Map<String, Object?>? options}) =>
      LiarsPokerService().command.startGame(roomCode: roomCode);

  @override
  Stream<String?> watchStatus(String roomCode) => LiarsPokerService().query
      .watchStatus(roomCode)
      .map((event) => event.snapshot.value as String?);

  // ---------------------------------------------------------------------------
  // 휴대폰 게임 화면 연결
  // ---------------------------------------------------------------------------
  @override
  Widget buildPhoneScreen({
    required String roomCode,
    required GameRoomContext provider,
    required Future<bool> Function() onExitRoom,
  }) {
    return Builder(
      builder: (context) => CriticalNetworkGuard(
        provider: provider,
        onExit: () => Navigator.of(context).popUntil((route) => route.isFirst),
        child: LiarsPokerPhoneGame(
          roomCode: roomCode,
          provider: provider,
          gameService: LiarsPokerService(),
          onExitRoom: onExitRoom,
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 태블릿 게임 화면 연결
  // ---------------------------------------------------------------------------
  @override
  Widget buildTabletScreen({
    required PlayerLayoutModel playerLayout,
    required GameRoomContext provider,
    required String roomCode,
  }) {
    return Builder(
      builder: (context) => CriticalNetworkGuard(
        provider: provider,
        exitLabel: '대기실로'.localized,
        onExit: () => exitGameRoute(context),
        child: LiarsPokerTabletGame(
          playerLayout: playerLayout,
          provider: provider,
          roomCode: roomCode,
          gameService: LiarsPokerService(),
        ),
      ),
    );
  }
}
