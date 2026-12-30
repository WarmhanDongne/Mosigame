// 시스템 맵 'ELEVEN' 화면 단계 캡처입니다(이슈 #343).
// 실제 ElevenTabletBoardView·ElevenPhoneNoirView를 검수 fixture 상태로 띄워 찍습니다.
// 서버·Firebase에는 연결하지 않습니다. 연출 없이(animate: false) 각 단계가 끝난
// 또렷한 화면을 그리므로 화면 전환 도중 프레임이 섞이지 않습니다.
// 실행: tool/system_map_shots/run.sh eleven
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_eleven/phone/noir_view.dart';
import 'package:game_eleven/shared/models/game_state.dart';
import 'package:game_eleven/shared/noir/noir_motion.dart';
import 'package:game_eleven/shared/noir/noir_tokens.dart';
import 'package:game_eleven/shared/services/public_state_mapper.dart';
import 'package:game_eleven/tablet/providers/game_stage.dart';
import 'package:game_eleven/tablet/widgets/noir_board.dart';

import '../phone/screen_fixtures.dart';
import '../support/eleven_test_support.dart';
import '../tablet/screen_fixtures.dart';

/// 저장소 루트의 build/system_map_shots입니다(run.sh가 WebP로 바꿔 옮깁니다).
const _outDir = '../../build/system_map_shots';

/// 화면에 보일 두 사람입니다. a가 '나'(휴대폰 주인)입니다.
const _players = {'a': ('양동이', 'bear'), 'b': ('팝콘', 'cat')};

final _key = GlobalKey();

/// 시스템 맵 gameGuideShots.eleven 순서입니다. (태블릿 화면, 휴대폰 상태, 점수)
final _stages = <String, (ElevenTabletScreen, PhoneCase, Map<String, int>)>{
  // 선공 뽑기: 태블릿은 뒤집힌 공용 카드 11장, 휴대폰은 내 차례 안내입니다.
  'draw': (ElevenTabletScreen.t01DrawStart, _phone('G1'), {'a': 0, 'b': 0}),
  // 두 숫자 공개: 큰 숫자가 1라운드 선공입니다(태블릿 fixture: 7 vs 11, 팝콘 선공).
  'draw_reveal': (
    ElevenTabletScreen.t03DrawReveal,
    _revealWinner,
    {'a': 0, 'b': 0},
  ),
  // 1라운드 선공 차례: 휴대폰에서 타일을 고른 상태(제출 전)와 타이머입니다.
  'first': (ElevenTabletScreen.t04FirstChoosing, _firstRound, {'a': 0, 'b': 0}),
  // 후공 차례: 선공 휴대폰은 제출 완료 타일과 대기 안내입니다.
  'second': (
    ElevenTabletScreen.t05SecondChoosing,
    _phone('P04'),
    {'a': 2, 'b': 1},
  ),
  // 라운드 결과: 태블릿은 승리/패배만, 휴대폰은 태블릿 확인 안내입니다.
  'result': (ElevenTabletScreen.t07RoundWin, _phone('G6'), {'a': 3, 'b': 1}),
  // 조기 종료: 남은 라운드를 다 이겨도 뒤집을 수 없습니다.
  'early_end': (ElevenTabletScreen.t10EarlyEnd, _phone('G7'), {'a': 6, 'b': 2}),
  // 최종 결과: 진 사람(팝콘) 휴대폰은 승자를 보여 줍니다.
  'final': (ElevenTabletScreen.t13Final, _phone('P09'), {'a': 6, 'b': 4}),
  // 무승부: 11라운드가 끝나 점수가 같습니다.
  'game_draw': (ElevenTabletScreen.t13Draw, _phone('P10'), {'a': 5, 'b': 5}),
};

