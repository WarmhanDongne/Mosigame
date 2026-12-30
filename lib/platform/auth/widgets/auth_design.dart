import 'dart:async';

import 'package:flutter/material.dart';
import 'package:game_kit/core/layout/device_layout.dart';
import 'package:game_kit/localization/game_locale.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:game_kit/mosi_ui/mosi_pressable.dart';
import 'package:game_kit/mosi_ui/mosi_text.dart';
import 'package:project00/platform/auth/models/password_policy.dart';
import 'package:project00/platform/auth/widgets/auth_stage.dart';
import 'package:project00/platform/auth/widgets/auth_text.dart';
import 'package:project00/platform/home/newgui/common/lobby_canvas.dart';
import 'package:project00/platform/home/newgui/common/lobby_modal.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_lobby_steps.dart';
import 'package:project00/platform/theme/lobby_prototype_style.dart';
import 'package:project00/platform/theme/platform_input_style.dart';

//=======================로그인·회원가입 부품==============================
// 디자인 캔버스 '로그인'의 조각입니다. 바탕은 [AuthStage]가 그리고, 여기 있는
// 부품은 모두 그 안(흰 창·카드)에서 씁니다.

/// 화면 짧은 변이 태블릿 기준 이상이면 태블릿 배치를 씁니다.
bool isTabletLayout(BuildContext context) =>
    MediaQuery.sizeOf(context).shortestSide >= DeviceLayout.tabletBreakpoint;

/// 가입 단계처럼 흰 창 하나로 이루어진 인증 화면의 틀입니다.
///
/// 이미 [AuthStage] 안이면 [child]만 돌려주어, 화면이 바뀌어도 바탕이 그대로
/// 이어집니다.
class MosiAuthScaffold extends StatelessWidget {
  const MosiAuthScaffold({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) =>
      AuthStage.contains(context) ? child : AuthStage(sheet: child);
}

/// 창 안의 내용만 짧게 바꿉니다. 창의 높이도 함께 부드럽게 바뀝니다.
class MosiAuthTransition extends StatelessWidget {
  const MosiAuthTransition({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    const duration = MosiMotion.fade;
    return AnimatedSize(
      duration: duration,
      alignment: Alignment.topCenter,
      curve: Curves.easeInOut,
      child: AnimatedSwitcher(
        duration: duration,
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        transitionBuilder: (child, animation) => FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.04),
              end: Offset.zero,
            ).animate(animation),
            child: child,
          ),
        ),
        layoutBuilder: (current, previous) => Stack(
          alignment: Alignment.topCenter,
          children: [
            // 진입/퇴장 모두 같은 key와 위젯 구조를 유지합니다. 퇴장할 때만
            // wrapper를 추가하면 RegisterScreen이 재생성되어 링크를 재사용합니다.
            for (final child in [...previous, ?current])
              ExcludeFocus(
                key: child.key,
                excluding: child != current,
                child: ExcludeSemantics(
                  excluding: child != current,
                  child: IgnorePointer(
                    ignoring: child != current,
                    child: child,
                  ),
                ),
              ),
          ],
        ),
        child: child,
      ),
    );
  }
}

//=======================제목==============================
/// 회원가입 진행 단계 이름입니다(약관 동의 → 이메일 인증 → 비밀번호 → 프로필).
const signupSteps = ['약관 동의', '이메일 인증', '비밀번호', '프로필'];
const passwordSignupSteps = ['약관 동의', '계정 만들기', '이메일 인증', '프로필'];

/// 창 맨 위의 뒤로·제목·단계·닫기 줄입니다.
class MosiAuthHeader extends StatelessWidget {
  const MosiAuthHeader({
    super.key,
    required this.title,
    this.onBack,
    this.onClose,
    this.stepIndex,
    this.steps = signupSteps,
  });

  final String title;
  final VoidCallback? onBack;
  final VoidCallback? onClose;

