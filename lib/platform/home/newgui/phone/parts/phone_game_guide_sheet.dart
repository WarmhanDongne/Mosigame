import 'package:flutter/material.dart';
import 'package:game_kit/mosi_ui/mosi_motion.dart';
import 'package:game_kit/mosi_ui/mosi_text.dart';
import 'package:project00/platform/home/newgui/common/lobby_canvas.dart';
import 'package:project00/platform/home/newgui/common/lobby_collection_parts.dart';
import 'package:project00/platform/home/newgui/common/lobby_game_cover.dart';
import 'package:project00/platform/home/newgui/common/lobby_modal.dart';
import 'package:project00/platform/home/newgui/common/lobby_models.dart';
import 'package:project00/platform/home/newgui/common/lobby_strings.dart';
import 'package:project00/platform/home/newgui/common/lobby_welcome_strings.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_lobby_steps.dart';
import 'package:project00/platform/theme/lobby_prototype_style.dart';

/// 게임 하나를 한눈에 설명하는 아래쪽 창입니다. 태블릿이 게임을 고르면 방에 있는
/// 휴대폰에 저절로 뜨고, 대기 화면의 표지를 눌러 다시 열 수 있습니다.
class PhoneGameGuideSheet extends StatelessWidget {
  const PhoneGameGuideSheet({
    super.key,
    required this.game,
    required this.onClose,
    this.live = false,
  });

  final LobbyGameView game;
  final VoidCallback onClose;

  /// 태블릿이 지금 고른 게임이라 뜬 것인지입니다.
  final bool live;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    final locale = Localizations.maybeLocaleOf(context);
    final guide = LobbyGameGuide.of(game.id);
    TextStyle text(
      double size,
      double height, {
      FontWeight weight = FontWeight.w400,
      Color? color,
      double? spacing,
    }) => LobbyProtoStyle.text(
      m.px(size),
      weight: weight,
      color: color ?? LobbyProtoStyle.ink,
      height: height / size,
      letterSpacing: spacing == null ? null : m.px(spacing),
      locale: locale,
    );
    final price = game.owned ? null : game.price;
    return LobbyBottomSheetFrame(
      semanticLabel: LobbyGameGuide.title,
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
      onDismiss: onClose,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              MosiText(
                LobbyGameGuide.title,
                style: text(
                  16,
                  22,
                  weight: FontWeight.w700,
                  color: LobbyProtoStyle.textMuted,
                ),
              ),
              LobbySheetCloseButton(
                key: const ValueKey('phone-game-guide-close'),
                label: PhoneLobbyText.close,
                onPressed: onClose,
              ),
            ],
          ),
          SizedBox(height: m.px(8)),
          Flexible(
            child: _GuideSwap(
              child: SingleChildScrollView(
                key: ValueKey(game.id),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        LobbyGameCover(
                          game: game,
                          size: 112,
                          radius: 24,
                          showTitle: false,
                        ),
                        SizedBox(width: m.px(18)),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              MosiText(
                                game.name,
                                style: text(
                                  28,
                                  35,
                                  weight: FontWeight.w900,
                                  spacing: -.6,
                                ),
                              ),
                              SizedBox(height: m.px(6)),
                              MosiText(
                                '${PhoneLobbyText.players(game.players)} · '
                                '${PhoneLobbyText.minutes(game.playTime)}',
                                style: text(
                                  15,
                                  22,
                                  color: LobbyProtoStyle.textBody,
                                ),
                              ),
                              if (price != null)
                                MosiText(
                                  price,
                                  style: text(
                                    15,
                                    22,
                                    weight: FontWeight.w700,
                                    color: LobbyProtoStyle.primary,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: m.px(22)),
                    MosiText(
                      guide?.goal ?? game.description,
                      style: text(
                        21,
                        30,
                        weight: FontWeight.w900,
                        color: LobbyProtoStyle.primary,
                        spacing: -.4,
                      ),
                    ),
                    SizedBox(height: m.px(8)),
                    for (final (i, (title, body))
                        in (guide?.steps ?? const <(String, String)>[]).indexed)
                      Container(
                        padding: m.insets(top: 14, bottom: 14),
                        decoration: BoxDecoration(
                          border: i == 0
                              ? null
                              : Border(
                                  top: BorderSide(
                                    color: LobbyProtoStyle.primaryA(.1),
                                  ),
                                ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Container(
                              width: m.px(28),
                              height: m.px(28),
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: LobbyProtoStyle.primarySoft,
                                shape: BoxShape.circle,
                              ),
                              child: MosiText(
                                '${i + 1}',
                                style: text(
                                  15,
                                  18,
                                  weight: FontWeight.w900,
                                  color: LobbyProtoStyle.primaryDeep,
                                ),
                              ),
                            ),
                            SizedBox(width: m.px(14)),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  MosiText(
                                    title,
                                    style: text(
                                      17,
                                      26,
                                      weight: FontWeight.w700,
                                    ),
                                  ),
                                  SizedBox(height: m.px(2)),
                                  MosiText(
                                    body,
                                    style: text(
                                      15,
                                      23,
                                      color: LobbyProtoStyle.textBody,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          if (live) ...<Widget>[
            SizedBox(height: m.px(8)),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Container(
                  width: m.px(8),
                  height: m.px(8),
                  decoration: BoxDecoration(
                    color: LobbyProtoStyle.primary,
                    shape: BoxShape.circle,
                  ),
                ),
                SizedBox(width: m.px(8)),
                MosiText(
                  LobbyGameGuide.live,
                  style: text(
                    14,
                    24,
                    weight: FontWeight.w700,
                    color: LobbyProtoStyle.primary,
                  ),
                ),
              ],
            ),
          ],
          SizedBox(height: m.px(12)),
          PhonePrimaryButton(
            key: const ValueKey('phone-game-guide-done'),
            label: LobbyGameGuide.done,
            height: 56,
            onPressed: onClose,
          ),
        ],
      ),
    );
  }
}

/// 창은 그대로 둔 채 게임이 바뀌면 안쪽만 살짝 밀며 겹쳐 바꾸고 높이를 부드럽게
/// 맞춥니다.
class _GuideSwap extends StatelessWidget {
  const _GuideSwap({required this.child});

  final Widget child;

  /// 새 내용은 오른쪽에서 들어오고 앞 내용은 왼쪽으로 나갑니다(너비의 비율).
  static const Offset _shift = Offset(.08, 0);

  Widget _transition(Widget page, Animation<double> animation) {
    final incoming = page.key == child.key;
    return FadeTransition(
      opacity: animation,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: incoming ? _shift : -_shift,
          end: Offset.zero,
        ).chain(CurveTween(curve: Curves.easeOutCubic)).animate(animation),
        child: page,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final duration = MosiMotion.of(context, MosiMotion.enter);
    if (duration == Duration.zero) return child;
    return AnimatedSize(
      duration: duration,
      curve: Curves.easeInOut,
      alignment: Alignment.topCenter,
      child: AnimatedSwitcher(
        duration: duration,
        transitionBuilder: _transition,
        layoutBuilder: (current, previous) => Stack(
          alignment: Alignment.topCenter,
          children: <Widget>[
            // 사라지는 내용은 높이를 차지하지 않습니다.
            for (final old in previous)
              Positioned(left: 0, right: 0, top: 0, bottom: 0, child: old),
            ?current,
          ],
        ),
        child: child,
      ),
    );
  }
}
