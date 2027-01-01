import 'package:flutter/material.dart';
import 'package:game_kit/mosi_ui/mosi_text.dart';
import 'package:project00/platform/home/newgui/common/lobby_canvas.dart';
import 'package:project00/platform/home/newgui/common/lobby_modal.dart';
import 'package:project00/platform/home/newgui/common/lobby_party.dart';
import 'package:project00/platform/home/newgui/common/lobby_welcome_strings.dart';
import 'package:project00/platform/theme/lobby_prototype_style.dart';

/// 생일인 사람이 들어왔을 때 로비 위에 내리는 색종이와 축하 문구입니다.
class TabletLobbyPartyLayer extends StatelessWidget {
  const TabletLobbyPartyLayer({super.key, required this.nickname});

  /// 노래와 함께 떠 있는 시간입니다.
  static const Duration duration = Duration(milliseconds: 14500);

  /// 생일인 사람의 닉네임입니다. 없으면 보이지 않습니다.
  final String? nickname;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    final name = nickname;
    return IgnorePointer(
      child: LobbyModalPresence(
        visible: name != null,
        sounds: false,
        child: name == null
            ? const SizedBox.shrink()
            : Stack(
                children: <Widget>[
                  const Positioned.fill(child: LobbyConfetti(count: 44)),
                  Positioned(
                    left: 0,
                    right: 0,
                    top: m.px(104),
                    child: Center(
                      child: Semantics(
                        liveRegion: true,
                        child: Container(
                          padding: m.insets(
                            left: 20,
                            top: 12,
                            right: 26,
                            bottom: 12,
                          ),
                          decoration: BoxDecoration(
                            color: LobbyProtoStyle.primary,
                            borderRadius: BorderRadius.circular(m.px(999)),
                            boxShadow: <BoxShadow>[
                              BoxShadow(
                                color: LobbyProtoStyle.primaryA(.35),
                                blurRadius: m.px(40),
                                offset: Offset(0, m.px(18)),
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              LobbyPartyHat(width: m.px(29)),
                              SizedBox(width: m.px(12)),
                              MosiText(
                                LobbyBirthdayText.party(name),
                                style: LobbyProtoStyle.text(
                                  m.px(25),
                                  weight: FontWeight.w900,
                                  letterSpacing: -m.px(.4),
                                  color: LobbyProtoStyle.surface,
                                  locale: Localizations.maybeLocaleOf(context),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