  /// 지금 단계(0부터)입니다. null이면 '2 / 4' 표시를 그리지 않습니다.
  final int? stepIndex;
  final List<String> steps;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    final locale = Localizations.maybeLocaleOf(context);
    final stepIndex = this.stepIndex;
    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: m.px(44)),
      child: Row(
        children: <Widget>[
          if (onBack != null) ...<Widget>[
            _HeaderButton(
              icon: Icons.chevron_left_rounded,
              iconSize: 28,
              label: AuthText.back,
              onPressed: onBack!,
            ),
            SizedBox(width: m.px(10)),
          ],
          Expanded(
            child: Semantics(
              header: true,
              child: MosiText(
                title,
                style: LobbyProtoStyle.text(
                  m.px(22),
                  weight: FontWeight.w900,
                  height: 1.36,
                  letterSpacing: m.px(-.5),
                  locale: locale,
                ),
              ),
            ),
          ),
          if (stepIndex != null) ...<Widget>[
            SizedBox(width: m.px(8)),
            Semantics(
              label: '${steps[stepIndex].localized}, ${_step(stepIndex)}',
              excludeSemantics: true,
              child: AuthPill(_step(stepIndex)),
            ),
          ],
          if (onClose != null) ...<Widget>[
            SizedBox(width: m.px(8)),
            _HeaderButton(
              icon: Icons.close_rounded,
              iconSize: 22,
              label: AuthText.close,
              onPressed: onClose!,
            ),
          ],
        ],
      ),
    );
  }

  String _step(int index) => '${index + 1} / ${steps.length}';
}

class _HeaderButton extends StatelessWidget {
  const _HeaderButton({
    required this.icon,
    required this.iconSize,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;
  final double iconSize;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    return Tooltip(
      message: label,
      excludeFromSemantics: true,
      child: MosiPressable(
        onPressed: onPressed,
        semanticLabel: label,
        builder: (context, pressed) => Container(
          width: m.px(44),
          height: m.px(44),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: LobbyProtoStyle.primaryA(pressed ? .16 : .08),
          ),
          child: Icon(icon, size: m.px(iconSize), color: LobbyProtoStyle.ink),
        ),
      ),
    );
  }
}

/// 단계·이메일 주소를 담는 연보라 알약입니다.
class AuthPill extends StatelessWidget {
  const AuthPill(this.text, {super.key, this.color});

  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    return Container(
      padding: m.insets(left: 14, top: 7, right: 14, bottom: 7),
      decoration: BoxDecoration(
        color: LobbyProtoStyle.primarySoft,
        borderRadius: BorderRadius.circular(m.px(99)),
      ),
      child: MosiText(
        text,
        style: LobbyProtoStyle.text(
          m.px(15),
          weight: FontWeight.w700,
          color: color ?? LobbyProtoStyle.primaryDeep,
          locale: Localizations.maybeLocaleOf(context),
        ),
      ),
    );
  }
}

/// 제목 아래에 두는 설명 글입니다.
class AuthBody extends StatelessWidget {
  const AuthBody(this.text, {super.key, this.textAlign});

  final String text;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) => MosiText(
    text,
    textAlign: textAlign,
    style: LobbyProtoStyle.text(
      LobbyMetrics.of(context).px(15),
      height: 1.53,
      color: LobbyProtoStyle.textBody,
      locale: Localizations.maybeLocaleOf(context),
    ),
  );
}

//=======================입력칸==============================
/// 굵은 이름 + 입력칸입니다.
class MosiLabeledField extends StatelessWidget {
  const MosiLabeledField({
    super.key,
    required this.label,
    required this.child,
    this.hint,
  });

  final String label;
  final String? hint;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    final locale = Localizations.maybeLocaleOf(context);
    final hint = this.hint;
    TextStyle style(FontWeight weight, double opacity) => LobbyProtoStyle.text(
      m.px(14),
      weight: weight,
      height: 1.43,
      color: LobbyProtoStyle.inkA(opacity),
      locale: locale,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: MosiText(label, style: style(FontWeight.w700, .72)),
            ),
            if (hint != null) MosiText(hint, style: style(FontWeight.w500, .6)),
          ],
        ),
        SizedBox(height: m.px(8)),
        child,
      ],
    );
  }
}

/// 이메일 주소와 고른 뒷부분(@gmail.com 등)을 함께 다룹니다.
///
/// 앞부분만 적고 뒷부분을 고르면 주소를 완성해 주고, '@'를 직접 적으면 그대로
/// 씁니다.
class AuthEmailInput extends ChangeNotifier {
  AuthEmailInput() {
    controller.addListener(notifyListeners);
    focusNode.addListener(() {
      if (!focusNode.hasFocus) complete();
    });
  }

