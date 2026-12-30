import 'package:flutter/material.dart';
import 'package:game_kit/core/constants/room_character.dart';
import 'package:game_kit/mosi_ui/mosi_pressable.dart';
import 'package:game_kit/mosi_ui/mosi_text.dart';
import 'package:project00/platform/home/collection/lobby_birthday.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_birthday_field.dart';
import 'package:project00/platform/home/newgui/common/lobby_canvas.dart';
import 'package:project00/platform/home/newgui/common/lobby_modal.dart';
import 'package:project00/platform/home/newgui/common/lobby_controls.dart';
import 'package:project00/platform/home/newgui/common/lobby_models.dart';
import 'package:project00/platform/home/newgui/common/lobby_strings.dart';
import 'package:project00/platform/home/newgui/common/lobby_welcome_strings.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_character_portrait.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_lobby_steps.dart';
import 'package:project00/platform/theme/lobby_prototype_style.dart';

/// 닉네임과 캐릭터를 정하는 두 단계짜리 창입니다.
class PhoneProfileModal extends StatelessWidget {
  const PhoneProfileModal({
    super.key,
    required this.step,
    required this.nickname,
    required this.characterId,
    required this.characters,
    required this.touched,
    required this.mustSet,
    required this.onNickname,
    required this.onCharacter,
    required this.onNext,
    required this.onBack,
    required this.onFinish,
    required this.onClose,
    required this.controller,
    required this.birthday,
    required this.onBirthday,
    this.nicknameError,
    this.checking = false,
    this.focusNode,
  });

  /// 서버가 닉네임을 거절한 까닭입니다. 닉네임을 고치면 사라집니다.
  final String? nicknameError;

  /// 닉네임을 쓸 수 있는지 서버에 확인하는 중입니다. 그동안 글자를 고치거나 다시
  /// 누를 수 없습니다.
  final bool checking;
  final FocusNode? focusNode;
  final LobbyBirthday? birthday;
  final ValueChanged<LobbyBirthday?> onBirthday;

  /// 1 또는 2입니다.
  final int step;
  final String nickname;
  final String characterId;
  final List<RoomCharacter> characters;

  /// 한 번이라도 입력했는지입니다. 그 전에는 빨간 안내를 띄우지 않습니다.
  final bool touched;

  /// 꼭 설정해야 하는 상황인지입니다. 그러면 닫기 버튼이 없습니다.
  final bool mustSet;
  final ValueChanged<String> onNickname;
  final ValueChanged<RoomCharacter> onCharacter;
  final VoidCallback onNext;
  final VoidCallback onBack;
  final VoidCallback onFinish;
  final VoidCallback onClose;
  final TextEditingController controller;

  static const int maxLength = 8;
  static const int minLength = 2;

