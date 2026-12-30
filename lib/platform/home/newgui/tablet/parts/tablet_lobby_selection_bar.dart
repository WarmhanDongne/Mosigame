import 'dart:async';

import 'package:flutter/material.dart';
import 'package:project00/platform/home/newgui/common/lobby_canvas.dart';
import 'package:project00/platform/home/newgui/common/lobby_controls.dart';
import 'package:project00/platform/home/newgui/common/lobby_models.dart';
import 'package:project00/platform/home/newgui/common/lobby_start_state.dart';
import 'package:project00/platform/home/newgui/common/lobby_strings.dart';
import 'package:project00/platform/home/newgui/tablet/parts/tablet_lobby_start_button.dart';
import 'package:project00/platform/theme/lobby_prototype_style.dart';
import 'package:project00/platform/theme/lobby_start_button_tokens.dart';

/// 오른쪽 아래의 고른 게임 요약입니다. 시작·설명 보기 버튼이 함께 있습니다.
///
/// 시작 버튼은 [startState](지금 인원으로 시작할 수 있는지)에 따라 스스로
/// 바뀝니다. 아직 시작할 수 없을 때 누르면 버튼 줄 위에 이유 말풍선이 잠깐
/// 뜹니다.
class TabletLobbySelectionBar extends StatefulWidget {
  const TabletLobbySelectionBar({
    super.key,
    required this.game,
    required this.startState,
    required this.onStart,
    required this.onDetail,
    this.starting = false,
  });

  final LobbyGameView game;
  final LobbyStartState startState;
  final VoidCallback onStart;
  final VoidCallback onDetail;
  final bool starting;

  @override
  State<TabletLobbySelectionBar> createState() =>
      _TabletLobbySelectionBarState();
}

class _TabletLobbySelectionBarState extends State<TabletLobbySelectionBar> {
  String? _hint;
  Timer? _hintTimer;

  void _showHint(String text) {
    _hintTimer?.cancel();
    setState(() => _hint = text);
    _hintTimer = Timer(LobbyStartButtonSpec.hintHold, () {
      if (mounted) setState(() => _hint = null);
    });
  }

  @override
  void didUpdateWidget(TabletLobbySelectionBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    // 인원이나 게임이 바뀌면 지난 이유는 더 맞지 않으므로 바로 내립니다.
    if (_hint != null &&
        (oldWidget.startState != widget.startState ||
            oldWidget.game.id != widget.game.id)) {
      _hintTimer?.cancel();
      _hint = null;
    }
  }

  @override
  void dispose() {
    _hintTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    final locale = Localizations.maybeLocaleOf(context);
    final game = widget.game;
    final reduce = MediaQuery.disableAnimationsOf(context);
    final hint = _hint;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: <Widget>[
        IgnorePointer(
          child: AnimatedSlide(
            offset: hint == null
                ? Offset(
                    0,
                    LobbyStartButtonSpec.hintRise /
                        LobbyStartButtonSpec.hintMaxHeight,
                  )
                : Offset.zero,
            duration: reduce
                ? Duration.zero
                : LobbyStartButtonSpec.hintDuration,
            child: AnimatedOpacity(
              opacity: hint == null ? 0 : 1,
              duration: reduce
                  ? Duration.zero
                  : LobbyStartButtonSpec.hintDuration,
              child: Semantics(
                liveRegion: true,
                child: Container(
                  key: const ValueKey('lobby-start-hint'),
                  constraints: BoxConstraints(
                    maxWidth: m.px(LobbyStartButtonSpec.hintMaxWidth),
                  ),
                  padding: EdgeInsets.symmetric(
                    horizontal: m.px(
                      LobbyStartButtonSpec.hintPadding.horizontal / 2,
                    ),
                    vertical: m.px(
                      LobbyStartButtonSpec.hintPadding.vertical / 2,
                    ),
                  ),
                  decoration: BoxDecoration(
                    color: LobbyProtoStyle.ink,
                    borderRadius: BorderRadius.circular(
                      m.px(LobbyStartButtonSpec.hintRadius),
                    ),
                    boxShadow: LobbyProtoStyle.cardShadow(m.scale),
                  ),
                  child: Text(
                    hint ?? '',
                    style: LobbyProtoStyle.text(
                      m.px(LobbyStartButtonSpec.hintFont),
                      weight: FontWeight.w700,
                      color: LobbyProtoStyle.surface,
                      locale: locale,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        SizedBox(height: m.px(LobbyStartButtonSpec.hintGap)),
        LobbyGlassPanel(
          radius: 32,
          shadow: LobbyProtoStyle.floatShadow(m.scale),
          padding: EdgeInsets.fromLTRB(m.px(28), m.px(16), m.px(16), m.px(16)),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    TabletLobbyText.picked,
                    style: LobbyProtoStyle.text(
                      m.px(15),
                      color: LobbyProtoStyle.textSubtle,
                      locale: locale,
                    ),
                  ),
                  SizedBox(height: m.px(2)),
                  Text(
                    game.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: LobbyProtoStyle.title(m.px(52), locale: locale),
                  ),
                  SizedBox(height: m.px(10)),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      _Meta(
                        icon: Icons.group_outlined,
                        label: TabletLobbyText.players(game.players),
                      ),
                      SizedBox(width: m.px(20)),
                      _Meta(
                        icon: Icons.schedule,
                        label: TabletLobbyText.minutes(game.playTime),
                      ),
                    ],
                  ),
                ],
              ),
              SizedBox(width: m.px(20)),
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: <Widget>[
                  TabletLobbyStartButton(
                    key: const ValueKey('lobby-start'),
                    state: widget.startState,
                    starting: widget.starting,
                    onStart: widget.onStart,
                    onBlocked: _showHint,
                  ),
                  SizedBox(height: m.px(LobbyStartButtonSpec.gap)),
                  SizedBox(
                    width: m.px(LobbyStartButtonSpec.width),
                    child: LobbyGhostButton(
                      key: const ValueKey('lobby-see-info'),
                      label: TabletLobbyText.seeInfo,
                      semanticLabel: TabletLobbyText.infoLabel(game.name),
                      onPressed: widget.onDetail,
                      height: LobbyStartButtonSpec.infoHeight,
                      radius: LobbyStartButtonSpec.infoRadius,
                      fontSize: LobbyStartButtonSpec.infoFont,
                      expand: true,
                      icon: Icon(
                        Icons.menu_book_outlined,
                        size: m.px(LobbyStartButtonSpec.infoIcon),
                        color: LobbyProtoStyle.primary,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Meta extends StatelessWidget {
  const _Meta({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    final locale = Localizations.maybeLocaleOf(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Icon(icon, size: m.px(20), color: LobbyProtoStyle.primary),
        SizedBox(width: m.px(6)),
        Text(
          label,
          style: LobbyProtoStyle.text(
            m.px(20),
            weight: FontWeight.w700,
            color: LobbyProtoStyle.metaText,
            locale: locale,
          ),
        ),
      ],
    );
  }
}
