import 'package:flutter/material.dart';
import 'package:game_kit/mosi_ui/mosi_pressable.dart';
import 'package:project00/platform/home/collection/lobby_progress.dart';
import 'package:project00/platform/home/newgui/common/lobby_brand.dart';
import 'package:project00/platform/home/newgui/common/lobby_canvas.dart';
import 'package:project00/platform/home/newgui/common/lobby_controls.dart';
import 'package:project00/platform/home/newgui/common/lobby_strings.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_challenge_sheet.dart';
import 'package:project00/platform/theme/lobby_prototype_style.dart';

/// 휴대폰 화면의 공통 바깥 여백입니다(시안: 좌우 20, 위 124, 아래 36).
class PhoneStepBody extends StatelessWidget {
  const PhoneStepBody({
    super.key,
    required this.child,
    this.top = 124,
    this.bottom = 36,
  });

  final Widget child;
  final double top;
  final double bottom;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    return Padding(
      padding: EdgeInsets.only(
        left: m.px(20),
        right: m.px(20),
        top: m.px(top),
        bottom: m.px(bottom),
      ),
      child: child,
    );
  }
}

/// 게스트 로그인을 기다리는 첫 화면입니다.
class PhoneBootStep extends StatelessWidget {
  const PhoneBootStep({super.key});

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    final locale = Localizations.maybeLocaleOf(context);
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          LobbyBrandMark(height: 52, label: PhoneLobbyText.logoAlt),
          SizedBox(height: m.px(28)),
          const PhoneLoadingDots(size: 9),
          SizedBox(height: m.px(12)),
          Text(
            PhoneLobbyText.boot,
            style: LobbyProtoStyle.text(
              m.px(15),
              color: LobbyProtoStyle.textMuted,
              locale: locale,
            ),
          ),
        ],
      ),
    );
  }
}

/// 점 세 개가 번갈아 밝아지는 표시입니다.
class PhoneLoadingDots extends StatefulWidget {
  const PhoneLoadingDots({super.key, this.size = 8});

  final double size;

  @override
  State<PhoneLoadingDots> createState() => _PhoneLoadingDotsState();
}

