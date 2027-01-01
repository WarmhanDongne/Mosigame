import 'package:game_kit/sound/sound_effects.dart';
import 'package:game_kit/sound/app_sounds.dart';
import 'package:flutter/material.dart';
import 'package:game_kit/mosi_ui/mosi_motion.dart';
import 'package:game_kit/mosi_ui/mosi_pressable.dart';
import 'package:game_kit/mosi_ui/mosi_text.dart';
import 'package:project00/platform/home/newgui/common/lobby_canvas.dart';
import 'package:project00/platform/home/newgui/common/lobby_modal.dart';
import 'package:project00/platform/home/newgui/common/lobby_strings.dart';
import 'package:project00/platform/home/newgui/common/lobby_welcome_strings.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_lobby_steps.dart';
import 'package:project00/platform/theme/lobby_prototype_style.dart';

/// 처음 시작할 때 한 번 받는 동의 창입니다.
///
/// 필수 세 항목은 두 버튼 모두에 들어 있고, 선택인 이용 통계만 버튼으로 고릅니다.
class PhoneConsentSheet extends StatelessWidget {
  const PhoneConsentSheet({
    super.key,
    required this.onAgree,
    required this.onView,
    this.busy = false,
    this.errorMessage,
  });

  /// [statistics]는 이용 통계까지 동의했는지입니다.
  final void Function({required bool statistics}) onAgree;

  /// 이용약관(1)·개인정보(2)의 전문을 엽니다.
  final ValueChanged<int> onView;

  /// 서버의 답을 기다리는 중이면 다시 누르지 못합니다.
  final bool busy;
  final String? errorMessage;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    final locale = Localizations.maybeLocaleOf(context);
    return LobbyBottomSheetFrame(
      semanticLabel: PhoneConsentText.title,
      padding: const EdgeInsets.fromLTRB(20, 30, 20, 26),
      scrim: .42,
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            MosiText(
              PhoneConsentText.title,
              style: LobbyProtoStyle.text(
                m.px(25),
                weight: FontWeight.w900,
                height: 1.3,
                letterSpacing: m.px(-.5),
                locale: locale,
              ),
            ),
            SizedBox(height: m.px(6)),
            MosiText(
              PhoneConsentText.subtitle,
              style: LobbyProtoStyle.text(
                m.px(14),
                height: 1.5,
                color: LobbyProtoStyle.inkA(.68),
                locale: locale,
              ),
            ),
            SizedBox(height: m.px(18)),
            PhoneConsentForm(
              onAgree: onAgree,
              onView: onView,
              busy: busy,
              errorMessage: errorMessage,
            ),
          ],
        ),
      ),
    );
  }
}

/// 동의 항목과 버튼입니다. 누르면 항목이 차례로 켜진 뒤 [onAgree]를 부릅니다.
///
/// 첫 시작 창과 회원가입의 약관 단계가 함께 씁니다.
class PhoneConsentForm extends StatefulWidget {
  const PhoneConsentForm({
    super.key,
    required this.onAgree,
    required this.onView,
    this.busy = false,
    this.errorMessage,
    this.signUpLabel,
  });

  final void Function({required bool statistics}) onAgree;
  final ValueChanged<int> onView;
  final bool busy;
  final String? errorMessage;

  /// 회원가입의 버튼 글자입니다. 있으면 필수 항목만 받고 버튼을 하나만 둡니다.
  final String? signUpLabel;

  @override
  State<PhoneConsentForm> createState() => _PhoneConsentFormState();
}

class _PhoneConsentFormState extends State<PhoneConsentForm> {
  static const int _statistics = 3;
  static const Duration _step = Duration(milliseconds: 110);

  /// 켜진 항목의 수와, 이용 통계를 건너뛰는지입니다.
  int _on = 0;
  bool _skip = false;
  bool _running = false;

  List<(String, String)> get _items => widget.signUpLabel == null
      ? PhoneConsentText.items
      : PhoneConsentText.items.sublist(0, _statistics);

  @override
  void didUpdateWidget(PhoneConsentForm old) {
    super.didUpdateWidget(old);
    // 서버가 받지 못했으면 다시 고를 수 있게 되돌립니다.
    if (old.busy && !widget.busy) {
      setState(() {
        _on = 0;
        _running = false;
      });
    }
  }

