import 'dart:async';

import 'package:game_kit/sound/sound_effects.dart';
import 'package:game_kit/sound/app_sounds.dart';
import 'package:game_kit/mosi_ui/mosi_alert.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:game_kit/firebase/firebase_backend.dart';
import 'package:game_kit/mosi_ui/mosi_pressable.dart';
import 'package:game_kit/mosi_ui/mosi_text.dart';
import 'package:project00/platform/analytics/analytics_consent.dart';
import 'package:project00/platform/auth/services/auth_service.dart';
import 'package:project00/platform/home/collection/lobby_birthday.dart';
import 'package:project00/platform/home/newgui/common/lobby_welcome_strings.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_birthday_field.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_guide_view.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_lobby_steps.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_stage_parts.dart';
import 'package:project00/platform/home/newgui/common/lobby_models.dart';
import 'package:project00/platform/localization/locale_settings.dart';
import 'package:project00/platform/theme/lobby_phone_tokens.dart';
import 'package:project00/platform/home/newgui/common/lobby_canvas.dart';
import 'package:project00/platform/home/newgui/common/lobby_privacy_section.dart';
import 'package:project00/platform/home/newgui/common/lobby_strings.dart';
import 'package:project00/platform/home/room/services/player_room_session_store.dart';
import 'package:project00/platform/notifications/push_notification_host.dart';
import 'package:project00/platform/profile/providers/profile_update_controller.dart';
import 'package:project00/platform/theme/lobby_prototype_style.dart';

enum _Provider { google, apple, email }

/// 그 줄을 펼쳐 확인을 묻는 일입니다.
enum _Ask { logout, withdraw }

/// 언어, 계정 연동, 생일, 개인정보를 한곳에 모은 설정입니다. 이름과 캐릭터는 로비에서
/// 내 캐릭터를 눌러 바꿉니다.
///
/// 연결·로그아웃·탈퇴는 기존 서비스(FirebaseAuthService, MosigameAnalytics)를
/// 그대로 씁니다. 확인은 창을 띄우지 않고 그 줄을 펼쳐 묻습니다.
class PhoneSettingsPane extends StatefulWidget {
  const PhoneSettingsPane({
    super.key,
    this.authService,
    this.readUser,
    this.languages = LobbyLanguageOption.all,
    this.languageCode,
    this.onLanguage,
    this.birthday,
    this.onSaveBirthday,
    this.consentStore,
    this.tracker,
  });

  final FirebaseAuthService? authService;

  /// 테스트·Preview에서 로그인 사용자를 바꿔 끼울 때 씁니다.
  final User? Function()? readUser;
  final List<LobbyLanguageOption> languages;
  final String? languageCode;
  final ValueChanged<LobbyLanguageOption>? onLanguage;

  /// 서버에 저장된 생일입니다. [onSaveBirthday]가 없으면 생일 칸을 숨깁니다.
  final LobbyBirthday? birthday;
  final Future<LobbyBirthdaySave> Function(LobbyBirthday? birthday)?
  onSaveBirthday;
  final AnalyticsConsentStore? consentStore;
  final MosigameAnalytics? tracker;

  @override
  State<PhoneSettingsPane> createState() => _PhoneSettingsPaneState();
}

class _PhoneSettingsPaneState extends State<PhoneSettingsPane> {
  late final FirebaseAuthService _auth =
      widget.authService ?? FirebaseAuthService();
  final ProfileUpdateController _updates = ProfileUpdateController.instance;
  final TextEditingController _email = TextEditingController();
  final TextEditingController _password = TextEditingController();

  late LobbyBirthday? _savedBirthday = widget.birthday;
  late LobbyBirthday? _birthday = widget.birthday;
  bool _savingBirthday = false;
  _Provider? _linking;
  bool _emailOpen = false;
  String? _linkError;

  /// 펼쳐서 확인을 묻는 줄과, 그 일을 하는 중인지입니다.
  _Ask? _asking;
  bool _working = false;

  User? get _user {
    if (widget.readUser != null) return widget.readUser!();
    try {
      return FirebaseBackend.auth.currentUser;
    } on Object {
      return null;
    }
  }

  bool get _isGuest => _user?.isAnonymous ?? true;

  bool get _appleAvailable =>
      kIsWeb ||
      defaultTargetPlatform == TargetPlatform.iOS ||
      defaultTargetPlatform == TargetPlatform.macOS;

