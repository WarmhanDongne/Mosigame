import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:game_kit/mosi_ui/mosi_game_art.dart';
import 'package:game_kit/player_layouts/models/player_layout.dart';
import 'package:game_kit/player_layouts/player_layout_editor.dart';
import 'package:project00/preview/support/preview_chrome.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // 첫 실행 조작 안내 기록을 실제 기기 저장소와 분리합니다. Preview를 다시
  // 실행할 때마다 안내 애니메이션을 처음부터 확인할 수 있습니다.
  // ignore: invalid_use_of_visible_for_testing_member
  SharedPreferences.setMockInitialValues({});
  runApp(buildPlayerLayoutEditorPreview());
}

const playerLayoutEditorPreviewTimeDilation = .5;

Widget buildPlayerLayoutEditorPreview() => const _PreviewAnimationSpeed(
  child: MosigamePreviewApp(
    title: '자리 배치 Preview',
    home: _PlayerLayoutEditorPreview(),
  ),
);

/// 실제 앱의 애니메이션 시간은 유지하고 이 독립 Preview만 2배속으로 재생합니다.
class _PreviewAnimationSpeed extends StatefulWidget {
  const _PreviewAnimationSpeed({required this.child});

  final Widget child;

  @override
  State<_PreviewAnimationSpeed> createState() => _PreviewAnimationSpeedState();
}

class _PreviewAnimationSpeedState extends State<_PreviewAnimationSpeed> {
  late final double _previousTimeDilation;

  @override
  void initState() {
    super.initState();
    _previousTimeDilation = timeDilation;
    timeDilation = playerLayoutEditorPreviewTimeDilation;
  }

  @override
  void dispose() {
    timeDilation = _previousTimeDilation;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class _PlayerLayoutEditorPreview extends StatefulWidget {
  const _PlayerLayoutEditorPreview();

  @override
  State<_PlayerLayoutEditorPreview> createState() =>
      _PlayerLayoutEditorPreviewState();
}

class _PlayerLayoutEditorPreviewState
    extends State<_PlayerLayoutEditorPreview> {
  int _revision = 0;
  PlayerLayoutModel _layout = const PlayerLayoutModel(
    players: [
      PlayerLayoutPlayer(
        uid: 'p1',
        nickname: '물안경',
        characterId: 'kindbear',
        seatIndex: 0,
      ),
      PlayerLayoutPlayer(
        uid: 'p2',
        nickname: '전등',
        characterId: 'bee',
        seatIndex: 1,
      ),
      PlayerLayoutPlayer(
        uid: 'p3',
        nickname: '용접공',
        characterId: 'hedgehog',
        seatIndex: 2,
      ),
      PlayerLayoutPlayer(
        uid: 'p4',
        nickname: '양동이',
        characterId: 'whale',
        seatIndex: 3,
      ),
      PlayerLayoutPlayer(
        uid: 'p5',
        nickname: '팝콘',
        characterId: 'frog',
        seatIndex: 4,
      ),
      PlayerLayoutPlayer(
        uid: 'p6',
        nickname: '주사위',
        characterId: 'dice',
        seatIndex: 5,
      ),
    ],
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Stack(
      children: [
        PlayerLayoutEditor(
          key: ValueKey(_revision),
          initialLayout: _layout,
          tableColor: MosiSeatTheme.finalCall.table,
          seatTheme: MosiSeatTheme.finalCall,
          // 실제 첫 실행과 같은 조작 안내를 켭니다. revision마다 새 가짜
          // 진행자를 사용해 반복 재생해도 이전 완료 기록에 막히지 않습니다.
          tourViewerUid: 'preview-controller-$_revision',
          zoomHandoff: false,
          onPrepare: (_) async => true,
          onComplete: (layout) {
            setState(() {
              _layout = layout;
              _revision++;
            });
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Preview에서 자리 배치를 다시 시작합니다.')),
            );
          },
          onCancel: () async {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Preview에서는 방을 나가지 않습니다.')),
            );
            return false;
          },
        ),
        Positioned(
          left: 18,
          bottom: 18,
          child: SafeArea(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: .92),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.black, width: 2),
              ),
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    FilledButton.tonalIcon(
                      key: const Key('preview-replay-seat-tour'),
                      onPressed: () => setState(() => _revision++),
                      icon: const Icon(Icons.replay_rounded),
                      label: const Text('첫 실행 안내 다시 보기'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}