  static const List<String> domains = <String>[
    '@gmail.com',
    '@naver.com',
    '@daum.net',
  ];
  static final RegExp _pattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

  final TextEditingController controller = TextEditingController();
  final FocusNode focusNode = FocusNode();
  String? _domain;

  /// 서버로 보낼 주소입니다.
  String get address {
    final text = controller.text.trim().toLowerCase();
    if (text.isEmpty || text.contains('@')) return text;
    return '$text${_domain ?? ''}';
  }

  bool get isValid => _pattern.hasMatch(address);

  /// 켜 보여 줄 뒷부분입니다.
  String? get selectedDomain {
    final text = controller.text.trim().toLowerCase();
    if (!text.contains('@')) return _domain;
    return domains.where(text.endsWith).firstOrNull;
  }

  void pick(String domain) {
    _domain = domain;
    final id = controller.text.trim().split('@').first;
    if (id.isEmpty) {
      notifyListeners();
    } else {
      _write('$id$domain');
    }
  }

  /// 앞부분만 적었으면 고른 뒷부분을 붙입니다.
  void complete() {
    final domain = _domain;
    final text = controller.text.trim();
    if (text.isEmpty || text.contains('@') || domain == null) return;
    _write('$text$domain');
  }

  void _write(String text) => controller.value = TextEditingValue(
    text: text,
    selection: TextSelection.collapsed(offset: text.length),
  );

  @override
  void dispose() {
    controller.dispose();
    focusNode.dispose();
    super.dispose();
  }
}

/// 이메일 입력칸과 그 아래의 뒷부분 버튼 셋입니다.
class MosiEmailField extends StatelessWidget {
  const MosiEmailField({
    super.key,
    required this.input,
    this.enabled = true,
    this.showDomains = true,
    this.invalid = false,
    this.textInputAction = TextInputAction.next,
    this.onSubmitted,
  });

