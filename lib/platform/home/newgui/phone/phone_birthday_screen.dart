import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:game_kit/core/constants/room_character.dart';
import 'package:game_kit/mosi_ui/mosi_pressable.dart';
import 'package:game_kit/mosi_ui/mosi_text.dart';
import 'package:game_kit/sound/app_sounds.dart';
import 'package:game_kit/sound/sound_effects.dart';
import 'package:project00/platform/home/collection/lobby_birthday.dart';
import 'package:project00/platform/home/newgui/common/lobby_canvas.dart';
import 'package:project00/platform/home/newgui/common/lobby_game_cover.dart';
import 'package:project00/platform/home/newgui/common/lobby_models.dart';
import 'package:project00/platform/home/newgui/common/lobby_party.dart';
import 'package:project00/platform/home/newgui/common/lobby_welcome_strings.dart';
import 'package:project00/platform/theme/lobby_birthday_tokens.dart';
import 'package:project00/platform/theme/lobby_prototype_style.dart';
import 'package:project00/platform/theme/lobby_motion_tokens.dart';

/// 생일 축하 화면을 띄웁니다. 선물은 이미 서버에 저장된 뒤라, 도중에 닫아도
/// '내 게임'에 남아 있습니다.
Future<void> showPhoneBirthday(
  BuildContext context, {
  required String nickname,
  required String characterId,
  required LobbyBirthdayGift gift,
  LobbyGameView? game,
}) => Navigator.of(context, rootNavigator: true).push<void>(
  PageRouteBuilder<void>(
    transitionDuration: LobbyMotion.rise,
    pageBuilder: (_, _, _) => PhoneBirthdayScreen(
      nickname: nickname,
      characterId: characterId,
      gift: gift,
      game: game,
    ),
    transitionsBuilder: (_, animation, _, child) => FadeTransition(
      opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
      child: child,
    ),
  ),
);

/// 생일인 사람에게 게임 선물을 여는 화면입니다.
class PhoneBirthdayScreen extends StatefulWidget {
  const PhoneBirthdayScreen({
    super.key,
    required this.nickname,
    required this.characterId,
    required this.gift,
    this.game,
  });

  final String nickname;
  final String characterId;
  final LobbyBirthdayGift gift;

  /// 선물 받은 게임의 표지입니다. 없으면 축하만 합니다.
  final LobbyGameView? game;

  @override
  State<PhoneBirthdayScreen> createState() => _PhoneBirthdayScreenState();
}

