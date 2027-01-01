// [small_alert_preview.dart] 는 로비와 게임이 함께 쓰는 작은 알림 창을 확인하는 Preview이다.
//
// 실행: flutter run -t lib/preview/small_alert_preview.dart
//
// 아래 버튼으로 알림 종류와 뒤 화면을 바꿉니다. 태블릿과 휴대폰 크기에서 모두 봅니다.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:game_kit/gen/assets.gen.dart';
import 'package:game_kit/mosi_ui/game_menu_style.dart';
import 'package:game_kit/mosi_ui/mosi_alert.dart';
import 'package:game_kit/mosi_ui/mosi_connection_alert.dart';

void main() => runApp(
  const MaterialApp(
    debugShowCheckedModeBanner: false,
    home: SmallAlertPreview(),
  ),
);

class SmallAlertPreview extends StatefulWidget {
  const SmallAlertPreview({super.key});

  @override
  State<SmallAlertPreview> createState() => _SmallAlertPreviewState();
}

class _SmallAlertPreviewState extends State<SmallAlertPreview> {
  final StreamController<bool> _connection = StreamController<bool>.broadcast();

  /// 다시 그려도 같은 스트림을 넘겨야 연결 단계가 이어집니다.
  late final Stream<bool> _changes = _connection.stream;
  bool _game = false;

  @override
  void dispose() {
    unawaited(_connection.close());
    super.dispose();
  }

  void _show(String text, MosiAlertKind kind, {bool retry = false}) =>
      MosiAlert.show(
        context,
        text,
        kind: kind,
        action: retry
            ? MosiAlertAction(
                label: '다시 시도',
                onPressed: () => _show('프로필을 저장했어요', MosiAlertKind.done),
              )
            : null,
      );

  @override
  Widget build(BuildContext context) => MosiConnectionAlertHost(
    connectionChanges: _changes,
    graceDelay: Duration.zero,
    labels: const MosiConnectionLabels(
      lost: '인터넷이 끊겼어요',
      reconnecting: '다시 연결하는 중',
      restored: '다시 연결됐어요',
    ),
    child: Scaffold(
      backgroundColor: GameMenuStyle.panel,
      body: Stack(
        fit: StackFit.expand,
        children: [
          if (_game)
            Assets.images.covers.startLiarsPoker.image(fit: BoxFit.cover),
          Align(
            alignment: Alignment.bottomCenter,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final (label, run) in <(String, VoidCallback)>[
                      ('됐어요', () => _show('방 코드를 복사했어요', MosiAlertKind.done)),
                      ('소식', () => _show('자리 배치가 바뀌었어요', MosiAlertKind.news)),
                      (
                        '안 됐어요',
                        () => _show(
                          '프로필을 저장하지 못했어요',
                          MosiAlertKind.failed,
                          retry: true,
                        ),
                      ),
                      (
                        '긴 글',
                        () => _show(
                          '퇴장 결과를 확인하지 못했습니다. 연결 복구 후 다시 확인합니다.',
                          MosiAlertKind.failed,
                        ),
                      ),
                      ('인터넷 끊김', () => _connection.add(false)),
                      ('다시 연결됨', () => _connection.add(true)),
                      (
                        _game ? '로비 보기' : '게임 보기',
                        () => setState(() => _game = !_game),
                      ),
                    ])
                      FilledButton(onPressed: run, child: Text(label)),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
