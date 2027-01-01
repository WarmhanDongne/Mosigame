import 'dart:async';

import 'package:flutter/material.dart';
import 'package:game_kit/mosi_ui/mosi_motion.dart';
import 'package:game_kit/mosi_ui/mosi_text.dart';
import 'package:project00/platform/home/newgui/common/lobby_canvas.dart';
import 'package:project00/platform/home/newgui/common/lobby_models.dart';
import 'package:project00/platform/home/newgui/common/lobby_strings.dart';
import 'package:project00/platform/theme/lobby_prototype_style.dart';

/// 누가 들어오고 나갔는지입니다.
@immutable
class LobbyPeopleNotice {
  const LobbyPeopleNotice(this.player, {required this.joined});

  final LobbyPlayerView player;
  final bool joined;

  String get text => joined
      ? TabletLobbyText.joined(player.name)
      : TabletLobbyText.left(player.name);
}

/// 들어오고 나간 사람을 한 명씩 차례로 알립니다.
///
/// 여럿이 한꺼번에 움직이면 줄을 세우고 조금 빨리 넘깁니다.
class LobbyPeopleNotices extends ChangeNotifier {
  static const Duration hold = Duration(milliseconds: 2600);
  static const Duration quick = Duration(milliseconds: 1300);

  final List<LobbyPeopleNotice> _waiting = <LobbyPeopleNotice>[];
  Timer? _timer;
  LobbyPeopleNotice? _current;

  LobbyPeopleNotice? get current => _current;

  void add(LobbyPeopleNotice notice) {
    // 아직 보여 주지 않은 같은 사람의 소식은 마지막 것만 남깁니다.
    _waiting
      ..removeWhere((waiting) => waiting.player.id == notice.player.id)
      ..add(notice);
    if (_current == null) {
      _next();
    } else if (_timer case final timer? when timer.isActive) {
      _arm();
    }
  }

  void clear() {
    _timer?.cancel();
    _waiting.clear();
    if (_current == null) return;
    _current = null;
    notifyListeners();
  }

  void _next() {
    _timer?.cancel();
    _current = _waiting.isEmpty ? null : _waiting.removeAt(0);
    if (_current != null) _arm();
    notifyListeners();
  }

  void _arm() {
    _timer?.cancel();
    _timer = Timer(_waiting.isEmpty ? hold : quick, _next);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}

/// 방 코드 아래에 잠깐 나타나는 '○○ 님이 들어왔어요' 알약입니다.
class TabletLobbyPeopleNoticeView extends StatelessWidget {
  const TabletLobbyPeopleNoticeView({super.key, required this.notices});

  final LobbyPeopleNotices notices;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: notices,
    builder: (context, _) {
      final notice = notices.current;
      return AnimatedSwitcher(
        duration: MosiMotion.of(context, MosiMotion.fade),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        layoutBuilder: (current, previous) => Stack(
          alignment: Alignment.topRight,
          children: <Widget>[...previous, ?current],
        ),
        transitionBuilder: (child, animation) => FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, -.18),
              end: Offset.zero,
            ).animate(animation),
            child: child,
          ),
        ),
        child: notice == null
            ? const SizedBox.shrink()
            : KeyedSubtree(
                key: ValueKey('${notice.player.id}-${notice.joined}'),
                child: _pill(context, notice),
              ),
      );
    },
  );

  Widget _pill(BuildContext context, LobbyPeopleNotice notice) {
    final m = LobbyMetrics.of(context);
    return Semantics(
      liveRegion: true,
      child: Container(
        key: const ValueKey('lobby-people-notice'),
        height: m.px(44),
        padding: m.insets(left: 7, right: 16),
        decoration: BoxDecoration(
          color: LobbyProtoStyle.surfaceA(.95),
          borderRadius: BorderRadius.circular(m.px(22)),
          border: Border.all(color: LobbyProtoStyle.border),
          boxShadow: LobbyProtoStyle.glassShadow(m.scale),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            ClipOval(
              child: Opacity(
                opacity: notice.joined ? 1 : .55,
                child: Image.asset(
                  notice.player.characterAsset,
                  width: m.px(30),
                  height: m.px(30),
                  fit: BoxFit.cover,
                ),
              ),
            ),
            SizedBox(width: m.px(10)),
            MosiText(
              notice.text,
              maxLines: 1,
              style: LobbyProtoStyle.text(
                m.px(15),
                weight: FontWeight.w700,
                locale: Localizations.maybeLocaleOf(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
