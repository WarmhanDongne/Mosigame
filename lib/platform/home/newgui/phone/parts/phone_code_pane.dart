import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:game_kit/mosi_ui/mosi_text.dart';
import 'package:game_kit/sound/app_sounds.dart';
import 'package:game_kit/sound/sound_effects.dart';
import 'package:project00/platform/home/newgui/common/lobby_canvas.dart';
import 'package:project00/platform/home/newgui/common/lobby_strings.dart';
import 'package:project00/platform/home/newgui/common/phone_home_strings.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_enter_button.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_stage_parts.dart';
import 'package:project00/platform/theme/lobby_enter_button_tokens.dart';
import 'package:project00/platform/theme/lobby_phone_tokens.dart';
import 'package:project00/platform/theme/lobby_prototype_style.dart';

/// 방 코드를 직접 넣는 칸과 입장하기 버튼입니다.
class PhoneCodePane extends StatefulWidget {
  const PhoneCodePane({
    super.key,
    required this.length,
    required this.status,
    required this.onSubmit,
    required this.onChanged,
    this.errorMessage,
    this.checkCode = false,
  });

  final int length;
  final PhoneEnterStatus status;

  /// 들어가지 못한 이유입니다. 코드를 고치거나 다시 누를 때까지 남겨 둡니다.
  final String? errorMessage;

  /// 코드가 틀려서 실패했는지입니다.
  final bool checkCode;
  final ValueChanged<String> onSubmit;
  final VoidCallback onChanged;

  @override
  State<PhoneCodePane> createState() => _PhoneCodePaneState();
}

class _PhoneCodePaneState extends State<PhoneCodePane> {
  String _code = '';

  /// 아무것도 넣지 않았을 때 옅게 보이는 보기입니다.
  static const String _sample = 'K7M2Q';

  /// 찾고 들어가는 동안에는 코드를 바꾸지 못합니다.
  bool get _locked =>
      widget.status == PhoneEnterStatus.finding ||
      widget.status == PhoneEnterStatus.joining ||
      widget.status == PhoneEnterStatus.success;

  void _submit() {
    if (_code.length < widget.length ||
        widget.status != PhoneEnterStatus.idle) {
      return;
    }
    widget.onSubmit(_code);
  }

  /// 칸 아래에 쓰는 지금 상태입니다. 글자를 넣는 중에는 버튼이 알려 줍니다.
  String? get _message => switch (widget.status) {
    PhoneEnterStatus.finding => PhoneLobbyText.enterFinding,
    PhoneEnterStatus.joining ||
    PhoneEnterStatus.success => PhoneLobbyText.codeOk,
    _ when widget.errorMessage != null => widget.errorMessage,
    _ when _code.length < widget.length => null,
    PhoneEnterStatus.preparing => PhoneLobbyText.enterRestoring,
    _ => PhoneLobbyText.enterHint,
  };

  Color get _messageColor => switch (widget.status) {
    PhoneEnterStatus.joining ||
    PhoneEnterStatus.success => LobbyProtoStyle.successText,
    PhoneEnterStatus.finding => LobbyProtoStyle.primary,
    _ when widget.errorMessage != null => LobbyProtoStyle.fresh,
    _ => LobbyProtoStyle.primary,
  };

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    final locale = Localizations.maybeLocaleOf(context);
    final message = _message;
    final style = LobbyProtoStyle.text(
      m.px(40),
      weight: FontWeight.w900,
      letterSpacing: m.px(8),
    );
    return PhoneRise(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(height: m.px(14)),
          MosiText(
            PhoneHomeText.codeAsk,
            style: LobbyProtoStyle.text(
              m.px(25),
              weight: FontWeight.w900,
              height: 1.4,
              letterSpacing: m.px(-.8),
              locale: locale,
            ),
          ),
          SizedBox(height: m.px(18)),
          Container(
            height: m.px(84),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: PhoneLobbySpec.card,
              borderRadius: BorderRadius.circular(
                m.px(PhoneLobbySpec.cardRadius),
              ),
            ),
            child: Semantics(
              label: PhoneLobbyText.aCodeBoxes,
              child: TextField(
                key: const ValueKey('phone-code-field'),
                autofocus: true,
                maxLength: widget.length,
                textAlign: TextAlign.center,
                textCapitalization: TextCapitalization.characters,
                autocorrect: false,
                enableSuggestions: false,
                // 보기 글자 가운데에 커서가 겹치지 않게 적기 시작하면 보입니다.
                showCursor: _code.isNotEmpty,
                cursorColor: LobbyProtoStyle.primary,
                style: style,
                decoration: InputDecoration(
                  filled: false,
                  contentPadding: EdgeInsets.zero,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  counterText: '',
                  isCollapsed: true,
                  hintText: _sample,
                  hintStyle: style.copyWith(
                    color: LobbyProtoStyle.primaryA(.35),
                  ),
                ),
                inputFormatters: <TextInputFormatter>[
                  FilteringTextInputFormatter.allow(RegExp('[A-Za-z0-9]')),
                  TextInputFormatter.withFunction(
                    (oldValue, newValue) => _locked
                        ? oldValue
                        : newValue.copyWith(text: newValue.text.toUpperCase()),
                  ),
                ],
                onChanged: (value) {
                  if (value == _code) return;
                  if (value.length == widget.length) {
                    SoundEffects.play(context, AppSounds.select);
                  }
                  setState(() => _code = value);
                  widget.onChanged();
                },
                onSubmitted: (_) => _submit(),
              ),
            ),
          ),
          SizedBox(height: m.px(12)),
          PhoneEnterButton(
            key: const ValueKey('phone-code-enter'),
            status: widget.status,
            typed: _code.length,
            length: widget.length,
            checkCode: widget.checkCode,
            onEnter: _submit,
          ),
          SizedBox(height: m.px(12)),
          if (message != null)
            Semantics(
              liveRegion: true,
              child: MosiText(
                message,
                style: LobbyProtoStyle.text(
                  m.px(LobbyEnterButtonSpec.messageFont),
                  weight: FontWeight.w700,
                  color: _messageColor,
                  locale: locale,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