class _PhoneLoadingDotsState extends State<PhoneLoadingDots>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) => Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          for (var i = 0; i < 3; i++) ...<Widget>[
            if (i > 0) SizedBox(width: m.px(7)),
            Opacity(
              opacity: _opacity(i),
              child: Container(
                width: m.px(widget.size),
                height: m.px(widget.size),
                decoration: const BoxDecoration(
                  color: LobbyProtoStyle.primary,
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  double _opacity(int index) {
    final shifted = (_controller.value - index * .17) % 1;
    final wave = shifted < .5 ? shifted * 2 : (1 - shifted) * 2;
    return .25 + wave * .75;
  }
}

/// 약관 동의 화면입니다.
class PhoneTermsStep extends StatelessWidget {
  const PhoneTermsStep({
    super.key,
    required this.agreements,
    required this.onToggle,
    required this.onToggleAll,
    required this.onContinue,
  });

  /// 나이·이용약관·개인정보 순서입니다.
  final List<bool> agreements;
  final void Function(int index, bool value) onToggle;
  final ValueChanged<bool> onToggleAll;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    final locale = Localizations.maybeLocaleOf(context);
    final all = agreements.every((value) => value);
    final left = agreements.where((value) => !value).length;
    final titles = <String>[
      PhoneLobbyText.age14,
      PhoneLobbyText.tos,
      PhoneLobbyText.priv,
    ];
    final subs = <String>[
      PhoneLobbyText.age14Sub,
      PhoneLobbyText.tosSub,
      PhoneLobbyText.privSub,
    ];
    return PhoneStepBody(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            PhoneLobbyText.guestTitle,
            style: LobbyProtoStyle.text(
              m.px(28),
              weight: FontWeight.w900,
              letterSpacing: m.px(-.6),
              locale: locale,
            ),
          ),
          SizedBox(height: m.px(8)),
          Text(
            PhoneLobbyText.guestDesc,
            style: LobbyProtoStyle.text(
              m.px(14),
              height: 1.6,
              color: LobbyProtoStyle.textMuted,
              locale: locale,
            ),
          ),
          SizedBox(height: m.px(20)),
          Container(
            padding: EdgeInsets.fromLTRB(m.px(16), m.px(6), m.px(16), m.px(10)),
            decoration: BoxDecoration(
              color: LobbyProtoStyle.surfaceA(.94),
              borderRadius: BorderRadius.circular(m.px(26)),
              border: Border.all(color: LobbyProtoStyle.border),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: LobbyProtoStyle.primaryA(.12),
                  blurRadius: m.px(34),
                  offset: Offset(0, m.px(14)),
                ),
              ],
            ),
            child: Column(
              children: <Widget>[
                _CheckRow(
                  checked: all,
                  size: 24,
                  minHeight: 58,
                  onChanged: () => onToggleAll(!all),
                  child: Text(
                    PhoneLobbyText.agreeAll,
                    style: LobbyProtoStyle.text(
                      m.px(17),
                      weight: FontWeight.w900,
                      locale: locale,
                    ),
                  ),
                ),
                Container(height: 1, color: LobbyProtoStyle.inkA(.08)),
                for (var i = 0; i < agreements.length; i++)
                  _CheckRow(
                    checked: agreements[i],
                    size: 22,
                    minHeight: 58,
                    alignTop: true,
                    onChanged: () => onToggle(i, !agreements[i]),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: m.px(7),
                                vertical: m.px(2),
                              ),
                              decoration: BoxDecoration(
                                color: LobbyProtoStyle.primarySoft,
                                borderRadius: BorderRadius.circular(m.px(6)),
                              ),
                              child: Text(
                                PhoneLobbyText.req,
                                style: LobbyProtoStyle.text(
                                  m.px(12),
                                  color: LobbyProtoStyle.primary,
                                  locale: locale,
                                ),
                              ),
                            ),
                            SizedBox(width: m.px(6)),
                            Flexible(
                              child: Text(
                                titles[i],
                                style: LobbyProtoStyle.text(
                                  m.px(15),
                                  weight: FontWeight.w700,
                                  locale: locale,
                                ),
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: m.px(3)),
                        Text(
                          subs[i],
                          style: LobbyProtoStyle.text(
                            m.px(13),
                            color: LobbyProtoStyle.textSubtle,
                            locale: locale,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const Spacer(),
          SizedBox(
            height: m.px(20),
            child: Center(
              child: Text(
                left == 0 ? '' : PhoneLobbyText.termsLeft(left),
                style: LobbyProtoStyle.text(
                  m.px(13),
                  color: LobbyProtoStyle.textSubtle,
                  locale: locale,
                ),
              ),
            ),
          ),
          SizedBox(height: m.px(10)),
          PhonePrimaryButton(
            key: const ValueKey('phone-terms-continue'),
            label: PhoneLobbyText.agreeGo,
            onPressed: left == 0 ? onContinue : null,
          ),
        ],
      ),
    );
  }
}

class _CheckRow extends StatelessWidget {
  const _CheckRow({
    required this.checked,
    required this.onChanged,
    required this.child,
    required this.size,
    required this.minHeight,
    this.alignTop = false,
  });

  final bool checked;
  final VoidCallback onChanged;
  final Widget child;
  final double size;
  final double minHeight;
  final bool alignTop;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    return MosiPressable(
      onPressed: onChanged,
      builder: (context, pressed) => Container(
        constraints: BoxConstraints(minHeight: m.px(minHeight)),
        padding: EdgeInsets.symmetric(vertical: m.px(12)),
        child: Row(
          crossAxisAlignment: alignTop
              ? CrossAxisAlignment.start
              : CrossAxisAlignment.center,
          children: <Widget>[
            LobbyCheckBox(checked: checked, size: size),
            SizedBox(width: m.px(12)),
            Expanded(child: child),
          ],
        ),
      ),
    );
  }
}

/// 네모 체크 표시입니다.
class LobbyCheckBox extends StatelessWidget {
  const LobbyCheckBox({super.key, required this.checked, this.size = 22});

  final bool checked;
  final double size;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    return Container(
      width: m.px(size),
      height: m.px(size),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: checked ? LobbyProtoStyle.primary : LobbyProtoStyle.surface,
        borderRadius: BorderRadius.circular(m.px(6)),
        border: Border.all(
          color: checked ? LobbyProtoStyle.primary : LobbyProtoStyle.inkA(.25),
          width: m.px(2),
        ),
      ),
      child: checked
          ? Icon(
              Icons.check_rounded,
              size: m.px(size * .72),
              color: LobbyProtoStyle.surface,
            )
          : null,
    );
  }
}

