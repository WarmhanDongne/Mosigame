import 'dart:async';

import 'package:flutter/material.dart';
import 'package:game_kit/core/constants/room_character.dart';
import 'package:project00/platform/home/newgui/common/game_start_gate.dart';
import 'package:project00/platform/home/newgui/common/lobby_models.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_game_start_loading.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_room_stage.dart';
import 'package:project00/platform/home/newgui/phone/phone_room_wait_connector.dart';
import 'package:project00/preview/new_gui_tablet_lobby_preview.dart';
import 'package:project00/preview/support/preview_chrome.dart';
import 'package:project00/preview/support/preview_room.dart';

/// 휴대폰으로 방에 들어온 뒤의 화면을 기다림 → 게임 고름 → 자리 배치 → 로딩 순서로
/// 봅니다. 창을 옆으로 넓히면 가로 게임(파이널콜)의 자리 배치와 로딩이 보입니다.
///
/// 아래 단추로 단계를 직접 고르거나 인원을 바꿉니다.
///
/// ```bash
/// flutter run -t lib/preview/new_gui_phone_room_preview.dart
/// ```
void main() => runApp(buildNewGuiPhoneRoomPreview());

Widget buildNewGuiPhoneRoomPreview() => const MosigamePreviewApp(
  title: '휴대폰 방 Preview',
  home: PhoneRoomPreviewBody(nickname: '진성', characterId: 'cat'),
);

/// 친구가 한 명씩 들어오고 게임이 시작되기까지를 서버 없이 흉내 냅니다.
class PhoneRoomPreviewBody extends StatefulWidget {
  const PhoneRoomPreviewBody({
    super.key,
    required this.nickname,
    required this.characterId,
    this.onLeave,
    this.initial,
    this.count = 8,
  });

  final String nickname;
  final String characterId;
  final VoidCallback? onLeave;

  /// 있으면 이 단계에서 멈춰 둡니다.
  final PhoneRoomPreviewStep? initial;
  final int count;

  @override
  State<PhoneRoomPreviewBody> createState() => _PhoneRoomPreviewBodyState();
}

enum PhoneRoomPreviewStep {
  empty('기다림'),
  picked('게임 고름'),
  guide('설명'),
  seat('자리 배치'),
  starting('여는 중'),
  loading('로딩'),
  ready('준비 끝');

  const PhoneRoomPreviewStep(this.label);

  final String label;
}

class _PhoneRoomPreviewBodyState extends State<PhoneRoomPreviewBody> {
  static const _names = <String>['민준', '서윤', '지우', '하준', '서연', '도윤', '유나'];
  static const _counts = <int>[1, 2, 4, 5, 6, 7, 8];

  /// 저절로 넘어가는 시각(ms)입니다.
  static const _script = <(int, PhoneRoomPreviewStep)>[
    (4300, PhoneRoomPreviewStep.picked),
    (8000, PhoneRoomPreviewStep.seat),
    (12500, PhoneRoomPreviewStep.starting),
    (14000, PhoneRoomPreviewStep.loading),
    (16500, PhoneRoomPreviewStep.ready),
  ];
  static const _arrivalGap = 420;

  late PhoneRoomPreviewStep _step =
      widget.initial ?? PhoneRoomPreviewStep.empty;
  late int _count = widget.initial == null ? 1 : widget.count;
  bool _found = false;
  final List<Timer> _timers = <Timer>[];
  final GlobalKey _wait = GlobalKey();

  LobbyGameView get _game => previewLobbyGames.first;

  @override
  void initState() {
    super.initState();
    if (widget.initial != null) return;
    for (var i = 1; i < widget.count; i++) {
      _after(_arrivalGap * (i + 1), () => _count = i + 1);
    }
    for (final (at, step) in _script) {
      _after(at, () => _step = step);
    }
  }

  void _after(int ms, VoidCallback change) => _timers.add(
    Timer(Duration(milliseconds: ms), () {
      if (mounted) setState(change);
    }),
  );

  void _choose(VoidCallback change) {
    _stop();
    setState(change);
  }

  void _stop() {
    for (final timer in _timers) {
      timer.cancel();
    }
    _timers.clear();
  }

  @override
  void dispose() {
    _stop();
    super.dispose();
  }

  List<(String, String)> get _people {
    final others = <RoomCharacter>[
      for (final character in roomCharacters)
        if (character.id != widget.characterId) character,
    ];
    return <(String, String)>[
      (widget.nickname, widget.characterId),
      for (var i = 0; i < _names.length; i++) (_names[i], others[i].id),
    ].take(_count).toList();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Column(
      children: <Widget>[
        Expanded(child: LayoutBuilder(builder: _screen)),
        PreviewControlBar(
          title: '방 안 휴대폰',
          child: Wrap(
            spacing: 6,
            children: <Widget>[
              for (final step in PhoneRoomPreviewStep.values)
                ChoiceChip(
                  key: ValueKey<String>('phone-room-preview-${step.name}'),
                  label: Text(step.label),
                  selected: step == _step,
                  onSelected: (_) => _choose(() => _step = step),
                ),
              for (final count in _counts)
                ChoiceChip(
                  label: Text('$count명'),
                  selected: count == _count,
                  onSelected: (_) => _choose(() => _count = count),
                ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _screen(BuildContext context, BoxConstraints box) {
    final wide = box.maxWidth > box.maxHeight;
    final people = _people;
    if (_step == PhoneRoomPreviewStep.loading ||
        _step == PhoneRoomPreviewStep.ready) {
      return PhoneGameStartLoading(
        game: _game,
        room: PreviewRoom(
          people: <PreviewPlayer>[
            for (final (i, (name, character)) in people.indexed)
              PreviewPlayer(
                'p$i',
                name,
                character,
                i,
                isConnected: i != 2 || _step == PhoneRoomPreviewStep.ready,
              ),
          ],
        ),
        uid: 'p0',
        stage: _step == PhoneRoomPreviewStep.ready
            ? GameStartStage.ready
            : GameStartStage.values.first,
      );
    }
    final seated =
        _step == PhoneRoomPreviewStep.seat ||
        _step == PhoneRoomPreviewStep.starting;
    return PhoneRoomSurface(
      landscape: wide,
      child: PhoneRoomStage(
        key: wide ? ValueKey<PhoneRoomPreviewStep>(_step) : _wait,
        players: <LobbyPlayerView>[
          for (final (i, (name, character)) in people.indexed)
            LobbyPlayerView(
              id: 'p$i',
              name: name,
              characterAsset: roomCharacterById(character).assetPath,
              characterId: character,
              isMe: i == 0,
              seat: i,
              offline: i == 3,
            ),
        ],
        roomCode: 'K7M2Q',
        phase: switch (_step) {
          PhoneRoomPreviewStep.starting => PhoneRoomPhase.starting,
          _ when seated || wide => PhoneRoomPhase.seat,
          _ => PhoneRoomPhase.wait,
        },
        game: _step == PhoneRoomPreviewStep.empty ? null : _game,
        guideOpen: _step == PhoneRoomPreviewStep.guide,
        onOpenGuide: () => _choose(() => _step = PhoneRoomPreviewStep.guide),
        onCloseGuide: () => _choose(() => _step = PhoneRoomPreviewStep.picked),
        found: _found,
        onFindMe: () => setState(() => _found = !_found),
        landscape: wide,
        onLeave: (_) => widget.onLeave?.call(),
      ),
    );
  }
}