  static bool isValidNickname(String nickname) =>
      nickname.trim().characters.length >= minLength;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    final locale = Localizations.maybeLocaleOf(context);
    final trimmed = nickname.trim();
    final valid = isValidNickname(nickname);
    final two = step == 2;
    return Stack(
      children: <Widget>[
        Positioned.fill(
          child: ColoredBox(color: LobbyProtoStyle.ink.withValues(alpha: .3)),
        ),
        Center(
          child: LobbyModalCardMotion(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: m.px(16)),
              child: Container(
                padding: EdgeInsets.fromLTRB(
                  m.px(20),
                  m.px(22),
                  m.px(20),
                  m.px(20),
                ),
                decoration: BoxDecoration(
                  color: LobbyProtoStyle.surface,
                  borderRadius: BorderRadius.circular(m.px(30)),
                  boxShadow: <BoxShadow>[
                    BoxShadow(
                      color: LobbyProtoStyle.primaryA(.28),
                      blurRadius: m.px(60),
                      offset: Offset(0, m.px(24)),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: two
                              ? Align(
                                  alignment: Alignment.centerLeft,
                                  child: _BackChip(
                                    name: trimmed,
                                    onPressed: onBack,
                                  ),
                                )
                              : MosiText(
                                  PhoneLobbyText.pTitle,
                                  style: LobbyProtoStyle.text(
                                    m.px(15),
                                    weight: FontWeight.w700,
                                    color: LobbyProtoStyle.textSubtle,
                                    locale: locale,
                                  ),
                                ),
                        ),
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: m.px(11),
                            vertical: m.px(5),
                          ),
                          decoration: BoxDecoration(
                            color: LobbyProtoStyle.primarySoft,
                            borderRadius: BorderRadius.circular(m.px(999)),
                          ),
                          child: MosiText(
                            '$step / 2',
                            style: LobbyProtoStyle.text(
                              m.px(13),
                              weight: FontWeight.w700,
                              color: LobbyProtoStyle.primary,
                            ),
                          ),
                        ),
                        if (!mustSet) ...<Widget>[
                          SizedBox(width: m.px(8)),
                          MosiPressable(
                            onPressed: onClose,
                            semanticLabel: PhoneLobbyText.close,
                            builder: (context, pressed) => Container(
                              width: m.px(40),
                              height: m.px(40),
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: LobbyProtoStyle.primaryA(.08),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.close_rounded,
                                size: m.px(20),
                                color: LobbyProtoStyle.ink,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    SizedBox(height: m.px(10)),
                    if (!two) ..._stepOne(context, m, locale, valid),
                    if (two) ..._stepTwo(context, m, locale, trimmed),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  List<Widget> _stepOne(
    BuildContext context,
    LobbyMetrics m,
    Locale? locale,
    bool valid,
  ) {
    final rejected = touched ? null : nicknameError;
    final showError = rejected != null || (touched && !valid);
    return <Widget>[
      MosiText(
        PhoneLobbyText.pHello,
        style: LobbyProtoStyle.text(
          m.px(25),
          weight: FontWeight.w900,
          height: 1.35,
          letterSpacing: m.px(-.5),
          locale: locale,
        ),
      ),
      SizedBox(height: m.px(22)),
      Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: <Widget>[
          MosiText(
            PhoneLobbyText.pNick,
            style: LobbyProtoStyle.text(
              m.px(14),
              weight: FontWeight.w700,
              color: LobbyProtoStyle.textBody,
              locale: locale,
            ),
          ),
          MosiText(
            '${nickname.trim().characters.length} / $maxLength',
            style: LobbyProtoStyle.text(
              m.px(13),
              color: LobbyProtoStyle.inkA(.55),
            ),
          ),
        ],
      ),
      SizedBox(height: m.px(8)),
      Container(
        key: const ValueKey('phone-profile-nickname-frame'),
        height: m.px(58),
        padding: EdgeInsets.symmetric(horizontal: m.px(18)),
        decoration: BoxDecoration(
          color: LobbyProtoStyle.surface,
          borderRadius: BorderRadius.circular(m.px(18)),
          border: Border.all(
            color: showError ? LobbyProtoStyle.fresh : LobbyProtoStyle.primary,
            width: m.px(2),
          ),
        ),
        child: Center(
          child: TextField(
            key: const ValueKey('phone-profile-nickname'),
            controller: controller,
            focusNode: focusNode,
            readOnly: checking,
            maxLength: maxLength,
            onChanged: onNickname,
            decoration: const InputDecoration(
              filled: false,
              contentPadding: EdgeInsets.zero,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              disabledBorder: InputBorder.none,
              errorBorder: InputBorder.none,
              focusedErrorBorder: InputBorder.none,
              counterText: '',
              isCollapsed: true,
            ),
            style: LobbyProtoStyle.text(
              m.px(20),
              weight: FontWeight.w700,
              locale: locale,
            ),
          ),
        ),
      ),
      SizedBox(height: m.px(8)),
      MosiText(
        rejected ?? (showError ? PhoneLobbyText.pShort : PhoneLobbyText.pHint),
        style: LobbyProtoStyle.text(
          m.px(13),
          color: showError ? LobbyProtoStyle.fresh : LobbyProtoStyle.textSubtle,
          locale: locale,
        ),
      ),
      SizedBox(height: m.px(14)),
      PhoneBirthdayField(value: birthday, onChanged: onBirthday),
      SizedBox(height: m.px(18)),
      PhonePrimaryButton(
        key: const ValueKey('phone-profile-next'),
        label: checking ? PhoneNicknameText.checking : PhoneLobbyText.pNext,
        busy: checking,
        onPressed: onNext,
      ),
    ];
  }

  List<Widget> _stepTwo(
    BuildContext context,
    LobbyMetrics m,
    Locale? locale,
    String name,
  ) {
    final current = characters.firstWhere(
      (character) => character.id == characterId,
      orElse: () => characters.first,
    );
    return <Widget>[
      MosiText(
        PhoneLobbyText.pickTitle(name),
        style: LobbyProtoStyle.text(
          m.px(25),
          weight: FontWeight.w900,
          height: 1.35,
          letterSpacing: m.px(-.5),
          locale: locale,
        ),
      ),
      SizedBox(height: m.px(18)),
      Center(child: PhoneCharacterPortrait(character: current)),
      SizedBox(height: m.px(16)),
      MosiText(
        current.localizedLabel,
        textAlign: TextAlign.center,
        style: LobbyProtoStyle.text(
          m.px(17),
          weight: FontWeight.w700,
          locale: locale,
        ),
      ),
      SizedBox(height: m.px(20)),
      Semantics(
        container: true,
        label: PhoneLobbyText.faceL,
        child: GridView.count(
          padding: EdgeInsets.symmetric(horizontal: m.px(6)),
          crossAxisCount: 4,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: m.px(12),
          crossAxisSpacing: m.px(16),
          children: <Widget>[
            for (final character in characters)
              MosiPressable(
                onPressed: () => onCharacter(character),
                semanticLabel: character.localizedLabel,
                haptic: true,
                builder: (context, pressed) => Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    image: DecorationImage(
                      image: AssetImage(character.assetPath),
                      fit: BoxFit.cover,
                    ),
                    boxShadow: <BoxShadow>[
                      BoxShadow(
                        color: LobbyProtoStyle.surface,
                        spreadRadius: m.px(character.id == characterId ? 3 : 2),
                      ),
                      if (character.id == characterId)
                        BoxShadow(
                          color: LobbyProtoStyle.primary,
                          spreadRadius: m.px(6),
                        )
                      else
                        BoxShadow(
                          color: LobbyProtoStyle.primaryA(.12),
                          blurRadius: m.px(10),
                          offset: Offset(0, m.px(4)),
                        ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
      SizedBox(height: m.px(22)),
      PhonePrimaryButton(
        key: const ValueKey('phone-profile-finish'),
        label: mustSet ? PhoneLobbyText.pStart : PhoneLobbyText.pSave,
        onPressed: onFinish,
      ),
    ];
  }
}

class _BackChip extends StatelessWidget {
  const _BackChip({required this.name, required this.onPressed});

  final String name;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    return MosiPressable(
      onPressed: onPressed,
      builder: (context, pressed) => Container(
        height: m.px(40),
        padding: EdgeInsets.only(left: m.px(8), right: m.px(14)),
        decoration: BoxDecoration(
          color: LobbyProtoStyle.primaryA(.05),
          borderRadius: BorderRadius.circular(m.px(999)),
          border: Border.all(color: LobbyProtoStyle.primaryA(.14)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              Icons.chevron_left_rounded,
              size: m.px(16),
              color: LobbyProtoStyle.ink,
            ),
            SizedBox(width: m.px(4)),
            Flexible(
              child: MosiText(
                '${PhoneLobbyText.pBack} · $name',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: LobbyProtoStyle.text(
                  m.px(14),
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

/// 방에서 나갈지 묻는 창입니다.
class PhoneLeaveDialog extends StatelessWidget {
  const PhoneLeaveDialog({
    super.key,
    required this.onStay,
    required this.onLeave,
  });

  final VoidCallback onStay;
  final VoidCallback onLeave;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    final locale = Localizations.maybeLocaleOf(context);
    return Stack(
      children: <Widget>[
        Positioned.fill(
          child: GestureDetector(
            onTap: onStay,
            child: ColoredBox(color: LobbyProtoStyle.scrim),
          ),
        ),
        Positioned(
          left: m.px(28),
          right: m.px(28),
          top: m.px(300),
          child: LobbyModalCardMotion(
            child: Container(
              padding: EdgeInsets.fromLTRB(
                m.px(22),
                m.px(26),
                m.px(22),
                m.px(20),
              ),
              decoration: BoxDecoration(
                color: LobbyProtoStyle.surfaceA(.97),
                borderRadius: BorderRadius.circular(m.px(28)),
                boxShadow: <BoxShadow>[
                  BoxShadow(
                    color: LobbyProtoStyle.primaryA(.25),
                    blurRadius: m.px(50),
                    offset: Offset(0, m.px(20)),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  MosiText(
                    PhoneLobbyText.leaveQ,
                    style: LobbyProtoStyle.text(
                      m.px(21),
                      weight: FontWeight.w900,
                      locale: locale,
                    ),
                  ),
                  SizedBox(height: m.px(8)),
                  MosiText(
                    PhoneLobbyText.leaveSub,
                    textAlign: TextAlign.center,
                    style: LobbyProtoStyle.text(
                      m.px(14),
                      height: 1.55,
                      color: LobbyProtoStyle.textMuted,
                      locale: locale,
                    ),
                  ),
                  SizedBox(height: m.px(20)),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: _DialogButton(
                          label: PhoneLobbyText.stay,
                          onPressed: onStay,
                          filled: false,
                        ),
                      ),
                      SizedBox(width: m.px(10)),
                      Expanded(
                        child: _DialogButton(
                          label: PhoneLobbyText.leave,
                          onPressed: onLeave,
                          filled: true,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _DialogButton extends StatelessWidget {
  const _DialogButton({
    required this.label,
    required this.onPressed,
    required this.filled,
  });

  final String label;
  final VoidCallback onPressed;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    return MosiPressable(
      onPressed: onPressed,
      haptic: true,
      builder: (context, pressed) => Container(
        height: m.px(54),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: filled
              ? LobbyProtoStyle.primary
              : LobbyProtoStyle.primaryA(.06),
          borderRadius: BorderRadius.circular(m.px(16)),
          border: filled
              ? null
              : Border.all(color: LobbyProtoStyle.primaryA(.2)),
        ),
        child: MosiText(
          label,
          style: LobbyProtoStyle.text(
            m.px(16),
            weight: filled ? FontWeight.w700 : FontWeight.w500,
            color: filled ? LobbyProtoStyle.surface : LobbyProtoStyle.ink,
            locale: Localizations.maybeLocaleOf(context),
          ),
        ),
      ),
    );
  }
}

/// 휴대폰 위쪽 줄의 언어 버튼입니다. 누르면 [PhoneLanguageSheet]를 엽니다.
class PhoneLanguageButton extends StatelessWidget {
  const PhoneLanguageButton({super.key, required this.onPressed, this.short});

  final VoidCallback onPressed;

  /// 짧은 언어 표기입니다. 없으면 지금 화면의 언어를 씁니다.
  final String? short;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    return LobbyPillButton(
      onPressed: onPressed,
      semanticLabel: PhoneLobbyText.lang,
      height: 44,
      horizontalPadding: 12,
      background: LobbyProtoStyle.surfaceA(.88),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(Icons.language, size: m.px(18), color: LobbyProtoStyle.ink),
          SizedBox(width: m.px(6)),
          MosiText(
            short ?? LobbyLanguageOption.current.short,
            style: LobbyProtoStyle.text(m.px(14), weight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

/// 아래에서 올라오는 언어 선택 시트입니다.
class PhoneLanguageSheet extends StatelessWidget {
  const PhoneLanguageSheet({
    super.key,
    required this.options,
    required this.selected,
    required this.onSelect,
    required this.onClose,
  });

  final List<LobbyLanguageOption> options;
  final String selected;
  final ValueChanged<LobbyLanguageOption> onSelect;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    final locale = Localizations.maybeLocaleOf(context);
    return Stack(
      children: <Widget>[
        Positioned.fill(
          child: GestureDetector(
            onTap: onClose,
            child: ColoredBox(
              color: LobbyProtoStyle.ink.withValues(alpha: .24),
            ),
          ),
        ),
        Align(
          alignment: Alignment.bottomCenter,
          child: LobbyModalSheetMotion(
            child: Container(
              width: double.infinity,
              padding: EdgeInsets.fromLTRB(
                m.px(20),
                m.px(14),
                m.px(20),
                m.px(34),
              ),
              decoration: BoxDecoration(
                color: LobbyProtoStyle.surfaceA(.97),
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(m.px(32)),
                ),
                boxShadow: <BoxShadow>[
                  BoxShadow(
                    color: LobbyProtoStyle.primaryA(.2),
                    blurRadius: m.px(40),
                    offset: Offset(0, -m.px(10)),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Center(
                    child: Container(
                      width: m.px(44),
                      height: m.px(5),
                      decoration: BoxDecoration(
                        color: LobbyProtoStyle.inkA(.18),
                        borderRadius: BorderRadius.circular(m.px(3)),
                      ),
                    ),
                  ),
                  SizedBox(height: m.px(10)),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      MosiText(
                        PhoneLobbyText.lang,
                        style: LobbyProtoStyle.text(
                          m.px(22),
                          weight: FontWeight.w900,
                          locale: locale,
                        ),
                      ),
                      MosiPressable(
                        onPressed: onClose,
                        semanticLabel: PhoneLobbyText.close,
                        builder: (context, pressed) => Container(
                          width: m.px(44),
                          height: m.px(44),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: LobbyProtoStyle.primaryA(.08),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.close_rounded,
                            size: m.px(22),
                            color: LobbyProtoStyle.ink,
                          ),
                        ),
                      ),
                    ],
                  ),
                  MosiText(
                    PhoneLobbyText.langSub,
                    style: LobbyProtoStyle.text(
                      m.px(14),
                      color: LobbyProtoStyle.textMuted,
                      locale: locale,
                    ),
                  ),
                  SizedBox(height: m.px(12)),
                  for (final option in options) ...<Widget>[
                    LobbyLanguageTile(
                      option: option,
                      selected: option.code == selected,
                      onPressed: () => onSelect(option),
                    ),
                    SizedBox(height: m.px(8)),
                  ],
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