  Future<void> _go(bool statistics) async {
    if (_running || widget.busy) return;
    setState(() {
      _running = true;
      _skip = !statistics;
    });
    final still = MediaQuery.disableAnimationsOf(context);
    for (var i = 1; i <= _items.length; i++) {
      if (!still) await Future<void>.delayed(_step);
      if (!mounted) return;
      SoundEffects.play(context, AppSounds.select);
      setState(() => _on = i);
    }
    if (!still) await Future<void>.delayed(_step * 2);
    if (!mounted) return;
    widget.onAgree(statistics: statistics);
    // 기다림 없이 바로 실패하면 busy가 바뀌지 않으므로 여기서 되돌립니다.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || widget.busy || !_running) return;
      setState(() {
        _on = 0;
        _running = false;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    final locale = Localizations.maybeLocaleOf(context);
    final waiting = widget.busy || _running;
    final error = widget.errorMessage;
    final signUpLabel = widget.signUpLabel;
    TextStyle text(
      double size, {
      FontWeight weight = FontWeight.w400,
      Color? color,
    }) => LobbyProtoStyle.text(
      m.px(size),
      weight: weight,
      color: color ?? LobbyProtoStyle.ink,
      locale: locale,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Container(
          padding: m.insets(left: 16, top: 4, right: 16, bottom: 4),
          decoration: BoxDecoration(
            color: LobbyProtoStyle.primaryA(.05),
            borderRadius: BorderRadius.circular(m.px(24)),
          ),
          child: Column(
            children: <Widget>[
              for (final (i, item) in _items.indexed)
                _ConsentRow(
                  key: ValueKey('phone-consent-$i'),
                  title: item.$1,
                  body: item.$2,
                  optional: i == _statistics,
                  checked: _on > i && !(i == _statistics && _skip),
                  onView: i == 1 || i == 2 ? () => widget.onView(i) : null,
                ),
            ],
          ),
        ),
        if (error != null) ...<Widget>[
          SizedBox(height: m.px(12)),
          Semantics(
            liveRegion: true,
            child: MosiText(
              error,
              textAlign: TextAlign.center,
              style: text(
                14,
                weight: FontWeight.w700,
                color: LobbyProtoStyle.fresh,
              ),
            ),
          ),
        ],
        SizedBox(height: m.px(18)),
        if (widget.busy)
          SizedBox(
            height: m.px(signUpLabel == null ? 62 + 6 + 46 : 62),
            child: const Center(child: PhoneLoadingDots(size: 9)),
          )
        else ...<Widget>[
          PhonePrimaryButton(
            key: const ValueKey('phone-consent-all'),
            label: signUpLabel ?? PhoneConsentText.agreeAll,
            height: 62,
            radius: 20,
            fontSize: 19,
            onPressed: waiting ? null : () => _go(signUpLabel == null),
          ),
          if (signUpLabel == null) ...<Widget>[
            SizedBox(height: m.px(6)),
            MosiPressable(
              key: const ValueKey('phone-consent-required'),
              onPressed: waiting ? null : () => _go(false),
              builder: (context, pressed) => SizedBox(
                height: m.px(46),
                child: Center(
                  child: MosiText(
                    PhoneConsentText.withoutStatistics,
                    style: text(
                      15,
                      weight: FontWeight.w500,
                      color: LobbyProtoStyle.textBody,
                    ).copyWith(decoration: TextDecoration.underline),
                  ),
                ),
              ),
            ),
          ],
        ],
      ],
    );
  }
}

class _ConsentRow extends StatelessWidget {
  const _ConsentRow({
    super.key,
    required this.title,
    required this.body,
    required this.optional,
    required this.checked,
    this.onView,
  });

  final String title;
  final String body;
  final bool optional;
  final bool checked;

  /// 전문이 있는 항목이면 줄 전체를 눌러 엽니다.
  final VoidCallback? onView;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    final locale = Localizations.maybeLocaleOf(context);
    final onView = this.onView;
    final row = Padding(
      padding: m.insets(top: 13, bottom: 13),
      child: Row(
        children: <Widget>[
          AnimatedScale(
            scale: checked ? 1 : .86,
            duration: MosiMotion.of(context, MosiMotion.state),
            curve: Curves.easeOutBack,
            child: AnimatedContainer(
              duration: MosiMotion.of(context, MosiMotion.state),
              width: m.px(28),
              height: m.px(28),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: checked
                    ? LobbyProtoStyle.primary
                    : LobbyProtoStyle.primaryA(.2),
              ),
              child: Icon(
                Icons.check_rounded,
                size: m.px(18),
                color: LobbyProtoStyle.surface,
              ),
            ),
          ),
          SizedBox(width: m.px(13)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    LobbyFieldTag(
                      optional
                          ? PhoneConsentText.optional
                          : PhoneConsentText.required,
                      strong: !optional,
                    ),
                    SizedBox(width: m.px(6)),
                    Flexible(
                      child: MosiText(
                        title,
                        style: LobbyProtoStyle.text(
                          m.px(16),
                          weight: FontWeight.w700,
                          locale: locale,
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: m.px(3)),
                MosiText(
                  body,
                  style: LobbyProtoStyle.text(
                    m.px(13),
                    height: 1.45,
                    color: LobbyProtoStyle.textMuted,
                    locale: locale,
                  ),
                ),
              ],
            ),
          ),
          if (onView != null)
            Icon(
              Icons.chevron_right_rounded,
              size: m.px(22),
              color: LobbyProtoStyle.textSubtle,
            ),
        ],
      ),
    );
    return Semantics(
      checked: checked,
      child: onView == null
          ? row
          : MosiPressable(
              onPressed: onView,
              semanticLabel: PhoneLobbyText.viewTerms(title),
              builder: (context, pressed) => row,
            ),
    );
  }
}

/// '필수'·'선택' 딱지입니다.
class LobbyFieldTag extends StatelessWidget {
  const LobbyFieldTag(this.label, {super.key, this.strong = false});

  final String label;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    return Container(
      padding: m.insets(left: 7, top: 2, right: 7, bottom: 2),
      decoration: BoxDecoration(
        color: strong ? LobbyProtoStyle.primarySoft : LobbyProtoStyle.inkA(.08),
        borderRadius: BorderRadius.circular(m.px(6)),
      ),
      child: MosiText(
        label,
        style: LobbyProtoStyle.text(
          m.px(12),
          weight: FontWeight.w700,
          color: strong ? LobbyProtoStyle.primary : LobbyProtoStyle.textMuted,
          locale: Localizations.maybeLocaleOf(context),
        ),
      ),
    );
  }
}