  _Provider? get _linkedProvider {
    for (final info in _user?.providerData ?? const <UserInfo>[]) {
      switch (info.providerId) {
        case 'google.com':
          return _Provider.google;
        case 'apple.com':
          return _Provider.apple;
        case 'password':
          return _Provider.email;
      }
    }
    return null;
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _say(String message, MosiAlertKind kind) =>
      MosiAlert.show(context, message, kind: kind);

  /// 생일은 1년에 한 번만 바꿀 수 있어, 고르는 즉시가 아니라 버튼을 눌러 저장합니다.
  Future<void> _saveBirthday() async {
    final save = widget.onSaveBirthday, birthday = _birthday;
    if (save == null || _savingBirthday || birthday == _savedBirthday) return;
    setState(() => _savingBirthday = true);
    final result = await save(birthday);
    if (!mounted) return;
    setState(() {
      _savingBirthday = false;
      switch (result) {
        case LobbyBirthdaySave.done:
          _savedBirthday = birthday;
        case LobbyBirthdaySave.locked:
          _birthday = _savedBirthday;
        case LobbyBirthdaySave.failed:
          break;
      }
    });
    final (message, kind) = switch (result) {
      LobbyBirthdaySave.done => (LobbyBirthdayText.saved, MosiAlertKind.done),
      LobbyBirthdaySave.locked => (
        LobbyBirthdayText.locked,
        MosiAlertKind.news,
      ),
      LobbyBirthdaySave.failed => (
        LobbyBirthdayText.failed,
        MosiAlertKind.failed,
      ),
    };
    _say(message, kind);
  }

  Future<void> _link(_Provider provider) async {
    if (_linking != null || !_isGuest) return;
    if (provider == _Provider.email && !_emailOpen) {
      setState(() {
        _emailOpen = true;
        _linkError = null;
      });
      return;
    }
    if (provider == _Provider.email) {
      if (!_email.text.trim().contains('@')) {
        setState(() => _linkError = PhoneAccountText.emailInvalid);
        return;
      }
      if (_password.text.length < 8) {
        setState(() => _linkError = PhoneAccountText.passwordShort);
        return;
      }
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _linking = provider;
      _linkError = null;
    });
    try {
      switch (provider) {
        case _Provider.google:
          await _auth.linkGuestWithGoogle();
        case _Provider.apple:
          await _auth.linkGuestWithApple();
        case _Provider.email:
          await _auth.linkGuestWithEmail(
            email: _email.text.trim(),
            password: _password.text,
          );
      }
      // 연결은 끝났으므로 새로 읽지 못해도 실패로 보지 않습니다.
      try {
        await _user?.reload();
      } on Object catch (error) {
        debugPrint('연결한 계정을 새로 읽지 못했습니다: $error');
      }
      if (mounted) {
        SoundEffects.play(context, AppSounds.select);
        setState(() => _emailOpen = false);
      }
    } on AuthServiceException catch (error) {
      if (!mounted) return;
      setState(
        () => _linkError = error.code == 'canceled' ? null : error.message,
      );
    } on Object catch (error) {
      debugPrint('계정을 연결하지 못했습니다: $error');
      if (mounted) setState(() => _linkError = PhoneAccountText.linkFailed);
    } finally {
      // 어떤 까닭으로 끝나도 버튼이 멈춘 채 남지 않게 합니다.
      if (mounted) setState(() => _linking = null);
    }
  }

  void _ask(_Ask ask) {
    if (_working) return;
    setState(() => _asking = _asking == ask ? null : ask);
  }