/// 휴대폰의 큰 보라 버튼입니다.
class PhonePrimaryButton extends StatelessWidget {
  const PhonePrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.height = 58,
    this.radius = 18,
    this.fontSize = 17,
  });

  final String label;
  final VoidCallback? onPressed;
  final double height;
  final double radius;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    final enabled = onPressed != null;
    return MosiPressable(
      onPressed: onPressed,
      haptic: true,
      builder: (context, pressed) => AnimatedScale(
        scale: pressed ? .98 : 1,
        duration: MosiPressable.pressDuration,
        curve: MosiPressable.curve,
        child: Container(
          width: double.infinity,
          height: m.px(height),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: enabled
                ? LobbyProtoStyle.primary
                : LobbyProtoStyle.primaryA(.35),
            borderRadius: BorderRadius.circular(m.px(radius)),
            boxShadow: enabled
                ? LobbyProtoStyle.primaryShadow(m.scale)
                : const <BoxShadow>[],
          ),
          child: Text(
            label,
            style: LobbyProtoStyle.text(
              m.px(fontSize),
              weight: FontWeight.w700,
              color: LobbyProtoStyle.surface,
              locale: Localizations.maybeLocaleOf(context),
            ),
          ),
        ),
      ),
    );
  }
}

/// QR을 비추는 홈 화면입니다.
class PhoneScanStep extends StatelessWidget {
  const PhoneScanStep({
    super.key,
    required this.onScan,
    required this.onEnterCode,
    this.scanner,
    this.collection,
    this.onChallenges,
  });

  final VoidCallback onScan;
  final VoidCallback onEnterCode;

  /// 실제 카메라 미리보기입니다. 없으면 시안의 그림을 보여 줍니다.
  final Widget? scanner;