/// 결과 연출(카드 모으기 → 문구 → 복귀) 중 결과 문구가 크게 떠 있는 시점입니다.
/// 연출 없이 그리면 문구가 사라진 뒤 상태라 단계 내용이 드러나지 않습니다.
/// `SYSTEM_MAP_SCAN=1`이면 0.2초 간격 프레임을 build/system_map_scan에 남깁니다.
const _resultAt = {
  'result': (ElevenResultTimeline.round, 2000),
  'early_end': (ElevenResultTimeline.end, 4000),
};

PhoneCase _phone(String id) => phoneCases.firstWhere((c) => c.id == id);

/// 태블릿 공개 fixture와 같은 숫자(양동이 7, 팝콘 11)를 이긴 팝콘 휴대폰입니다.
const _revealWinner = PhoneCase(
  'G5-system-map',
  {
    'phase': 'drawReveal',
    'draw': {
      'purpose': 'firstPlayer',
      'order': ['a', 'b'],
      'picks': {'a': 4, 'b': 10},
      'revealed': {'a': 7, 'b': 11},
      'winnerUid': 'b',
    },
  },
  uid: 'b',
  text: '내가 선공이에요',
);

/// 태블릿 1라운드 fixture와 같은 라운드: 11장을 모두 든 선공 휴대폰이 6을 골랐습니다.
final _firstRound = PhoneCase(
  'P02-system-map',
  const {'phase': 'firstSubmit', 'round': 1, 'turnUid': 'a'},
  private: const {
    'tiles': [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 11],
  },
  selected: 6,
  countdownSeconds: 48,
  text: '타일을 고르고 제출하세요',
  canSubmit: true,
);

void main() {
  setUpAll(() async {
    await loadElevenTestFonts();
    await _loadModalFonts();
  });

  for (final MapEntry(key: stage, value: (tablet, phone, scores))
      in _stages.entries) {
    testWidgets('ELEVEN 시스템 맵 · 태블릿 · $stage', (tester) async {
      _device(tester, const Size(1194, 834));
      final game = _korean(tabletFixture(tablet), scores);
      final result = _resultAt[stage];
      Widget board(int? ms) => _host(
        ElevenTabletBoardView(
          key: ValueKey(ms),
          game: game,
          screen: tablet,
          animate: false,
          resultClock: ms == null
              ? null
              : AlwaysStoppedAnimation(
                  ms / ElevenV2ResultTimeline.total(result!.$1).inMilliseconds,
                ),
          resultTimeline: result?.$1 ?? ElevenResultTimeline.round,
          onPick: (_) {},
          rules: (_) => const SizedBox(),
          settings: (_) => const SizedBox(),
          onRestart: () {},
          onHome: () {},
        ),
      );
      if (result != null && Platform.environment['SYSTEM_MAP_SCAN'] == '1') {
        final total = ElevenV2ResultTimeline.total(result.$1).inMilliseconds;
        for (var ms = 0; ms <= total; ms += 200) {
          await tester.pumpWidget(board(ms));
          await _capture(
            tester,
            ms.toString().padLeft(5, '0'),
            dir: '../../build/system_map_scan/eleven_tablet_$stage',
          );
        }
      }
      await tester.pumpWidget(board(result?.$2));
      await _capture(tester, 'eleven_tablet_$stage');
    });

    testWidgets('ELEVEN 시스템 맵 · 휴대폰 · $stage', (tester) async {
      _device(tester, const Size(844, 390));
      final game = _korean(phone.game, scores);
      await tester.pumpWidget(
        _host(
          ColoredBox(
            color: ElevenNoirColors.table,
            child: ElevenPhoneNoirView(
              game: game,
              uid: phone.uid,
              screen: phone.screen,
              stage: phone.stage,
              selected: phone.selected,
              submitting: false,
              onSelect: (_) {},
              onSubmit: () {},
              onExit: () {},
              rules: (_) => const SizedBox(),
            ),
          ),
        ),
      );
      await _capture(tester, 'eleven_phone_$stage');
    });
  }
}