  Future<void> _confirm() async {
    final ask = _asking;
    if (_working || ask == null) return;
    setState(() => _working = true);
    final navigator = Navigator.of(context);
    String? failure;
    try {
      switch (ask) {
        case _Ask.logout:
          await PushDeviceRegistration.unregisterBeforeSignOut();
          await FirebaseBackend.auth.signOut();
        case _Ask.withdraw:
          await _auth.deleteAccount();
          await PlayerRoomSessionStore.instance.clear();
      }
      _updates.clear();
      if (navigator.mounted) navigator.popUntil((route) => route.isFirst);
    } on FirebaseAuthException catch (error) {
      debugPrint('로그아웃하지 못했습니다: ${error.code}');
      failure = PhoneAccountText.logoutFailed;
    } on AuthServiceException catch (error) {
      failure = error.message;
    }
    if (!mounted) return;
    setState(() {
      _working = false;
      if (failure == null) _asking = null;
    });
    if (failure != null) _say(failure, MosiAlertKind.failed);
  }

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    final linked = !_isGuest || _linkedProvider != null;
    final sections = <Widget>[
      _languageSection(m),
      _accountSection(m, linked),
      if (widget.onSaveBirthday != null) _birthdaySection(m),
      _card(
        m,
        LobbyPrivacySection(
          store: widget.consentStore,
          tracker: widget.tracker,
          statsKey: const ValueKey('phone-settings-stats'),
          policyKey: const ValueKey('phone-settings-policy'),
          plain: true,
        ),
      ),
      _card(
        m,
        _linkRow(
          m,
          key: const ValueKey('phone-settings-guide'),
          label: PhoneGuideText.open,
          onTap: () => unawaited(showPhoneGuide(context)),
        ),
      ),
      if (linked)
        _askSection(
          m,
          ask: _Ask.logout,
          key: const ValueKey('phone-settings-logout'),
          title: PhoneAccountText.logout,
          message: PhoneAccountText.logoutMessage,
          confirm: PhoneAccountText.logout,
        ),
      _askSection(
        m,
        ask: _Ask.withdraw,
        key: const ValueKey('phone-settings-withdraw'),
        title: PhoneAccountText.withdraw,
        message: PhoneAccountText.withdrawMessage,
        confirm: PhoneAccountText.withdrawConfirm,
        danger: true,
      ),
    ];
    return Column(
      key: const ValueKey('phone-settings'),
      children: <Widget>[
        for (final (i, section) in sections.indexed)
          Padding(
            padding: EdgeInsets.only(bottom: m.px(12)),
            child: PhoneRise(index: i, child: section),
          ),
      ],
    );
  }

  TextStyle _text(
    LobbyMetrics m,
    double size, {
    FontWeight weight = FontWeight.w500,
    Color? color,
    double? height,
  }) => LobbyProtoStyle.text(
    m.px(size),
    weight: weight,
    color: color,
    height: height,
    locale: Localizations.maybeLocaleOf(context),
  );

  Widget _card(LobbyMetrics m, Widget child) => Container(
    width: double.infinity,
    padding: m.insets(left: 20, top: 16, right: 18, bottom: 16),
    decoration: BoxDecoration(
      color: PhoneLobbySpec.card,
      borderRadius: BorderRadius.circular(m.px(PhoneLobbySpec.cardRadius)),
    ),
    child: child,
  );

  Widget _title(LobbyMetrics m, String label, {Color? color}) => MosiText(
    label,
    style: _text(m, 19, weight: FontWeight.w900, color: color),
  );

  Widget _note(LobbyMetrics m, String text) => Padding(
    padding: EdgeInsets.only(top: m.px(2)),
    child: MosiText(
      text,
      style: _text(m, 15, color: LobbyProtoStyle.textBody, height: 1.45),
    ),
  );

  Widget _linkRow(
    LobbyMetrics m, {
    required Key key,
    required String label,
    required VoidCallback onTap,
  }) => MosiPressable(
    key: key,
    onPressed: onTap,
    semanticLabel: label,
    builder: (context, pressed) => Row(
      children: <Widget>[
        Expanded(child: _title(m, label)),
        Icon(
          Icons.chevron_right_rounded,
          size: m.px(24),
          color: LobbyProtoStyle.textBody,
        ),
      ],
    ),
  );

  Widget _languageSection(LobbyMetrics m) => _card(
    m,
    Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _title(m, PhoneLobbyText.lang),
        SizedBox(height: m.px(12)),
        Row(
          children: <Widget>[
            for (final (i, option) in widget.languages.indexed) ...<Widget>[
              if (i > 0) SizedBox(width: m.px(6)),
              Expanded(
                child: _languageChoice(
                  m,
                  option,
                  option.code == (widget.languageCode ?? _currentLanguage),
                ),
              ),
            ],
          ],
        ),
      ],
    ),
  );

  static String get _currentLanguage => LobbyLanguageOption.current.code;

  /// 좁은 칸에 맞춘 이름입니다. 중국어 둘은 앞의 두 글자만 씁니다.
  static String _languageName(LobbyLanguageOption option) =>
      switch (option.language) {
        AppLanguage.simplifiedChinese => '简体',
        AppLanguage.traditionalChinese => '繁體',
        _ => option.label,
      };

  Widget _languageChoice(
    LobbyMetrics m,
    LobbyLanguageOption option,
    bool selected,
  ) => Semantics(
    selected: selected,
    child: PhonePill(
      key: ValueKey<String>('phone-settings-language-${option.code}'),
      label: _languageName(option),
      semanticLabel: option.label,
      onPressed: widget.onLanguage == null
          ? null
          : () {
              if (!selected) widget.onLanguage!(option);
            },
      height: 48,
      radius: 18,
      fontSize: PhoneLobbySpec.buttonTextSmall,
      padding: 6,
      background: selected ? null : LobbyProtoStyle.surface,
      foreground: selected ? null : LobbyProtoStyle.ink,
    ),
  );

  Widget _accountSection(LobbyMetrics m, bool linked) {
    final provider = _linkedProvider;
    return _card(
      m,
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          _title(m, PhoneAccountText.link),
          _note(
            m,
            linked
                ? '${PhoneAccountText.linkedTo(_providerName(provider))}. '
                      '${PhoneAccountText.linkedSub}'
                : '${PhoneAccountText.guestNow} ${PhoneAccountText.guestSub}',
          ),
          if (!linked) ...<Widget>[
            SizedBox(height: m.px(12)),
            Row(
              children: <Widget>[
                for (final (i, item) in <_Provider>[
                  _Provider.google,
                  if (_appleAvailable) _Provider.apple,
                  _Provider.email,
                ].indexed) ...<Widget>[
                  if (i > 0) SizedBox(width: m.px(6)),
                  Expanded(child: _providerChoice(m, item)),
                ],
              ],
            ),
            if (_emailOpen) _emailForm(m),
            if (_linkError case final error?)
              Padding(
                padding: EdgeInsets.only(top: m.px(8)),
                child: Semantics(
                  liveRegion: true,
                  child: MosiText(
                    error,
                    style: _text(
                      m,
                      15,
                      weight: FontWeight.w700,
                      color: LobbyProtoStyle.fresh,
                    ),
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _providerChoice(LobbyMetrics m, _Provider provider) {
    final name = _providerName(provider);
    final open = provider == _Provider.email && _emailOpen;
    final color = open ? LobbyProtoStyle.surface : LobbyProtoStyle.ink;
    return MosiPressable(
      key: ValueKey<String>('phone-settings-link-${provider.name}'),
      onPressed: _linking == null
          ? () => unawaited(_pickProvider(provider))
          : null,
      semanticLabel: '$name ${PhoneAccountText.connect}',
      haptic: true,
      builder: (context, pressed) => Container(
        height: m.px(66),
        padding: EdgeInsets.symmetric(horizontal: m.px(4)),
        decoration: BoxDecoration(
          color: open ? LobbyProtoStyle.primary : LobbyProtoStyle.surface,
          borderRadius: BorderRadius.circular(m.px(20)),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: _linking == provider
              ? LobbyBusyMark(size: 22, color: color)
              : Column(
                  children: <Widget>[
                    MosiText(
                      name,
                      style: _text(
                        m,
                        17,
                        weight: FontWeight.w700,
                        color: color,
                      ),
                    ),
                    MosiText(
                      PhoneAccountText.connect,
                      style: _text(m, 14, color: color),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  /// 이메일은 한 번 누르면 칸을 펼치고, 다시 누르면 접습니다.
  Future<void> _pickProvider(_Provider provider) async {
    if (provider == _Provider.email && _emailOpen) {
      setState(() {
        _emailOpen = false;
        _linkError = null;
      });
      return;
    }
    await _link(provider);
  }

  InputDecoration _fieldDecoration(LobbyMetrics m, String hint) {
    OutlineInputBorder border(Color color) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(m.px(18)),
      borderSide: BorderSide(color: color, width: 2),
    );
    return InputDecoration(
      counterText: '',
      isDense: true,
      filled: true,
      fillColor: LobbyProtoStyle.surface,
      hintText: hint,
      contentPadding: EdgeInsets.symmetric(
        horizontal: m.px(18),
        vertical: m.px(14),
      ),
      enabledBorder: border(LobbyProtoStyle.primaryA(0)),
      focusedBorder: border(LobbyProtoStyle.primary),
    );
  }

  /// 누르면 그 자리에서 펼쳐져 정말 할지 묻는 줄입니다.
  Widget _askSection(
    LobbyMetrics m, {
    required _Ask ask,
    required Key key,
    required String title,
    required String message,
    required String confirm,
    bool danger = false,
  }) {
    final open = _asking == ask;
    return _card(
      m,
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          MosiPressable(
            key: key,
            onPressed: () => _ask(ask),
            semanticLabel: title,
            builder: (context, pressed) => Semantics(
              expanded: open,
              child: Align(
                alignment: Alignment.centerLeft,
                child: _title(
                  m,
                  title,
                  color: danger ? LobbyProtoStyle.fresh : null,
                ),
              ),
            ),
          ),
          if (open) ...<Widget>[
            _note(m, message),
            SizedBox(height: m.px(14)),
            if (_working)
              PhonePrimaryButton(
                key: const ValueKey('phone-settings-working'),
                label: danger
                    ? PhoneAccountText.withdrawing
                    : PhoneLobbyText.enterPreparing,
                height: 52,
                fontSize: PhoneLobbySpec.buttonTextMedium,
                busy: true,
                onPressed: null,
              )
            else
              Row(
                children: <Widget>[
                  Expanded(
                    child: PhonePill(
                      key: const ValueKey('phone-settings-cancel'),
                      label: PhoneAccountText.cancel,
                      onPressed: () => _ask(ask),
                      height: 52,
                      radius: 20,
                      fontSize: PhoneLobbySpec.buttonTextMedium,
                      background: LobbyProtoStyle.surface,
                      foreground: LobbyProtoStyle.ink,
                    ),
                  ),
                  SizedBox(width: m.px(8)),
                  Expanded(
                    child: PhonePill(
                      key: const ValueKey('phone-settings-confirm'),
                      label: confirm,
                      onPressed: () => unawaited(_confirm()),
                      height: 52,
                      radius: 20,
                      fontSize: PhoneLobbySpec.buttonTextMedium,
                      background: danger
                          ? LobbyProtoStyle.fresh
                          : LobbyProtoStyle.ink,
                    ),
                  ),
                ],
              ),
          ],
        ],
      ),
    );
  }

  Widget _emailForm(LobbyMetrics m) {
    final style = _text(m, 17, weight: FontWeight.w700);
    return Padding(
      padding: EdgeInsets.only(top: m.px(8)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          TextField(
            key: const ValueKey('phone-settings-email'),
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const <String>[AutofillHints.email],
            style: style,
            decoration: _fieldDecoration(m, PhoneAccountText.email),
          ),
          SizedBox(height: m.px(8)),
          TextField(
            key: const ValueKey('phone-settings-password'),
            controller: _password,
            obscureText: true,
            autofillHints: const <String>[AutofillHints.newPassword],
            style: style,
            decoration: _fieldDecoration(m, PhoneAccountText.password),
          ),
          SizedBox(height: m.px(8)),
          PhonePrimaryButton(
            key: const ValueKey('phone-settings-email-submit'),
            label: PhoneAccountText.connect,
            busy: _linking == _Provider.email,
            onPressed: () => unawaited(_link(_Provider.email)),
            height: 52,
            radius: 20,
          ),
        ],
      ),
    );
  }

  Widget _birthdaySection(LobbyMetrics m) => _card(
    m,
    Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: <Widget>[
            _title(m, LobbyBirthdayText.label),
            SizedBox(width: m.px(6)),
            MosiText(
              LobbyBirthdayText.optional,
              style: _text(
                m,
                14,
                weight: FontWeight.w700,
                color: LobbyProtoStyle.textBody,
              ),
            ),
          ],
        ),
        _note(m, LobbyBirthdayText.hint),
        SizedBox(height: m.px(12)),
        PhoneBirthdayInput(
          value: _savedBirthday,
          enabled: !_savingBirthday,
          onChanged: (value) => setState(() => _birthday = value),
        ),
        if (_birthday != _savedBirthday) ...<Widget>[
          SizedBox(height: m.px(10)),
          PhonePrimaryButton(
            key: const ValueKey('phone-birthday-save'),
            label: LobbyBirthdayText.save,
            height: 52,
            radius: 20,
            busy: _savingBirthday,
            onPressed: () => unawaited(_saveBirthday()),
          ),
        ],
      ],
    ),
  );

  static String _providerName(_Provider? provider) => switch (provider) {
    _Provider.google => 'Google',
    _Provider.apple => 'Apple',
    _Provider.email || null => PhoneAccountText.email,
  };
}