  /// 있으면 방 코드 버튼 위에 도전과제 카드를 보여 줍니다.
  final LobbyCollection? collection;
  final VoidCallback? onChallenges;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    final locale = Localizations.maybeLocaleOf(context);
    final collection = this.collection;
    final onChallenges = this.onChallenges;
    return PhoneStepBody(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          RichText(
            text: TextSpan(
              style: LobbyProtoStyle.text(
                m.px(28),
                weight: FontWeight.w900,
                height: 1.35,
                letterSpacing: m.px(-.6),
                locale: locale,
              ),
              children: <TextSpan>[
                TextSpan(text: PhoneLobbyText.homeA),
                TextSpan(
                  text: 'QR',
                  style: const TextStyle(color: LobbyProtoStyle.primary),
                ),
                TextSpan(text: PhoneLobbyText.homeB),
              ],
            ),
          ),
          SizedBox(height: m.px(26)),
          Center(
            child: MosiPressable(
              onPressed: onScan,
              semanticLabel: PhoneLobbyText.aScan,
              builder: (context, pressed) => ClipRRect(
                borderRadius: BorderRadius.circular(m.px(30)),
                child: SizedBox(
                  width: m.px(300),
                  height: m.px(300),
                  child: scanner ?? const PhoneScannerArt(),
                ),
              ),
            ),
          ),
          SizedBox(height: m.px(16)),
          Center(
            child: Text(
              PhoneLobbyText.homeHint,
              textAlign: TextAlign.center,
              style: LobbyProtoStyle.text(
                m.px(14),
                color: LobbyProtoStyle.textMuted,
                locale: locale,
              ),
            ),
          ),
          const Spacer(),
          if (collection != null && onChallenges != null) ...<Widget>[
            PhoneChallengeCard(
              key: const ValueKey('phone-lobby-challenge-card'),
              collection: collection,
              onPressed: onChallenges,
            ),
            SizedBox(height: m.px(12)),
          ],
          MosiPressable(
            onPressed: onEnterCode,
            haptic: true,
            builder: (context, pressed) => Container(
              height: m.px(58),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: LobbyProtoStyle.surfaceA(.92),
                borderRadius: BorderRadius.circular(m.px(18)),
                border: Border.all(color: LobbyProtoStyle.border),
                boxShadow: LobbyProtoStyle.glassShadow(m.scale, strength: .8),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  Icon(
                    Icons.dialpad_rounded,
                    size: m.px(20),
                    color: LobbyProtoStyle.ink,
                  ),
                  SizedBox(width: m.px(8)),
                  Text(
                    PhoneLobbyText.orCode,
                    style: LobbyProtoStyle.text(
                      m.px(17),
                      weight: FontWeight.w700,
                      locale: locale,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 카메라를 켜기 전에 보여 주는 시안의 스캐너 그림입니다.
class PhoneScannerArt extends StatefulWidget {
  const PhoneScannerArt({super.key});

  @override
  State<PhoneScannerArt> createState() => _PhoneScannerArtState();
}

class _PhoneScannerArtState extends State<PhoneScannerArt>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2600),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: const Alignment(0, -.1),
          radius: .9,
          colors: <Color>[
            LobbyProtoStyle.cameraSurface,
            LobbyProtoStyle.darkSurface,
          ],
          stops: const <double>[0, .75],
        ),
      ),
      child: Stack(
        children: <Widget>[
          for (final corner in <Alignment>[
            Alignment.topLeft,
            Alignment.topRight,
            Alignment.bottomLeft,
            Alignment.bottomRight,
          ])
            Align(
              alignment: corner,
              child: Padding(
                padding: EdgeInsets.all(m.px(40)),
                child: _Corner(alignment: corner),
              ),
            ),
          AnimatedBuilder(
            animation: _controller,
            builder: (context, _) => Positioned(
              left: m.px(52),
              right: m.px(52),
              top: m.px(56) + m.px(184) * _controller.value,
              child: Container(
                height: m.px(2),
                decoration: BoxDecoration(
                  color: LobbyProtoStyle.primarySoft,
                  boxShadow: <BoxShadow>[
                    BoxShadow(
                      color: LobbyProtoStyle.primarySoft,
                      blurRadius: m.px(12),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Corner extends StatelessWidget {
  const _Corner({required this.alignment});

  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    final top = alignment.y < 0;
    final left = alignment.x < 0;
    final side = BorderSide(color: LobbyProtoStyle.surface, width: m.px(4));
    return SizedBox(
      width: m.px(40),
      height: m.px(40),
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(
            top: top ? side : BorderSide.none,
            bottom: top ? BorderSide.none : side,
            left: left ? side : BorderSide.none,
            right: left ? BorderSide.none : side,
          ),
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(top && left ? m.px(14) : 0),
            topRight: Radius.circular(top && !left ? m.px(14) : 0),
            bottomLeft: Radius.circular(!top && left ? m.px(14) : 0),
            bottomRight: Radius.circular(!top && !left ? m.px(14) : 0),
          ),
        ),
      ),
    );
  }
}

/// 방 코드를 직접 넣는 화면입니다.
class PhoneCodeStep extends StatelessWidget {
  const PhoneCodeStep({
    super.key,
    required this.code,
    required this.length,
    required this.onBack,
    required this.onTapBoxes,
    required this.onEnter,
    this.message,
    this.messageIsError = false,
    this.busy = false,
  });

  final String code;
  final int length;
  final VoidCallback onBack;
  final VoidCallback onTapBoxes;
  final VoidCallback onEnter;
  final String? message;
  final bool messageIsError;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    final locale = Localizations.maybeLocaleOf(context);
    final filled = code.length >= length;
    return PhoneStepBody(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Align(
            alignment: Alignment.centerLeft,
            child: LobbyPillButton(
              onPressed: onBack,
              height: 44,
              horizontalPadding: 12,
              background: LobbyProtoStyle.surfaceA(.88),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Icon(
                    Icons.chevron_left_rounded,
                    size: m.px(18),
                    color: LobbyProtoStyle.ink,
                  ),
                  SizedBox(width: m.px(4)),
                  Text(
                    PhoneLobbyText.byQR,
                    style: LobbyProtoStyle.text(m.px(15), locale: locale),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(height: m.px(22)),
          Text(
            PhoneLobbyText.codeTitle,
            style: LobbyProtoStyle.text(
              m.px(28),
              weight: FontWeight.w900,
              letterSpacing: m.px(-.6),
              locale: locale,
            ),
          ),
          SizedBox(height: m.px(8)),
          Text(
            PhoneLobbyText.codeSub,
            style: LobbyProtoStyle.text(
              m.px(15),
              color: LobbyProtoStyle.textMuted,
              locale: locale,
            ),
          ),
          SizedBox(height: m.px(28)),
          Semantics(
            label: PhoneLobbyText.aCodeBoxes,
            textField: true,
            child: GestureDetector(
              onTap: onTapBoxes,
              behavior: HitTestBehavior.opaque,
              child: Row(
                children: <Widget>[
                  for (var i = 0; i < length; i++) ...<Widget>[
                    if (i > 0) SizedBox(width: m.px(10)),
                    Expanded(
                      child: _CodeBox(
                        character: i < code.length ? code[i] : '',
                        caret: i == code.length,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          SizedBox(height: m.px(14)),
          if (message != null || !filled)
            Text(
              message ?? PhoneLobbyText.codeMoreCount(length - code.length),
              style: LobbyProtoStyle.text(
                m.px(14),
                weight: FontWeight.w700,
                color: messageIsError
                    ? LobbyProtoStyle.fresh
                    : LobbyProtoStyle.textMuted,
                locale: locale,
              ),
            ),
          const Spacer(),
          PhonePrimaryButton(
            key: const ValueKey('phone-code-enter'),
            label: PhoneLobbyText.enter,
            onPressed: filled && !busy ? onEnter : null,
          ),
        ],
      ),
    );
  }
}

class _CodeBox extends StatelessWidget {
  const _CodeBox({required this.character, required this.caret});

  final String character;
  final bool caret;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    final filled = character.isNotEmpty;
    return Container(
      height: m.px(68),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: filled || caret
            ? LobbyProtoStyle.surface
            : LobbyProtoStyle.surfaceA(.82),
        borderRadius: BorderRadius.circular(m.px(18)),
        border: filled || caret
            ? null
            : Border.all(
                color: LobbyProtoStyle.inkA(.2),
                style: BorderStyle.solid,
              ),
        boxShadow: <BoxShadow>[
          if (caret)
            BoxShadow(color: LobbyProtoStyle.primary, spreadRadius: m.px(3)),
          if (filled || caret)
            BoxShadow(
              color: LobbyProtoStyle.primaryA(.1),
              blurRadius: m.px(16),
              offset: Offset(0, m.px(6)),
            ),
        ],
      ),
      child: filled
          ? Text(
              character,
              style: LobbyProtoStyle.text(m.px(30), weight: FontWeight.w900),
            )
          : caret
          ? const _Caret()
          : null,
    );
  }
}

class _Caret extends StatefulWidget {
  const _Caret();

  @override
  State<_Caret> createState() => _CaretState();
}

class _CaretState extends State<_Caret> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 1),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) => Opacity(
        opacity: _controller.value < .5 ? 1 : 0,
        child: Container(
          width: m.px(3),
          height: m.px(30),
          decoration: BoxDecoration(
            color: LobbyProtoStyle.primary,
            borderRadius: BorderRadius.circular(m.px(2)),
          ),
        ),
      ),
    );
  }
}
