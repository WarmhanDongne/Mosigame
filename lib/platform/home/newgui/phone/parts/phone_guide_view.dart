import 'package:game_kit/sound/sound_effects.dart';
import 'package:flutter/material.dart';
import 'package:game_kit/mosi_ui/mosi_pressable.dart';
import 'package:game_kit/mosi_ui/mosi_text.dart';
import 'package:game_kit/sound/app_sounds.dart';
import 'package:project00/gen/assets.gen.dart';
import 'package:project00/platform/home/newgui/common/lobby_brand.dart';
import 'package:project00/platform/home/newgui/common/lobby_canvas.dart';
import 'package:project00/platform/home/newgui/common/lobby_collection_parts.dart';
import 'package:project00/platform/home/newgui/common/lobby_strings.dart';
import 'package:project00/platform/home/newgui/common/lobby_welcome_strings.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_lobby_steps.dart';
import 'package:project00/platform/theme/lobby_prototype_style.dart';
import 'package:project00/platform/theme/lobby_motion_tokens.dart';

/// 휴대폰 첫 사용 안내 한 화면입니다. 단계는 바깥이 정합니다.
class PhoneFirstGuidePage extends StatelessWidget {
  const PhoneFirstGuidePage({
    super.key,
    required this.index,
    required this.onPrev,
    required this.onNext,
    this.onClose,
  });

  static const int stepCount = 3;

  final int index;

  /// 첫 단계에서는 null입니다.
  final VoidCallback? onPrev;
  final VoidCallback onNext;

  /// '이용 설명'으로 다시 볼 때만 있는 닫기입니다.
  final VoidCallback? onClose;

  static final List<AssetGenImage> _art = <AssetGenImage>[
    Assets.images.guide.phoneGuide1,
    Assets.images.guide.phoneGuide2,
    Assets.images.guide.phoneGuide3,
  ];

  @override
  Widget build(BuildContext context) => LobbyCanvas(
    design: LobbyProtoStyle.phoneCanvas,
    builder: (context, m) {
      final last = index == stepCount - 1;
      final onPrev = this.onPrev, onClose = this.onClose;
      return DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: <Color>[
              LobbyProtoStyle.surface,
              LobbyProtoStyle.canvasTint,
            ],
          ),
        ),
        child: Stack(
          children: <Widget>[
            for (var i = 0; i < stepCount; i++)
              Positioned(
                left: 0,
                right: 0,
                top: m.px(104),
                height: m.px(390),
                child: _GuideShift(
                  place: i.compareTo(index),
                  offset: Offset(m.px(28), 0),
                  child: _art[i].image(fit: BoxFit.contain),
                ),
              ),
            Positioned(
              left: 0,
              right: 0,
              top: m.px(104),
              height: m.px(420),
              child: _GuideShift(
                place: (stepCount - 1).compareTo(index),
                child: Stack(
                  children: <Widget>[
                    Positioned(
                      left: m.px(44),
                      top: m.px(298),
                      child: _GuideTag(PhoneGuideText.sharedScreen),
                    ),
                    Positioned(
                      right: m.px(24),
                      top: m.px(374),
                      child: _GuideTag(PhoneGuideText.privateScreen),
                    ),
                  ],
                ),
              ),
            ),
            Positioned(
              left: m.px(24),
              top: m.px(62),
              child: LobbyBrandMark(height: 26, label: PhoneLobbyText.logoAlt),
            ),
            for (final (i, (title, body)) in PhoneGuideText.steps.indexed)
              Positioned(
                left: m.px(24),
                right: m.px(24),
                top: m.px(510),
                bottom: m.px(130),
                child: _GuideShift(
                  place: i.compareTo(index),
                  offset: Offset(0, m.px(14)),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.topLeft,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        MosiText(
                          title,
                          style: LobbyProtoStyle.text(
                            m.px(34),
                            weight: FontWeight.w900,
                            height: 43 / 34,
                            letterSpacing: -m.px(1),
                            locale: Localizations.maybeLocaleOf(context),
                          ),
                        ),
                        SizedBox(height: m.px(12)),
                        MosiText(
                          body,
                          style: LobbyProtoStyle.text(
                            m.px(16),
                            weight: FontWeight.w500,
                            height: 25 / 16,
                            color: LobbyProtoStyle.textBody,
                            locale: Localizations.maybeLocaleOf(context),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            Positioned(
              left: m.px(24),
              bottom: m.px(118),
              child: _GuideDots(index: index),
            ),
            Positioned(
              left: m.px(24),
              right: m.px(24),
              bottom: m.px(36),
              child: Row(
                children: <Widget>[
                  if (onPrev != null) ...<Widget>[
                    MosiPressable(
                      key: const ValueKey('first-launch-guide-prev'),
                      onPressed: onPrev,
                      builder: (context, pressed) => Container(
                        height: m.px(58),
                        constraints: BoxConstraints(minWidth: m.px(88)),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: LobbyProtoStyle.primaryA(.08),
                          borderRadius: BorderRadius.circular(m.px(18)),
                        ),
                        child: MosiText(
                          PhoneGuideText.back,
                          style: LobbyProtoStyle.text(
                            m.px(17),
                            weight: FontWeight.w700,
                            color: LobbyProtoStyle.primary,
                            locale: Localizations.maybeLocaleOf(context),
                          ),
                        ),
                      ),
                    ),
                    SizedBox(width: m.px(10)),
                  ],
                  Expanded(
                    child: PhonePrimaryButton(
                      key: const ValueKey('first-launch-guide-next'),
                      label: !last
                          ? PhoneGuideText.next
                          : onClose == null
                          ? PhoneGuideText.start
                          : PhoneGuideText.done,
                      onPressed: onNext,
                    ),
                  ),
                ],
              ),
            ),
            if (onClose != null)
              Positioned(
                right: m.px(20),
                top: m.px(53),
                child: LobbySheetCloseButton(
                  key: const ValueKey('phone-guide-close'),
                  label: PhoneGuideText.close,
                  onPressed: onClose,
                ),
              ),
          ],
        ),
      );
    },
  );
}