  final AuthEmailInput input;
  final bool enabled;
  final bool showDomains;
  final bool invalid;
  final TextInputAction textInputAction;
  final VoidCallback? onSubmitted;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    return ListenableBuilder(
      listenable: input,
      builder: (context, _) {
        final selected = input.selectedDomain;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            TextField(
              key: const Key('email-local-field'),
              controller: input.controller,
              focusNode: input.focusNode,
              enabled: enabled,
              keyboardType: TextInputType.emailAddress,
              textInputAction: textInputAction,
              autofillHints: const <String>[AutofillHints.email],
              autocorrect: false,
              enableSuggestions: false,
              onSubmitted: onSubmitted == null ? null : (_) => onSubmitted!(),
              style: platformFieldTextStyle(context, scale: m.scale),
              decoration: platformInputDecoration(
                context,
                hintText: AuthText.emailHint,
                scale: m.scale,
                invalid: invalid,
              ),
            ),
            if (showDomains) ...<Widget>[
              SizedBox(height: m.px(8)),
              Semantics(
                container: true,
                explicitChildNodes: true,
                label: AuthText.domains,
                child: Row(
                  children: <Widget>[
                    for (final (index, domain)
                        in AuthEmailInput.domains.indexed) ...<Widget>[
                      if (index > 0) SizedBox(width: m.px(6)),
                      Expanded(
                        // 글자가 긴 주소일수록 넓은 자리를 줍니다.
                        flex: domain.length,
                        child: _DomainChip(
                          domain,
                          selected: domain == selected,
                          onPressed: enabled ? () => input.pick(domain) : null,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

class _DomainChip extends StatelessWidget {
  const _DomainChip(
    this.domain, {
    required this.selected,
    required this.onPressed,
  });

  final String domain;
  final bool selected;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    return Semantics(
      selected: selected,
      child: MosiPressable(
        onPressed: onPressed,
        semanticLabel: domain,
        builder: (context, pressed) => AnimatedContainer(
          duration: MosiMotion.of(context, MosiMotion.state),
          constraints: BoxConstraints(minHeight: m.px(40)),
          alignment: Alignment.center,
          padding: m.insets(left: 4, right: 4),
          decoration: BoxDecoration(
            color: selected
                ? LobbyProtoStyle.primarySoft
                : LobbyProtoStyle.surface,
            borderRadius: BorderRadius.circular(m.px(14)),
            border: Border.all(
              color: selected
                  ? LobbyProtoStyle.primary
                  : LobbyProtoStyle.primaryA(.18),
              width: 1.5,
            ),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: MosiText(
              domain,
              maxLines: 1,
              style: LobbyProtoStyle.text(
                m.px(14),
                weight: FontWeight.w700,
                color: selected
                    ? LobbyProtoStyle.primaryDeep
                    : LobbyProtoStyle.textBody,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 눈 버튼으로 가렸다 보일 수 있는 비밀번호 입력칸입니다.
class AuthPasswordField extends StatefulWidget {
  const AuthPasswordField({
    super.key,
    this.fieldKey,
    this.visibilityKey,
    required this.label,
    required this.controller,
    this.enabled = true,
    this.invalid = false,
    this.isNew = false,
    this.textInputAction = TextInputAction.done,
    this.onSubmitted,
  });

  final Key? fieldKey;
  final Key? visibilityKey;
  final String label;
  final TextEditingController controller;
  final bool enabled;
  final bool invalid;

  /// 새로 정하는 비밀번호인지입니다. 기기의 비밀번호 제안에 씁니다.
  final bool isNew;
  final TextInputAction textInputAction;
  final VoidCallback? onSubmitted;

  @override
  State<AuthPasswordField> createState() => _AuthPasswordFieldState();
}

class _AuthPasswordFieldState extends State<AuthPasswordField> {
  bool _hidden = true;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    final onSubmitted = widget.onSubmitted;
    return MosiLabeledField(
      label: widget.label,
      child: TextField(
        key: widget.fieldKey,
        controller: widget.controller,
        enabled: widget.enabled,
        obscureText: _hidden,
        textInputAction: widget.textInputAction,
        autofillHints: <String>[
          widget.isNew ? AutofillHints.newPassword : AutofillHints.password,
        ],
        onSubmitted: onSubmitted == null ? null : (_) => onSubmitted(),
        style: platformFieldTextStyle(context, scale: m.scale),
        decoration: platformInputDecoration(
          context,
          hintText: widget.label,
          scale: m.scale,
          invalid: widget.invalid,
          suffix: Padding(
            padding: EdgeInsets.only(right: m.px(6)),
            child: IconButton(
              key: widget.visibilityKey,
              tooltip: _hidden ? AuthText.showPassword : AuthText.hidePassword,
              onPressed: widget.enabled
                  ? () => setState(() => _hidden = !_hidden)
                  : null,
              icon: Icon(
                _hidden
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                size: m.px(22),
                color: LobbyProtoStyle.textMuted,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 비밀번호 조건 넷입니다. 채운 조건은 초록으로 켜집니다.
class AuthPasswordRules extends StatelessWidget {
  const AuthPasswordRules({super.key, required this.password});

  final String password;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    final met = <bool>[
      PasswordPolicy.hasMinimumLength(password),
      PasswordPolicy.hasLetter(password),
      PasswordPolicy.hasNumber(password),
      PasswordPolicy.hasSpecialCharacter(password),
    ];
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: AuthText.rules,
      child: Wrap(
        spacing: m.px(14),
        runSpacing: m.px(6),
        children: <Widget>[
          for (final (index, rule) in AuthText.passwordRules.indexed)
            _Rule(rule, met: met[index]),
        ],
      ),
    );
  }
}

class _Rule extends StatelessWidget {
  const _Rule(this.label, {required this.met});

  final String label;
  final bool met;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    return Semantics(
      label: '$label, ${met ? AuthText.ruleMet : AuthText.ruleUnmet}',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: m.px(16),
            height: m.px(16),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: met ? LobbyProtoStyle.successText : null,
              border: Border.all(
                color: met
                    ? LobbyProtoStyle.successText
                    : LobbyProtoStyle.inkA(.34),
                width: 1.5,
              ),
            ),
            child: met
                ? Icon(
                    Icons.check_rounded,
                    size: m.px(11),
                    color: LobbyProtoStyle.surface,
                  )
                : null,
          ),
          SizedBox(width: m.px(5)),
          MosiText(
            label,
            style: LobbyProtoStyle.text(
              m.px(14),
              weight: FontWeight.w700,
              color: met
                  ? LobbyProtoStyle.successText
                  : LobbyProtoStyle.textMuted,
              locale: Localizations.maybeLocaleOf(context),
            ),
          ),
        ],
      ),
    );
  }
}

//=======================안내==============================
enum MosiNoticeTone { error, success, info }

/// 입력 아래의 안내입니다. 오류는 빨간 한 줄, 나머지는 옅은 판입니다.
class MosiNotice extends StatelessWidget {
  const MosiNotice({
    super.key,
    required this.message,
    this.tone = MosiNoticeTone.error,
  });

  final String message;
  final MosiNoticeTone tone;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    final error = tone == MosiNoticeTone.error;
    final (color, background, icon) = switch (tone) {
      MosiNoticeTone.error => (
        LobbyProtoStyle.fresh,
        null,
        Icons.error_outline_rounded,
      ),
      MosiNoticeTone.success => (
        LobbyProtoStyle.successText,
        LobbyProtoStyle.successSoft,
        Icons.check_circle_outline_rounded,
      ),
      MosiNoticeTone.info => (
        LobbyProtoStyle.primaryDeep,
        LobbyProtoStyle.primaryA(.06),
        Icons.info_outline_rounded,
      ),
    };
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: error
            ? EdgeInsets.zero
            : m.insets(left: 14, top: 12, right: 14, bottom: 12),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(m.px(16)),
        ),
        child: Row(
          children: <Widget>[
            Icon(icon, size: m.px(error ? 17 : 20), color: color),
            SizedBox(width: m.px(error ? 6 : 10)),
            Expanded(
              child: MosiText(
                message,
                style: LobbyProtoStyle.text(
                  m.px(14),
                  weight: FontWeight.w700,
                  height: 1.43,
                  color: color,
                  locale: Localizations.maybeLocaleOf(context),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 답을 기다리는 동안의 연보라 줄입니다.
class AuthWaitingStrip extends StatelessWidget {
  const AuthWaitingStrip(this.label, {super.key});

  final String label;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    return Semantics(
      liveRegion: true,
      child: Container(
        constraints: BoxConstraints(minHeight: m.px(44)),
        padding: m.insets(left: 14, top: 8, right: 14, bottom: 8),
        decoration: BoxDecoration(
          color: LobbyProtoStyle.primarySoft,
          borderRadius: BorderRadius.circular(m.px(16)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            const PhoneLoadingDots(size: 7),
            SizedBox(width: m.px(10)),
            Flexible(
              child: MosiText(
                label,
                style: LobbyProtoStyle.text(
                  m.px(15),
                  weight: FontWeight.w700,
                  color: LobbyProtoStyle.primaryDeep,
                  locale: Localizations.maybeLocaleOf(context),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 메일을 보낸 뒤의 그림·제목·설명·받는 주소입니다.
class AuthMailSent extends StatelessWidget {
  const AuthMailSent({
    super.key,
    required this.title,
    required this.body,
    required this.email,
    this.emailKey,
  });

  final String title;
  final String body;
  final String email;
  final Key? emailKey;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    return Column(
      children: <Widget>[
        SizedBox(height: m.px(22)),
        ExcludeSemantics(
          child: CustomPaint(
            size: Size(m.px(104), m.px(84)),
            painter: _MailPainter(
              envelope: LobbyProtoStyle.primary,
              line: LobbyProtoStyle.surface,
              badge: MosiColors.sun,
              check: LobbyProtoStyle.ink,
            ),
          ),
        ),
        SizedBox(height: m.px(18)),
        MosiText(
          title,
          textAlign: TextAlign.center,
          style: LobbyProtoStyle.text(
            m.px(22),
            weight: FontWeight.w900,
            height: 1.36,
            letterSpacing: m.px(-.5),
            locale: Localizations.maybeLocaleOf(context),
          ),
        ),
        SizedBox(height: m.px(6)),
        AuthBody(body, textAlign: TextAlign.center),
        if (email.isNotEmpty) ...<Widget>[
          SizedBox(height: m.px(14)),
          AuthPill(email, key: emailKey, color: LobbyProtoStyle.ink),
        ],
      ],
    );
  }
}

/// 104×84 시안의 편지 봉투입니다.
class _MailPainter extends CustomPainter {
  const _MailPainter({
    required this.envelope,
    required this.line,
    required this.badge,
    required this.check,
  });

  final Color envelope;
  final Color line;
  final Color badge;
  final Color check;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 104);
    Paint stroke(Color color, double width) => Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(8, 16, 82, 58),
        const Radius.circular(14),
      ),
      Paint()..color = envelope,
    );
    canvas.drawPath(
      Path()
        ..moveTo(10, 26)
        ..lineTo(43, 51)
        ..quadraticBezierTo(49, 55.5, 55, 51)
        ..lineTo(88, 26),
      stroke(line, 4),
    );
    const center = Offset(87, 19);
    canvas.drawCircle(center, 17, Paint()..color = line);
    canvas.drawCircle(center, 13, Paint()..color = badge);
    canvas.drawPath(
      Path()
        ..moveTo(81, 19.5)
        ..lineTo(85.5, 24)
        ..lineTo(93.5, 15),
      stroke(check, 3.4),
    );
  }

  @override
  bool shouldRepaint(_MailPainter oldDelegate) =>
      oldDelegate.envelope != envelope ||
      oldDelegate.line != line ||
      oldDelegate.badge != badge ||
      oldDelegate.check != check;
}

//=======================버튼==============================
/// 테두리 없는 글자 버튼입니다. [filled]면 연보라 바탕을 깝니다.
class AuthTextButton extends StatelessWidget {
  const AuthTextButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.filled = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    final color = onPressed == null
        ? LobbyProtoStyle.textMuted
        : filled
        ? LobbyProtoStyle.primaryDeep
        : LobbyProtoStyle.textBody;
    return MosiPressable(
      onPressed: onPressed,
      builder: (context, pressed) => Container(
        width: double.infinity,
        constraints: BoxConstraints(minHeight: m.px(48)),
        alignment: Alignment.center,
        padding: m.insets(left: 8, right: 8),
        decoration: BoxDecoration(
          color: filled || pressed ? LobbyProtoStyle.primaryA(.08) : null,
          borderRadius: BorderRadius.circular(m.px(16)),
        ),
        child: MosiText(
          label,
          textAlign: TextAlign.center,
          style: LobbyProtoStyle.text(
            m.px(15),
            weight: FontWeight.w700,
            color: color,
            locale: Localizations.maybeLocaleOf(context),
          ),
        ),
      ),
    );
  }
}

/// 메일 다시 보내기 버튼입니다. [sentCount]가 늘 때마다 30초를 셉니다.
class AuthResendButton extends StatefulWidget {
  const AuthResendButton({
    super.key,
    required this.sentCount,
    required this.onPressed,
  });

  /// 지금까지 보낸 횟수입니다. 0이면(아직 못 보냈으면) 기다리지 않습니다.
  final int sentCount;
  final VoidCallback? onPressed;

  static const int cooldownSeconds = 30;

  @override
  State<AuthResendButton> createState() => _AuthResendButtonState();
}

class _AuthResendButtonState extends State<AuthResendButton> {
  Timer? _timer;
  int _left = 0;

  @override
  void initState() {
    super.initState();
    if (widget.sentCount > 0) _start();
  }

  @override
  void didUpdateWidget(AuthResendButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.sentCount > oldWidget.sentCount) _start();
  }

  void _start() {
    _timer?.cancel();
    _left = AuthResendButton.cooldownSeconds;
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() => _left--);
      if (_left <= 0) timer.cancel();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AuthTextButton(
    label: _left > 0 ? AuthText.resendIn(_left) : AuthText.resend,
    onPressed: _left > 0 ? null : widget.onPressed,
  );
}

/// 회원가입·프로필 설정을 멈출지 묻습니다. 멈추면 true입니다.
Future<bool?> showMosiLeaveDialog(
  BuildContext context, {
  required String title,
  required String message,
}) => showLobbyModal<bool>(
  context: context,
  builder: (dialogContext) => LobbyModalCard(
    semanticLabel: title,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        LobbyModalHeading(title: title, message: message),
        LobbyModalActions(
          primaryLabel: '계속하기'.localized,
          onPrimary: () => Navigator.of(dialogContext).pop(false),
          secondaryLabel: '중단하기'.localized,
          onSecondary: () => Navigator.of(dialogContext).pop(true),
        ),
      ],
    ),
  ),
);
