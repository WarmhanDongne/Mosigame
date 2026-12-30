import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:game_final_call/phone/phone_board.dart';
import 'package:game_final_call/phone/providers/game_stage.dart';
import 'package:game_final_call/phone/screens/game_screen.dart';
import 'package:game_final_call/phone/widgets/me_column.dart';
import 'package:game_final_call/phone/widgets/top_bar.dart';
import 'package:game_final_call/shared/models/game_models.dart';
import 'package:game_final_call/shared/models/game_state.dart';
import 'package:game_final_call/shared/providers/game_controller.dart';
import 'package:game_final_call/shared/services/game_service.dart';

/// 파이널콜 휴대폰(가로) 새 화면 미리보기입니다. 서버 없이 상태를 골라 봅니다.
///
/// ```bash
/// flutter run -t lib/preview/final_call_phone_show_preview.dart
/// ```
void main() => runApp(const ProviderScope(child: FinalCallPhoneShowPreview()));

final _provider = NotifierProvider<_PreviewController, FinalCallGameState>(
  _PreviewController.new,
);

class _NoService implements FinalCallService {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _PreviewController extends FinalCallController {
  _PreviewController()
    : super(roomCode: 'PREVIEW', uid: 'u0', service: _NoService());

  static FinalCallCard _c(String color, int value) =>
      FinalCallCard(id: '$color$value', color: color, value: value);

  static const _seats = [
    ('지우', 'hedgehog'),
    ('하준', 'cat'),
    ('민서', 'kindbear'),
    ('서연', 'bee'),
  ];

  @override
  FinalCallGameState build() => FinalCallGameState.initial().copyWith(
    loading: false,
    phase: 'playing',
    turnUid: 'u0',
    deckRemainingCount: 20,
    discardCard: _c('green', 7),
    hand: [_c('red', 9), _c('red', 8), _c('blue', 3), _c('green', 1)],
    players: {
      for (var i = 0; i < 4; i++)
        'u$i': FinalCallPlayer(
          uid: 'u$i',
          nickname: _seats[i].$1,
          characterId: _seats[i].$2,
          seatIndex: i,
          team: FinalCallTeam.values[i % 2],
          status: 'alive',
          lives: 3 - i % 2,
        ),
    },
  );

  void show(String scene) {
    final base = build();
    state = switch (scene) {
      '새 카드' => base.copyWith(
        pendingDrawUid: 'u0',
        pendingDrawSource: 'deck',
        pendingDraw: _c('red', 10),
      ),
      '짝꿍 차례' => base.copyWith(turnUid: 'u2'),
      'CALL' => base.copyWith(phase: 'callerSubmit', callerUid: 'u1'),
      '공개' => base.copyWith(phase: 'roundResult', turnUid: null),
      _ => base,
    };
  }
}

class FinalCallPhoneShowPreview extends ConsumerStatefulWidget {
  const FinalCallPhoneShowPreview({super.key});

  @override
  ConsumerState<FinalCallPhoneShowPreview> createState() =>
      _FinalCallPhoneShowPreviewState();
}

class _FinalCallPhoneShowPreviewState
    extends ConsumerState<FinalCallPhoneShowPreview> {
  String _scene = '내 차례';
  String? _selected;

  @override
  Widget build(BuildContext context) {
    ref.watch(_provider);
    final game = ref.read(_provider.notifier);
    final caller = _scene == 'CALL' ? 'u1' : null;
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: Column(
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  FinalCallPhoneGameScreen(
                    controller: game,
                    handRevealed: _scene != '소개',
                    selectedCardId: _selected,
                    selectedFinalCardIds: const {},
                    visibleCallerUid: caller,
                    onRevealStarted: () {},
                    onRevealCompleted: () {},
                    onSelectedCardChanged: (id) =>
                        setState(() => _selected = id),
                    onFinalCardSelected: (_) {},
                    onCompleteTurn: (_) async {},
                    replacingCardId: null,
                    replacementInProgress: false,
                    onExitRoom: () {},
                    regions: buildFinalCallPhoneFlowConfig(roundNumber: 1)
                        .stepFor(
                          _scene == '소개'
                              ? FinalCallPhoneStage.dealing
                              : FinalCallPhoneStage.playing,
                        )
                        .phoneRegions!,
                  ),
                  if (_scene != '소개')
                    Align(
                      alignment: Alignment.topCenter,
                      child: SafeArea(
                        child: FinalCallPhoneTopBar(
                          controller: game,
                          visibleCallerUid: caller,
                          onExitRoom: () {},
                        ),
                      ),
                    ),
                  FinalCallPhoneDealing(
                    controller: game,
                    visible: _scene == '소개',
                  ),
                ],
              ),
            ),
            SizedBox(
              height: 40,
              child: Row(
                children: [
                  for (final scene in const [
                    '소개',
                    '내 차례',
                    '새 카드',
                    '짝꿍 차례',
                    'CALL',
                    '공개',
                  ])
                    TextButton(
                      onPressed: () {
                        game.show(scene);
                        setState(() {
                          _scene = scene;
                          _selected = null;
                        });
                      },
                      child: Text(scene),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