class _PhoneBirthdayScreenState extends State<PhoneBirthdayScreen>
    with SingleTickerProviderStateMixin {
  bool _open = false;
  late final AnimationController _wiggle = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _wiggle.stop();
    } else if (!_wiggle.isAnimating) {
      _wiggle.repeat();
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) SoundEffects.play(context, AppSounds.notify);
    });
  }

  @override
  void dispose() {
    _wiggle.dispose();
    super.dispose();
  }

  void _openBox() {
    if (_open) return;
    SoundEffects.play(context, AppSounds.reveal);
    unawaited(HapticFeedback.heavyImpact());
    setState(() => _open = true);
  }

  void _next() {
    if (widget.game != null && !_open) return _openBox();
    if (widget.game != null) SoundEffects.play(context, AppSounds.buy);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final game = widget.game;
    final character = roomCharacterById(widget.characterId);
    final locale = Localizations.maybeLocaleOf(context);
    final body = game == null
        ? widget.gift.needsAccount
              ? LobbyBirthdayText.guest
              : LobbyBirthdayText.noGift
        : _open
        ? LobbyBirthdayText.received(game.name)
        : LobbyBirthdayText.ready;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Material(
        color: LobbyProtoStyle.primary,
        child: MosiTapSound(
          child: LobbyCanvas(
            design: LobbyProtoStyle.phoneCanvas,
            builder: (context, m) => Stack(
              children: <Widget>[
                Positioned.fill(
                  child: ColoredBox(color: LobbyProtoStyle.primary),
                ),
                const Positioned.fill(child: LobbyConfetti()),
                Positioned(
                  left: m.px(24),
                  right: m.px(24),
                  top: m.px(92),
                  child: Column(
                    children: <Widget>[
                      LobbyPartyHatOn(
                        show: true,
                        diameter: m.px(92),
                        child: Container(
                          width: m.px(92),
                          height: m.px(92),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            image: DecorationImage(
                              image: AssetImage(character.assetPath),
                              fit: BoxFit.cover,
                            ),
                            boxShadow: <BoxShadow>[
                              BoxShadow(
                                color: LobbyProtoStyle.surface,
                                spreadRadius: m.px(5),
                              ),
                            ],
                          ),
                        ),
                      ),
                      SizedBox(height: m.px(22)),
                      MosiText(
                        LobbyBirthdayText.greeting(widget.nickname),
                        textAlign: TextAlign.center,
                        style: LobbyProtoStyle.text(
                          m.px(30),
                          weight: FontWeight.w900,
                          height: 4 / 3,
                          letterSpacing: -m.px(.8),
                          color: LobbyProtoStyle.surface,
                          locale: locale,
                        ),
                      ),
                      SizedBox(height: m.px(8)),
                      Semantics(
                        liveRegion: true,
                        child: MosiText(
                          body,
                          textAlign: TextAlign.center,
                          style: LobbyProtoStyle.text(
                            m.px(16),
                            height: 1.5,
                            color: LobbyProtoStyle.surfaceA(.92),
                            locale: locale,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (game != null)
                  Positioned(
                    left: 0,
                    right: 0,
                    top: m.px(334),
                    height: m.px(330),
                    child: Center(
                      child: AnimatedSwitcher(
                        duration: LobbyMotion.rise,
                        switchInCurve: Curves.easeOutBack,
                        switchOutCurve: Curves.easeIn,
                        transitionBuilder: (child, animation) =>
                            ScaleTransition(
                              scale: animation,
                              child: FadeTransition(
                                opacity: CurvedAnimation(
                                  parent: animation,
                                  curve: const Interval(0, .5),
                                ),
                                child: child,
                              ),
                            ),
                        child: _open
                            ? LobbyGameCover(
                                game: game,
                                size: 232,
                                radius: 34,
                                titleSize: 34,
                                ringWidth: 7,
                              )
                            : _box(m),
                      ),
                    ),
                  ),
                Positioned(
                  left: m.px(20),
                  right: m.px(20),
                  bottom: m.px(36),
                  child: MosiPressable(
                    key: const ValueKey('phone-birthday-go'),
                    onPressed: _next,
                    haptic: true,
                    builder: (context, pressed) => AnimatedScale(
                      scale: pressed ? .98 : 1,
                      duration: MosiPressable.pressDuration,
                      child: Container(
                        height: m.px(60),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: LobbyProtoStyle.surface,
                          borderRadius: BorderRadius.circular(m.px(20)),
                        ),
                        child: MosiText(
                          game == null
                              ? LobbyBirthdayText.thanks
                              : _open
                              ? LobbyBirthdayText.take
                              : LobbyBirthdayText.open,
                          style: LobbyProtoStyle.text(
                            m.px(18),
                            weight: FontWeight.w900,
                            color: LobbyProtoStyle.primaryDeep,
                            locale: locale,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _box(LobbyMetrics m) => MosiPressable(
    onPressed: _openBox,
    semanticLabel: LobbyBirthdayText.open,
    builder: (context, pressed) => AnimatedBuilder(
      animation: _wiggle,
      child: CustomPaint(
        size: Size.square(m.px(230)),
        painter: const _GiftBoxPainter(),
      ),
      builder: (context, child) {
        // 한 번 흔들고 잠깐 쉽니다.
        final t = (_wiggle.value / .45).clamp(0.0, 1.0);
        return Transform.rotate(
          angle: math.sin(t * math.pi * 6) * .06 * (1 - t),
          alignment: const Alignment(0, .8),
          child: Transform.scale(scale: pressed ? .96 : 1, child: child),
        );
      },
    ),
  );
}

/// 리본을 맨 선물 상자입니다. 시안의 230×230 좌표를 그대로 씁니다.
class _GiftBoxPainter extends CustomPainter {
  const _GiftBoxPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 230);
    final paint = Paint();
    void rect(double x, double y, double w, double h, double r, Color color) =>
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(x, y, w, h),
            Radius.circular(r),
          ),
          paint..color = color,
        );
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(115, 208), width: 172, height: 24),
      paint..color = LobbyProtoStyle.primaryDeep,
    );
    rect(37, 98, 156, 106, 12, LobbyBirthdaySpec.box);
    rect(37, 98, 156, 22, 0, LobbyBirthdaySpec.boxShade);
    rect(99, 98, 32, 106, 0, LobbyBirthdaySpec.ribbon);
    rect(27, 72, 176, 38, 11, LobbyBirthdaySpec.boxLid);
    rect(97, 72, 36, 38, 0, LobbyBirthdaySpec.ribbonLight);
    void loop(double flip) {
      double x(double v) => 115 + (v - 115) * flip;
      canvas
        ..drawPath(
          Path()
            ..moveTo(x(113), 70)
            ..cubicTo(x(96), 26, x(50), 26, x(57), 50)
            ..cubicTo(x(62), 68, x(96), 70, x(113), 70)
            ..close(),
          paint..color = LobbyBirthdaySpec.ribbon,
        )
        ..drawPath(
          Path()
            ..moveTo(x(105), 62)
            ..cubicTo(x(96), 44, x(74), 38, x(73), 49)
            ..cubicTo(x(73), 58, x(92), 62, x(105), 62)
            ..close(),
          paint..color = LobbyBirthdaySpec.ribbonShade,
        );
    }

    loop(1);
    loop(-1);
    rect(101, 54, 28, 24, 9, LobbyBirthdaySpec.ribbonLight);
  }

  @override
  bool shouldRepaint(_GiftBoxPainter old) => false;
}
