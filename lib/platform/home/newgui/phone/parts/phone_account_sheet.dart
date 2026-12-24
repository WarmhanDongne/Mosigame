import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:game_kit/core/constants/room_character.dart';
import 'package:game_kit/firebase/firebase_backend.dart';
import 'package:game_kit/mosi_ui/mosi_pressable.dart';
import 'package:project00/platform/analytics/analytics_consent.dart';
import 'package:project00/platform/analytics/widgets/analytics_consent_ui.dart';
import 'package:project00/platform/auth/models/nickname_policy.dart';
import 'package:project00/platform/auth/services/auth_service.dart';
import 'package:project00/platform/home/newgui/common/lobby_canvas.dart';
import 'package:project00/platform/home/newgui/common/lobby_controls.dart';
import 'package:project00/platform/home/newgui/common/lobby_modal.dart';
import 'package:project00/platform/home/newgui/common/lobby_strings.dart';
import 'package:project00/platform/home/room/services/player_room_session_store.dart';
import 'package:project00/platform/notifications/push_notification_host.dart';
import 'package:project00/platform/profile/providers/profile_update_controller.dart';
import 'package:project00/platform/theme/lobby_modal_tokens.dart';
import 'package:project00/platform/theme/lobby_prototype_style.dart';
import 'package:project00/platform/widgets/platform_confirm_dialog.dart';

/// 휴대폰 '내 정보' 시트를 아래에서 올립니다(시안 '내 정보').
///
/// 프로필을 이미 정한 사람이 오른쪽 위 얼굴을 누르면 엽니다. 처음 들어온
/// 사람은 이 시트 대신 두 단계 프로필 설정 창을 봅니다.
Future<void> showPhoneAccountSheet(
  BuildContext context, {
  FirebaseAuthService? authService,
  List<RoomCharacter> characters = roomCharacters,
}) {
  return showLobbySheet<void>(
    context: context,
    builder: (_) =>
        PhoneAccountSheet(authService: authService, characters: characters),
  );
}

enum _Provider { google, apple, email }

/// 닉네임·캐릭터를 한 화면에서 바꾸고, 계정 연동·익명 통계·탈퇴를 고릅니다.
///
/// 저장·연결·탈퇴는 기존 서비스(FirebaseAuthService,
/// ProfileUpdateController, MosigameAnalytics)를 그대로 씁니다.
class PhoneAccountSheet extends StatefulWidget {
  const PhoneAccountSheet({
    super.key,
    this.authService,
    this.readUser,
    this.characters = roomCharacters,
    this.consentStore,
    this.tracker,
  });

  final FirebaseAuthService? authService;

  /// 테스트·Preview에서 로그인 사용자를 바꿔 끼울 때 씁니다.
  final User? Function()? readUser;
  final List<RoomCharacter> characters;
  final AnalyticsConsentStore? consentStore;
  final MosigameAnalytics? tracker;

  @override
  State<PhoneAccountSheet> createState() => _PhoneAccountSheetState();
}

class _PhoneAccountSheetState extends State<PhoneAccountSheet> {
  late final FirebaseAuthService _auth =
      widget.authService ?? FirebaseAuthService();
  late final MosigameAnalytics _tracker =
      widget.tracker ?? MosigameAnalytics.instance;
  final ProfileUpdateController _updates = ProfileUpdateController.instance;
  final TextEditingController _nickname = TextEditingController();
  final TextEditingController _email = TextEditingController();
  final TextEditingController _password = TextEditingController();

  String _savedNickname = '';
  String _savedCharacter = '';
  String _character = '';
  bool _touched = false;
  bool _saving = false;
  bool _showSaved = false;
  Timer? _savedTimer;
  _Provider? _linking;
  bool _emailOpen = false;
  String? _linkError;

  bool _statsOn = true;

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
  void initState() {
    super.initState();
    final uid = _user?.uid;
    _savedNickname = _updates.pendingFor(uid)?.nickname ?? _profileName(_user);
    _savedCharacter = _updates.characterIdFor(uid);
    _character = _savedCharacter;
    _nickname.text = _savedNickname;
    unawaited(_loadCharacter(uid));
    unawaited(_loadConsent());
  }