/// 안내를 처음부터 다시 봅니다('이용 설명'). 마지막 단계나 닫기로 돌아옵니다.
Future<void> showPhoneGuide(BuildContext context) {
  SoundEffects.play(context, AppSounds.open);
  return Navigator.of(context, rootNavigator: true).push<void>(
    MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (_) => const _PhoneGuideAgain(),
    ),
  );
}

class _PhoneGuideAgain extends StatefulWidget {
  const _PhoneGuideAgain();

  @override
  State<_PhoneGuideAgain> createState() => _PhoneGuideAgainState();
}

class _PhoneGuideAgainState extends State<_PhoneGuideAgain> {
  int _index = 0;

  void _close() {
    SoundEffects.play(context, AppSounds.close);
    Navigator.of(context).pop();
  }

  void _go(int delta) {
    final next = _index + delta;
    if (next >= PhoneFirstGuidePage.stepCount) {
      _close();
    } else if (next >= 0) {
      SoundEffects.play(context, AppSounds.page);
      setState(() => _index = next);
    }
  }

  @override
  Widget build(BuildContext context) => Material(
    child: MosiTapSound(
      child: GestureDetector(
        onHorizontalDragEnd: (details) {
          final velocity = details.primaryVelocity ?? 0;
          if (velocity > 300) _go(-1);
          if (velocity < -300 && _index < PhoneFirstGuidePage.stepCount - 1) {
            _go(1);
          }
        },
        child: PhoneFirstGuidePage(
          index: _index,
          onPrev: _index == 0 ? null : () => _go(-1),
          onNext: () => _go(1),
          onClose: _close,
        ),
      ),
    ),
  );
}

/// 지금 단계([place] 0)만 보이고, 앞뒤 단계는 옆으로 물러나 사라집니다.
class _GuideShift extends StatelessWidget {
  const _GuideShift({
    required this.place,
    required this.child,
    this.offset = Offset.zero,
  });

  final int place;
  final Offset offset;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final shown = place == 0;
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : LobbyMotion.move;
    return ExcludeSemantics(
      excluding: !shown,
      child: IgnorePointer(
        ignoring: !shown,
        child: AnimatedOpacity(
          opacity: shown ? 1 : 0,
          duration: duration,
          child: TweenAnimationBuilder<Offset>(
            tween: Tween<Offset>(end: offset * place.sign.toDouble()),
            duration: duration,
            curve: Curves.easeOutCubic,
            builder: (context, value, child) =>
                Transform.translate(offset: value, child: child),
            child: child,
          ),
        ),
      ),
    );
  }
}

class _GuideTag extends StatelessWidget {
  const _GuideTag(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    return Container(
      padding: m.insets(left: 12, top: 6, right: 12, bottom: 6),
      decoration: BoxDecoration(
        color: LobbyProtoStyle.surface,
        borderRadius: BorderRadius.circular(m.px(99)),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: LobbyProtoStyle.inkA(.18),
            blurRadius: m.px(16),
            offset: Offset(0, m.px(6)),
          ),
        ],
      ),
      child: MosiText(
        label,
        style: LobbyProtoStyle.text(
          m.px(13),
          weight: FontWeight.w700,
          locale: Localizations.maybeLocaleOf(context),
        ),
      ),
    );
  }
}

class _GuideDots extends StatelessWidget {
  const _GuideDots({required this.index});

  final int index;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    return Row(
      children: <Widget>[
        for (var i = 0; i < PhoneFirstGuidePage.stepCount; i++) ...<Widget>[
          AnimatedContainer(
            duration: LobbyMotion.swap,
            width: m.px(i == index ? 28 : 10),
            height: m.px(9),
            decoration: BoxDecoration(
              color: i == index
                  ? LobbyProtoStyle.primary
                  : LobbyProtoStyle.primaryA(.25),
              borderRadius: BorderRadius.circular(m.px(99)),
            ),
          ),
          SizedBox(width: m.px(7)),
        ],
        SizedBox(width: m.px(8)),
        MosiText(
          '${index + 1} / ${PhoneFirstGuidePage.stepCount}',
          style: LobbyProtoStyle.text(
            m.px(14),
            weight: FontWeight.w700,
            color: LobbyProtoStyle.textSubtle,
          ),
        ),
      ],
    );
  }
}
