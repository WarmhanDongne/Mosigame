import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/models/game_room_context.dart';
import 'package:game_kit/recovery/models/game_recovery_context.dart';
import 'package:game_yut/src/session.dart';
import 'package:game_yut/src/tablet.dart';

void main() {
  testWidgets('윷놀이 태블릿 화면은 대표 iPad·안드로이드 비율에서 넘치지 않는다', (tester) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    for (final gameId in const ['yut', 'strategy_yut_edition']) {
      for (final size in const [
        Size(900, 600),
        Size(960, 600),
        Size(1280, 720),
        Size(1280, 800),
        Size(1366, 1024),
      ]) {
        tester.view.physicalSize = size;
        const args = YutSessionArgs(
          roomCode: 'SIZES',
          uid: 'controller',
          watchPrivate: false,
        );
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              yutUidProvider.overrideWithValue('controller'),
              yutSessionProvider(
                args,
              ).overrideWith(() => _YutTestSession(args)),
            ],
            child: MaterialApp(
              home: YutTabletScreen(
                roomCode: 'SIZES',
                provider: _Room(),
                gameId: gameId,
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 200));
        expect(tester.takeException(), isNull, reason: '$gameId $size');
        await tester.pumpWidget(const SizedBox.shrink());
      }
    }
  });
}

class _YutTestSession extends YutSessionController {
  _YutTestSession(super.args);

  @override
  final recoverySession = GameRecoverySession()
    ..localUsable = true
    ..serverConfirmed = true;

  @override
  YutSessionState build() => const YutSessionState(
    loading: false,
    publicState: {
      'status': 'playing',
      'phase': 'rolling',
      'round': 2,
      'turnUid': 'a',
      'turnTeam': 'blue',
      'players': {
        'a': {
          'nickname': '가람',
          'characterId': 'frog',
          'seatIndex': 0,
          'team': 'blue',
        },
        'b': {
          'nickname': '나래',
          'characterId': 'milk',
          'seatIndex': 1,
          'team': 'white',
        },
        'c': {
          'nickname': '다온',
          'characterId': 'water',
          'seatIndex': 2,
          'team': 'blue',
        },
        'd': {
          'nickname': '라온',
          'characterId': 'bear',
          'seatIndex': 3,
          'team': 'white',
        },
      },
      'pieces': {
        'a': [
          {'id': 0, 'position': -1, 'status': 'ready'},
        ],
        'b': [
          {'id': 0, 'position': -1, 'status': 'ready'},
        ],
        'c': [
          {'id': 0, 'position': -1, 'status': 'ready'},
        ],
        'd': [
          {'id': 0, 'position': -1, 'status': 'ready'},
        ],
        'blue': [
          {'id': 0, 'position': -1, 'status': 'ready'},
          {'id': 1, 'position': -1, 'status': 'ready'},
          {'id': 2, 'position': -1, 'status': 'ready'},
          {'id': 3, 'position': -1, 'status': 'ready'},
        ],
        'white': [
          {'id': 0, 'position': -1, 'status': 'ready'},
          {'id': 1, 'position': -1, 'status': 'ready'},
          {'id': 2, 'position': -1, 'status': 'ready'},
          {'id': 3, 'position': -1, 'status': 'ready'},
        ],
      },
    },
  );

  @override
  void reportScreenReady({required bool assetsReady}) {}
}

class _Room extends Fake implements GameRoomContext {}