  /// 로비에서 캐릭터를 읽지 못했으면 다시 읽습니다. 그 사이 사용자가 직접 고른
  /// 캐릭터는 바꾸지 않습니다.
  Future<void> _loadCharacter(String? uid) async {
    await _updates.ensureLoaded(uid);
    final loaded = _updates.characterIdFor(uid);
    if (!mounted || _saving || loaded == _savedCharacter) return;
    setState(() {
      if (_character == _savedCharacter) _character = loaded;
      _savedCharacter = loaded;
    });
  }

  Future<void> _loadConsent() async {
    final consent = await (widget.consentStore ?? const AnalyticsConsentStore())
        .read();
    if (mounted) {
      setState(() => _statsOn = consent != AnalyticsConsent.denied);
    }
  }

  @override
  void dispose() {
    _savedTimer?.cancel();
    _nickname.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  String get _draft => _nickname.text.trim();
  bool get _validName => _draft.runes.length >= nicknameMinLength;
  bool get _changed =>
      _draft != _savedNickname || _character != _savedCharacter;

  Future<void> _save() async {
    if (_saving || !_validName || !_changed) return;
    FocusScope.of(context).unfocus();
    final nickname = _draft;
    final character = _character;
    setState(() => _saving = true);
    try {
      await _updates.save(
        PendingProfileUpdate(
          ownerUid: _user?.uid,
          nickname: nickname,
          nicknameChanged: nickname != _savedNickname,
          profileCharacterId: character,
          characterChanged: character != _savedCharacter,
        ),
        service: _auth,
      );
      if (!mounted) return;
      _savedTimer?.cancel();
      setState(() {
        _savedNickname = nickname;
        // 닉네임만 바꿨으면 서버에 있던 캐릭터가 그대로 남아 있습니다.
        _savedCharacter = _updates.characterIdFor(_user?.uid);
        // 저장하는 동안 다른 캐릭터를 골랐으면 그 선택을 남겨 둡니다.
        if (_character == character) _character = _savedCharacter;
        _saving = false;
        _showSaved = true;
      });
      _savedTimer = Timer(const Duration(milliseconds: 1800), () {
        if (mounted) setState(() => _showSaved = false);
      });
    } on Object catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      final message = error is AuthServiceException
          ? error.message
          : PhoneAccountText.saveFailed;
      ScaffoldMessenger.maybeOf(context)
        ?..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message)));
    }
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
      await _user?.reload();
      if (!mounted) return;
      setState(() {
        _linking = null;
        _emailOpen = false;
      });
    } on AuthServiceException catch (error) {
      if (!mounted) return;
      setState(() {
        _linking = null;
        _linkError = error.code == 'canceled' ? null : error.message;
      });
    }
  }

  Future<void> _setStats(bool value) async {
    setState(() => _statsOn = value);
    await _tracker.setConsent(
      value ? AnalyticsConsent.granted : AnalyticsConsent.denied,
    );
  }

  Future<void> _logout() async {
    final navigator = Navigator.of(context);
    await showPlatformConfirmDialog(
      context: context,
      title: PhoneAccountText.logoutQuestion,
      message: PhoneAccountText.logoutMessage,
      cancelLabel: PhoneAccountText.cancel,
      confirmLabel: PhoneAccountText.logout,
      onConfirm: () async {
        try {
          await PushDeviceRegistration.unregisterBeforeSignOut();
          await FirebaseBackend.auth.signOut();
          _updates.clear();
          if (navigator.mounted) navigator.popUntil((route) => route.isFirst);
          return true;
        } on FirebaseAuthException {
          return false;
        }
      },
    );
  }

  Future<void> _withdraw() async {
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.maybeOf(context);
    await showPlatformConfirmDialog(
      context: context,
      badge: LobbyModalBadge.avatar(
        assetPath: roomCharacterById(_savedCharacter).assetPath,
      ),
      title: PhoneAccountText.withdrawQuestion,
      message: PhoneAccountText.withdrawMessage,
      cancelLabel: PhoneAccountText.cancel,
      confirmLabel: PhoneAccountText.withdrawConfirm,
      confirmDanger: true,
      pendingTitle: PhoneAccountText.withdrawing,
      onConfirm: () async {
        try {
          await _auth.deleteAccount();
          await PlayerRoomSessionStore.instance.clear();
          _updates.clear();
          if (navigator.mounted) navigator.popUntil((route) => route.isFirst);
          return true;
        } on AuthServiceException catch (error) {
          messenger
            ?..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(content: Text(error.message)));
          return false;
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return LobbyModalScope(
      builder: (context, m, _) {
        final media = MediaQuery.of(context);
        final height =
            media.size.height - media.padding.top - m.px(LobbySheetSpec.top);
        return Material(
          type: MaterialType.transparency,
          child: Padding(
            padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
            child: Container(
              key: const ValueKey('phone-account-sheet'),
              height: height,
              decoration: BoxDecoration(
                color: LobbyProtoStyle.canvasTint,
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(m.px(LobbySheetSpec.radius)),
                ),
                boxShadow: LobbyProtoStyle.floatShadow(m.scale),
              ),
              child: Stack(
                children: <Widget>[
                  Column(
                    children: <Widget>[
                      _header(m),
                      Expanded(
                        child: ListView(
                          padding: _scaled(m, LobbySheetSpec.bodyPadding),
                          children: <Widget>[
                            _profileSection(m),
                            _gap(m),
                            _accountSection(m),
                            _gap(m),
                            _privacySection(m),
                            _gap(m),
                            Center(child: _withdrawButton(m)),
                          ],
                        ),
                      ),
                    ],
                  ),
                  _savedToast(m),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _gap(LobbyMetrics m) =>
      SizedBox(height: m.px(LobbySheetSpec.sectionGap));

  EdgeInsets _scaled(LobbyMetrics m, EdgeInsets e) => EdgeInsets.fromLTRB(
    m.px(e.left),
    m.px(e.top),
    m.px(e.right),
    m.px(e.bottom),
  );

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

  Widget _header(LobbyMetrics m) {
    return Padding(
      padding: _scaled(m, LobbySheetSpec.headerPadding),
      child: Column(
        children: <Widget>[
          Container(
            width: m.px(LobbySheetSpec.handleWidth),
            height: m.px(LobbySheetSpec.handleHeight),
            decoration: BoxDecoration(
              color: LobbyProtoStyle.inkA(.18),
              borderRadius: BorderRadius.circular(m.px(3)),
            ),
          ),
          SizedBox(height: m.px(10)),
          Row(
            children: <Widget>[
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    PhoneAccountText.title,
                    style: _text(
                      m,
                      LobbySheetSpec.titleSize,
                      weight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
              LobbyCircleButton(
                key: const ValueKey('phone-account-close'),
                diameter: LobbySheetSpec.closeSize,
                icon: Icons.close_rounded,
                semanticLabel: PhoneLobbyText.close,
                onPressed: () => Navigator.of(context).maybePop(),
              ),
            ],
          ),
        ],
      ),
    );
  }

  BoxDecoration _section(LobbyMetrics m) => BoxDecoration(
    color: LobbyProtoStyle.surface,
    borderRadius: BorderRadius.circular(m.px(LobbySheetSpec.sectionRadius)),
    border: Border.all(color: LobbyProtoStyle.border),
  );

  Widget _profileSection(LobbyMetrics m) {
    final short = _touched && !_validName;
    final canSave = _validName && _changed && !_saving;
    final character = roomCharacterById(_character);
    return Container(
      padding: _scaled(m, LobbySheetSpec.sectionPadding),
      decoration: _section(m),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(
                width: m.px(LobbySheetSpec.avatar),
                height: m.px(LobbySheetSpec.avatar),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  image: DecorationImage(
                    image: AssetImage(character.assetPath),
                    fit: BoxFit.cover,
                  ),
                  boxShadow: <BoxShadow>[
                    BoxShadow(
                      color: LobbyProtoStyle.surface,
                      spreadRadius: m.px(4),
                    ),
                    BoxShadow(
                      color: LobbyProtoStyle.primarySoft,
                      spreadRadius: m.px(7),
                    ),
                  ],
                ),
              ),
              SizedBox(width: m.px(16)),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            PhoneLobbyText.pNick,
                            style: _text(
                              m,
                              LobbySheetSpec.labelText,
                              weight: FontWeight.w700,
                              color: LobbyProtoStyle.textBody,
                            ),
                          ),
                        ),
                        Text(
                          '${_draft.runes.length} / $nicknameMaxLength',
                          style: _text(
                            m,
                            LobbySheetSpec.smallText,
                            color: LobbyProtoStyle.textSubtle,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: m.px(6)),
                    SizedBox(
                      height: m.px(LobbySheetSpec.fieldHeight),
                      child: TextField(
                        key: const ValueKey('phone-account-nickname'),
                        controller: _nickname,
                        maxLength: nicknameMaxLength,
                        onChanged: (_) => setState(() => _touched = true),
                        style: _text(
                          m,
                          LobbySheetSpec.fieldText,
                          weight: FontWeight.w700,
                        ),
                        decoration: _fieldDecoration(m, error: short),
                      ),
                    ),
                    SizedBox(height: m.px(6)),
                    Text(
                      short ? PhoneLobbyText.pShort : PhoneLobbyText.pHint,
                      style: _text(
                        m,
                        LobbySheetSpec.smallText,
                        color: short
                            ? LobbyProtoStyle.fresh
                            : LobbyProtoStyle.textSubtle,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: m.px(16)),
          _characterGrid(m),
          SizedBox(height: m.px(16)),
          LobbyPrimaryButton(
            key: const ValueKey('phone-account-save'),
            label: PhoneAccountText.save,
            onPressed: canSave ? () => unawaited(_save()) : null,
            enabled: canSave,
            height: LobbySheetSpec.buttonHeight,
            radius: LobbySheetSpec.buttonRadius,
            fontSize: LobbySheetSpec.buttonFont,
          ),
        ],
      ),
    );
  }

  InputDecoration _fieldDecoration(LobbyMetrics m, {bool error = false}) {
    OutlineInputBorder border(Color color) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(m.px(LobbySheetSpec.fieldRadius)),
      borderSide: BorderSide(color: color, width: 2),
    );
    final color = error ? LobbyProtoStyle.fresh : LobbyProtoStyle.primaryA(.35);
    return InputDecoration(
      counterText: '',
      isDense: true,
      filled: true,
      fillColor: LobbyProtoStyle.surface,
      contentPadding: EdgeInsets.symmetric(
        horizontal: m.px(14),
        vertical: m.px(12),
      ),
      enabledBorder: border(color),
      focusedBorder: border(
        error ? LobbyProtoStyle.fresh : LobbyProtoStyle.primary,
      ),
    );
  }

  Widget _characterGrid(LobbyMetrics m) {
    return GridView.count(
      crossAxisCount: 4,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: m.px(LobbySheetSpec.gridGap),
      crossAxisSpacing: m.px(LobbySheetSpec.gridGap + 2),
      padding: EdgeInsets.symmetric(horizontal: m.px(4)),
      children: <Widget>[
        for (final character in widget.characters)
          _CharacterChoice(
            character: character,
            selected: character.id == _character,
            onTap: () => setState(() => _character = character.id),
          ),
      ],
    );
  }

  Widget _accountSection(LobbyMetrics m) {
    final linked = _linkedProvider;
    final guest = _isGuest && linked == null;
    final status = guest
        ? PhoneAccountText.guest
        : PhoneAccountText.linkedTo(_providerName(linked));
    final providers = <_Provider>[
      _Provider.google,
      if (_appleAvailable) _Provider.apple,
      _Provider.email,
    ];
    return Container(
      padding: _scaled(m, LobbySheetSpec.sectionPadding),
      decoration: _section(m),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  PhoneAccountText.link,
                  style: _text(
                    m,
                    LobbySheetSpec.rowTitle,
                    weight: FontWeight.w900,
                  ),
                ),
              ),
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: m.px(11),
                  vertical: m.px(5),
                ),
                decoration: BoxDecoration(
                  color: guest
                      ? LobbyProtoStyle.primarySoft
                      : LobbyProtoStyle.successSoft,
                  borderRadius: BorderRadius.circular(m.px(999)),
                ),
                child: Text(
                  status,
                  style: _text(
                    m,
                    LobbySheetSpec.smallText,
                    weight: FontWeight.w700,
                    color: guest
                        ? LobbyProtoStyle.primaryDeep
                        : LobbyProtoStyle.successText,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: m.px(6)),
          Text(
            guest ? PhoneAccountText.guestSub : PhoneAccountText.linkedSub,
            style: _text(
              m,
              LobbySheetSpec.labelText,
              color: LobbyProtoStyle.textMuted,
              height: 1.5,
            ),
          ),
          if (guest) ...<Widget>[
            SizedBox(height: m.px(12)),
            for (final provider in providers) ...<Widget>[
              _ProviderRow(
                key: ValueKey('phone-account-link-${provider.name}'),
                name: _providerName(provider),
                mark: _providerMark(provider),
                markColor: _providerColor(provider),
                busy: _linking == provider,
                actionLabel: PhoneAccountText.connect,
                onTap: _linking == null
                    ? () => unawaited(_link(provider))
                    : null,
              ),
              if (provider == _Provider.email && _emailOpen) _emailForm(m),
              SizedBox(height: m.px(8)),
            ],
            if (_linkError != null)
              Text(
                _linkError!,
                style: _text(
                  m,
                  LobbySheetSpec.smallText,
                  color: LobbyProtoStyle.fresh,
                ),
              ),
          ],
          if (!_isGuest) ...<Widget>[
            SizedBox(height: m.px(8)),
            _RowButton(
              key: const ValueKey('phone-account-logout'),
              label: PhoneAccountText.logout,
              onTap: () => unawaited(_logout()),
            ),
          ],
        ],
      ),
    );
  }

  Widget _emailForm(LobbyMetrics m) {
    return Padding(
      padding: EdgeInsets.only(top: m.px(8)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          TextField(
            key: const ValueKey('phone-account-email'),
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const <String>[AutofillHints.email],
            style: _text(m, LobbySheetSpec.bodyText, weight: FontWeight.w700),
            decoration: _fieldDecoration(
              m,
            ).copyWith(hintText: PhoneAccountText.email),
          ),
          SizedBox(height: m.px(8)),
          TextField(
            key: const ValueKey('phone-account-password'),
            controller: _password,
            obscureText: true,
            autofillHints: const <String>[AutofillHints.newPassword],
            style: _text(m, LobbySheetSpec.bodyText, weight: FontWeight.w700),
            decoration: _fieldDecoration(
              m,
            ).copyWith(hintText: PhoneAccountText.password),
          ),
          SizedBox(height: m.px(8)),
          LobbyPrimaryButton(
            key: const ValueKey('phone-account-email-submit'),
            label: PhoneAccountText.connect,
            onPressed: _linking == null
                ? () => unawaited(_link(_Provider.email))
                : null,
            height: LobbySheetSpec.providerHeight,
            radius: LobbySheetSpec.buttonRadius,
            fontSize: LobbySheetSpec.bodyText,
          ),
        ],
      ),
    );
  }

  Widget _privacySection(LobbyMetrics m) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: m.px(16), vertical: m.px(6)),
      decoration: _section(m),
      child: Column(
        children: <Widget>[
          MosiPressable(
            onPressed: () => unawaited(_setStats(!_statsOn)),
            semanticLabel: PhoneAccountText.stats,
            builder: (context, pressed) => Semantics(
              toggled: _statsOn,
              child: ConstrainedBox(
                key: const ValueKey('phone-account-stats'),
                constraints: BoxConstraints(minHeight: m.px(68)),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Text(
                            PhoneAccountText.stats,
                            style: _text(
                              m,
                              LobbySheetSpec.rowTitle,
                              weight: FontWeight.w900,
                            ),
                          ),
                          SizedBox(height: m.px(3)),
                          Text(
                            _statsOn
                                ? PhoneAccountText.statsOn
                                : PhoneAccountText.statsOff,
                            style: _text(
                              m,
                              LobbySheetSpec.labelText,
                              color: LobbyProtoStyle.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(width: m.px(12)),
                    _Switch(on: _statsOn),
                  ],
                ),
              ),
            ),
          ),
          Divider(height: 1, color: LobbyProtoStyle.primaryA(.1)),
          _RowButton(
            key: const ValueKey('phone-account-policy'),
            label: PhoneAccountText.policy,
            onTap: () => showAnalyticsPrivacyPolicy(context),
          ),
        ],
      ),
    );
  }

  Widget _withdrawButton(LobbyMetrics m) {
    return MosiPressable(
      onPressed: () => unawaited(_withdraw()),
      semanticLabel: PhoneAccountText.withdraw,
      builder: (context, pressed) => ConstrainedBox(
        key: const ValueKey('phone-account-withdraw'),
        constraints: BoxConstraints(minHeight: m.px(44)),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: m.px(16)),
          child: Center(
            widthFactor: 1,
            child: Text(
              PhoneAccountText.withdraw,
              style: _text(
                m,
                14,
                weight: FontWeight.w700,
                color: LobbyProtoStyle.fresh,
              ).copyWith(decoration: TextDecoration.underline),
            ),
          ),
        ),
      ),
    );
  }

  Widget _savedToast(LobbyMetrics m) {
    final reduce = MediaQuery.disableAnimationsOf(context);
    return Positioned(
      left: 0,
      right: 0,
      bottom: m.px(34),
      child: IgnorePointer(
        child: AnimatedOpacity(
          opacity: _showSaved ? 1 : 0,
          duration: reduce ? Duration.zero : LobbyModalMotionSpec.exit,
          child: Center(
            child: Semantics(
              liveRegion: true,
              child: Container(
                padding: EdgeInsets.symmetric(
                  horizontal: m.px(18),
                  vertical: m.px(12),
                ),
                decoration: BoxDecoration(
                  color: LobbyProtoStyle.ink,
                  borderRadius: BorderRadius.circular(m.px(16)),
                  boxShadow: LobbyProtoStyle.cardShadow(m.scale),
                ),
                child: Text(
                  PhoneAccountText.saved,
                  style: _text(
                    m,
                    14,
                    weight: FontWeight.w700,
                    color: LobbyProtoStyle.surface,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  static String _providerName(_Provider? provider) => switch (provider) {
    _Provider.google => 'Google',
    _Provider.apple => 'Apple',
    _Provider.email || null => PhoneAccountText.email,
  };

  static String _providerMark(_Provider provider) => switch (provider) {
    _Provider.google => 'G',
    _Provider.apple => 'A',
    _Provider.email => '@',
  };

  static Color _providerColor(_Provider provider) => switch (provider) {
    _Provider.google => LobbyProtoStyle.google,
    _Provider.apple => LobbyProtoStyle.ink,
    _Provider.email => LobbyProtoStyle.primary,
  };
}

/// 닉네임 표기입니다. 이름이 없으면 이메일 앞부분을 씁니다.
String _profileName(User? user) {
  final name = user?.displayName?.trim();
  if (name != null && name.isNotEmpty) return name;
  final email = user?.email?.split('@').first.trim();
  if (email != null && email.isNotEmpty) return email;
  return '';
}

class _CharacterChoice extends StatelessWidget {
  const _CharacterChoice({
    required this.character,
    required this.selected,
    required this.onTap,
  });

  final RoomCharacter character;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    return MosiPressable(
      onPressed: onTap,
      semanticLabel: character.localizedLabel,
      haptic: true,
      builder: (context, pressed) => Semantics(
        selected: selected,
        child: AnimatedContainer(
          duration: MosiPressable.pressDuration,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            image: DecorationImage(
              image: AssetImage(character.assetPath),
              fit: BoxFit.cover,
            ),
            boxShadow: selected
                ? <BoxShadow>[
                    BoxShadow(
                      color: LobbyProtoStyle.surface,
                      spreadRadius: m.px(3),
                    ),
                    BoxShadow(
                      color: LobbyProtoStyle.primary,
                      spreadRadius: m.px(6),
                    ),
                  ]
                : <BoxShadow>[
                    BoxShadow(
                      color: LobbyProtoStyle.surface,
                      spreadRadius: m.px(2),
                    ),
                    BoxShadow(
                      color: LobbyProtoStyle.primaryA(.12),
                      blurRadius: m.px(10),
                      offset: Offset(0, m.px(4)),
                    ),
                  ],
          ),
        ),
      ),
    );
  }
}

class _ProviderRow extends StatelessWidget {
  const _ProviderRow({
    super.key,
    required this.name,
    required this.mark,
    required this.markColor,
    required this.busy,
    required this.actionLabel,
    required this.onTap,
  });

  final String name;
  final String mark;
  final Color markColor;
  final bool busy;
  final String actionLabel;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    final locale = Localizations.maybeLocaleOf(context);
    return MosiPressable(
      onPressed: onTap,
      semanticLabel: '$name $actionLabel',
      builder: (context, pressed) => Container(
        height: m.px(LobbySheetSpec.providerHeight),
        padding: EdgeInsets.symmetric(horizontal: m.px(14)),
        decoration: BoxDecoration(
          color: LobbyProtoStyle.surface,
          borderRadius: BorderRadius.circular(m.px(LobbySheetSpec.fieldRadius)),
          border: Border.all(color: LobbyProtoStyle.primaryA(.16)),
        ),
        child: Row(
          children: <Widget>[
            Container(
              width: m.px(LobbySheetSpec.providerMark),
              height: m.px(LobbySheetSpec.providerMark),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: markColor,
                shape: BoxShape.circle,
              ),
              child: Text(
                mark,
                style: LobbyProtoStyle.text(
                  m.px(14),
                  weight: FontWeight.w900,
                  color: LobbyProtoStyle.surface,
                ),
              ),
            ),
            SizedBox(width: m.px(12)),
            Expanded(
              child: Text(
                name,
                style: LobbyProtoStyle.text(
                  m.px(LobbySheetSpec.bodyText),
                  weight: FontWeight.w700,
                  locale: locale,
                ),
              ),
            ),
            if (busy)
              SizedBox.square(
                dimension: m.px(18),
                child: CircularProgressIndicator(
                  strokeWidth: m.px(2.4),
                  color: LobbyProtoStyle.primary,
                ),
              )
            else
              Text(
                actionLabel,
                style: LobbyProtoStyle.text(
                  m.px(LobbySheetSpec.labelText),
                  weight: FontWeight.w700,
                  color: LobbyProtoStyle.primary,
                  locale: locale,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _RowButton extends StatelessWidget {
  const _RowButton({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    return MosiPressable(
      onPressed: onTap,
      semanticLabel: label,
      builder: (context, pressed) => SizedBox(
        height: m.px(LobbySheetSpec.rowHeight),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Text(
                label,
                style: LobbyProtoStyle.text(
                  m.px(LobbySheetSpec.bodyText),
                  weight: FontWeight.w700,
                  locale: Localizations.maybeLocaleOf(context),
                ),
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              size: m.px(22),
              color: LobbyProtoStyle.inkA(.45),
            ),
          ],
        ),
      ),
    );
  }
}

/// 켜짐(초록)·꺼짐(회색) 스위치 모양입니다. 누름은 줄 전체가 받습니다.
class _Switch extends StatelessWidget {
  const _Switch({required this.on});

  final bool on;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    final reduce = MediaQuery.disableAnimationsOf(context);
    final duration = reduce ? Duration.zero : const Duration(milliseconds: 250);
    final width = m.px(LobbySheetSpec.switchWidth);
    final height = m.px(LobbySheetSpec.switchHeight);
    final knob = height - m.px(6);
    return ExcludeSemantics(
      child: AnimatedContainer(
        duration: duration,
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: on ? LobbyProtoStyle.success : LobbyProtoStyle.inkA(.18),
          borderRadius: BorderRadius.circular(height / 2),
        ),
        child: AnimatedAlign(
          duration: duration,
          curve: Curves.easeOut,
          alignment: on ? Alignment.centerRight : Alignment.centerLeft,
          child: Padding(
            padding: EdgeInsets.all(m.px(3)),
            child: Container(
              width: knob,
              height: knob,
              decoration: BoxDecoration(
                color: LobbyProtoStyle.surface,
                shape: BoxShape.circle,
                boxShadow: <BoxShadow>[
                  BoxShadow(
                    color: LobbyProtoStyle.inkA(.2),
                    blurRadius: m.px(6),
                    offset: Offset(0, m.px(2)),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