void _device(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Widget _host(Widget child) => MaterialApp(
  debugShowCheckedModeBanner: false,
  home: RepaintBoundary(
    key: _key,
    child: Scaffold(body: child),
  ),
);

/// fixture의 영어 이름(Ann·Bo, A·B)을 한국어 닉네임·캐릭터로, 점수를 단계 값으로 바꿉니다.
ElevenGameState _korean(ElevenGameState game, Map<String, int> scores) {
  final p = game.public;
  return game.copyWith(
    public: ElevenPublicSnapshot(
      status: p.status,
      phase: p.phase,
      round: p.round,
      revision: p.revision,
      players: {
        for (final MapEntry(key: uid, value: player) in p.players.entries)
          uid: ElevenPlayerView(
            uid: uid,
            nickname: _players[uid]?.$1 ?? player.nickname,
            characterId: _players[uid]?.$2 ?? player.characterId,
            seatIndex: player.seatIndex,
            eliminated: player.eliminated,
          ),
      },
      scores: scores,
      firstUid: p.firstUid,
      secondUid: p.secondUid,
      turnUid: p.turnUid,
      turnDeadlineAt: p.turnDeadlineAt,
      currentRound: p.currentRound,
      draw: p.draw,
      winnerUid: p.winnerUid,
      finishReason: p.finishReason,
      finishDetail: p.finishDetail,
      earlyEnd: p.earlyEnd,
      lastRoundResult: p.lastRoundResult,
      startedAt: p.startedAt,
      interruption: p.interruption,
    ),
  );
}

/// 캐릭터 그림이 디코드되도록 실제 시간을 흘린 뒤 PNG로 저장합니다.
/// 빈 화면(색이 거의 한 가지)이면 실패시켜 자산 누락을 완료로 숨기지 않습니다.
Future<void> _capture(
  WidgetTester tester,
  String name, {
  String dir = _outDir,
}) async {
  for (var i = 0; i < 3; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    await tester.pump(const Duration(milliseconds: 100));
  }
  expect(tester.takeException(), isNull, reason: name);
  late int distinct;
  await tester.runAsync(() async {
    final boundary =
        _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage();
    final rgba = (await image.toByteData())!.buffer.asUint8List();
    final seen = <int>{};
    for (var i = 0; i + 3 < rgba.length; i += 4 * 64) {
      seen.add(
        (rgba[i] >> 3) << 10 | (rgba[i + 1] >> 3) << 5 | (rgba[i + 2] >> 3),
      );
    }
    distinct = seen.length;
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    final out = Directory(dir)..createSync(recursive: true);
    File('${out.path}/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
  });
  // ignore: avoid_print
  print('saved build/system_map_shots/$name.png (colors=$distinct)');
  expect(distinct, greaterThanOrEqualTo(24), reason: '$name 빈 화면에 가깝습니다.');
}

/// 태블릿 검수 캡처(tablet/review_capture_test.dart)와 같은 메뉴·제목 글꼴입니다.
Future<void> _loadModalFonts() async {
  Future<ByteData> read(String path) async =>
      ByteData.sublistView(File(path).readAsBytesSync());
  const root = '../../packages/game_kit/assets/fonts';
  final body = FontLoader('packages/game_kit/IBMPlexSansKR');
  for (final weight in ['Regular', 'SemiBold', 'Bold']) {
    body.addFont(read('$root/IBMPlexSansKR-$weight.ttf'));
  }
  final display = FontLoader('packages/game_kit/SpaceGrotesk')
    ..addFont(read('$root/SpaceGrotesk-Bold.ttf'));
  final serif = FontLoader('packages/game_kit/PlayfairDisplay')
    ..addFont(read('$root/PlayfairDisplay-Black.ttf'));
  final flutterBinary = (Process.runSync('which', ['flutter']).stdout as String)
      .trim();
  final flutterRoot = File(File(flutterBinary).resolveSymbolicLinksSync());
  final icons = FontLoader('MaterialIcons')
    ..addFont(
      read(
        '${flutterRoot.parent.parent.path}/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
      ),
    );
  await Future.wait([body.load(), display.load(), serif.load(), icons.load()]);
}
