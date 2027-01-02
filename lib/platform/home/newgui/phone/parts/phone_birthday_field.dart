import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:game_kit/localization/game_locale.dart';
import 'package:game_kit/mosi_ui/mosi_pressable.dart';
import 'package:game_kit/mosi_ui/mosi_text.dart';
import 'package:project00/platform/home/collection/lobby_birthday.dart';
import 'package:project00/platform/home/newgui/common/lobby_canvas.dart';
import 'package:project00/platform/home/newgui/common/lobby_welcome_strings.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_consent_sheet.dart';
import 'package:project00/platform/theme/lobby_birthday_tokens.dart';
import 'package:project00/platform/theme/lobby_prototype_style.dart';

/// 생일(월·일)을 고르는 칸입니다. 처음 설정과 '내 정보'가 함께 씁니다.
///
/// 둘 다 골라야 [onChanged]에 생일이 가고, 하나라도 비면 null이 갑니다.
class PhoneBirthdayField extends StatefulWidget {
  const PhoneBirthdayField({
    super.key,
    required this.value,
    required this.onChanged,
    this.enabled = true,
  });

  final LobbyBirthday? value;
  final ValueChanged<LobbyBirthday?> onChanged;
  final bool enabled;

  @override
  State<PhoneBirthdayField> createState() => _PhoneBirthdayFieldState();
}

class _PhoneBirthdayFieldState extends State<PhoneBirthdayField> {
  late int? _month = widget.value?.month;
  late int? _day = widget.value?.day;

  @override
  void didUpdateWidget(PhoneBirthdayField old) {
    super.didUpdateWidget(old);
    // 달만 고른 중간 상태는 바깥에 null로 알리므로, 값이 실제로 바뀔 때만 따릅니다.
    if (old.value != widget.value && widget.value != _complete) {
      _month = widget.value?.month;
      _day = widget.value?.day;
    }
  }

  LobbyBirthday? get _complete => switch ((_month, _day)) {
    (final month?, final day?) => LobbyBirthday(month, day),
    _ => null,
  };

  void _set({int? month, int? day}) {
    setState(() {
      _month = month ?? _month;
      _day = day ?? _day;
      final last = LobbyBirthday.daysIn(_month);
      if ((_day ?? 0) > last) _day = last;
    });
    widget.onChanged(_complete);
  }

  void _clear() {
    setState(() => _month = _day = null);
    widget.onChanged(null);
  }

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    final locale = Localizations.maybeLocaleOf(context);
    final filled = _month != null || _day != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SizedBox(
          height: m.px(28),
          child: Row(
            children: <Widget>[
              MosiText(
                LobbyBirthdayText.label,
                style: LobbyProtoStyle.text(
                  m.px(14),
                  weight: FontWeight.w700,
                  color: LobbyProtoStyle.textBody,
                  locale: locale,
                ),
              ),
              SizedBox(width: m.px(7)),
              LobbyFieldTag(LobbyBirthdayText.optional),
              const Spacer(),
              if (filled && widget.enabled)
                MosiPressable(
                  key: const ValueKey('phone-birthday-clear'),
                  onPressed: _clear,
                  builder: (context, pressed) => Padding(
                    padding: m.insets(left: 8, right: 4),
                    child: Center(
                      child: MosiText(
                        LobbyBirthdayText.clear,
                        style: LobbyProtoStyle.text(
                          m.px(13),
                          weight: FontWeight.w700,
                          color: LobbyProtoStyle.primary,
                          locale: locale,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        SizedBox(height: m.px(4)),
        Row(
          children: <Widget>[
            Expanded(
              child: _Choice(
                key: const ValueKey('phone-birthday-month'),
                hint: LobbyBirthdayText.month,
                value: _month,
                count: 12,
                onChanged: widget.enabled
                    ? (value) => _set(month: value)
                    : null,
              ),
            ),
            SizedBox(width: m.px(8)),
            Expanded(
              child: _Choice(
                key: const ValueKey('phone-birthday-day'),
                hint: LobbyBirthdayText.day,
                value: _day,
                count: LobbyBirthday.daysIn(_month),
                onChanged: widget.enabled ? (value) => _set(day: value) : null,
              ),
            ),
          ],
        ),
        SizedBox(height: m.px(7)),
        MosiText(
          LobbyBirthdayText.hint,
          style: LobbyProtoStyle.text(
            m.px(13),
            color: LobbyProtoStyle.textSubtle,
            locale: locale,
          ),
        ),
      ],
    );
  }
}

class _Choice extends StatelessWidget {
  const _Choice({
    super.key,
    required this.hint,
    required this.value,
    required this.count,
    required this.onChanged,
  });

  final String hint;
  final int? value;
  final int count;
  final ValueChanged<int>? onChanged;

  /// 영어는 숫자만, 나머지는 `5월`·`5日`처럼 뒤에 붙입니다.
  String _label(int number) => GameLocale.select(
    ko: '$number$hint',
    en: '$number',
    zhHans: '$number$hint',
    zhHant: '$number$hint',
  );

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    final onChanged = this.onChanged;
    TextStyle style(Color color) => LobbyProtoStyle.text(
      m.px(17),
      weight: FontWeight.w700,
      color: color,
      locale: Localizations.maybeLocaleOf(context),
    );
    return Semantics(
      label: hint,
      child: Container(
        height: m.px(LobbyBirthdaySpec.fieldHeight),
        padding: m.insets(left: 16, right: 12),
        decoration: BoxDecoration(
          color: LobbyProtoStyle.surface,
          borderRadius: BorderRadius.circular(
            m.px(LobbyBirthdaySpec.fieldRadius),
          ),
          border: Border.all(color: LobbyProtoStyle.primaryA(.35)),
        ),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<int>(
            value: value,
            isExpanded: true,
            menuMaxHeight: m.px(320),
            borderRadius: BorderRadius.circular(
              m.px(LobbyBirthdaySpec.fieldRadius),
            ),
            dropdownColor: LobbyProtoStyle.surface,
            icon: Icon(
              Icons.keyboard_arrow_down_rounded,
              size: m.px(22),
              color: LobbyProtoStyle.primary,
            ),
            hint: MosiText(hint, style: style(LobbyProtoStyle.textSubtle)),
            style: style(LobbyProtoStyle.ink),
            items: <DropdownMenuItem<int>>[
              for (var i = 1; i <= count; i++)
                DropdownMenuItem<int>(value: i, child: MosiText(_label(i))),
            ],
            onChanged: onChanged == null
                ? null
                : (value) => value == null ? null : onChanged(value),
          ),
        ),
      ),
    );
  }
}

/// 월과 일을 숫자로 적는 생일 칸입니다. 설정에서 씁니다.
///
/// 둘 다 적으면 [onChanged]에 생일이, 둘 다 지우면 null이 갑니다.
class PhoneBirthdayInput extends StatefulWidget {
  const PhoneBirthdayInput({
    super.key,
    required this.value,
    required this.onChanged,
    this.enabled = true,
  });

  /// 저장된 생일입니다. 바뀌면 칸도 따라 바뀝니다.
  final LobbyBirthday? value;
  final ValueChanged<LobbyBirthday?> onChanged;
  final bool enabled;

  @override
  State<PhoneBirthdayInput> createState() => _PhoneBirthdayInputState();
}

class _PhoneBirthdayInputState extends State<PhoneBirthdayInput> {
  late final TextEditingController _month = TextEditingController(
    text: _shown(widget.value?.month),
  );
  late final TextEditingController _day = TextEditingController(
    text: _shown(widget.value?.day),
  );

  static String _shown(int? value) => value == null ? '' : '$value';

  @override
  void didUpdateWidget(PhoneBirthdayInput old) {
    super.didUpdateWidget(old);
    if (old.value == widget.value) return;
    _month.text = _shown(widget.value?.month);
    _day.text = _shown(widget.value?.day);
  }

  @override
  void dispose() {
    _month.dispose();
    _day.dispose();
    super.dispose();
  }

  /// 달력에 없는 수는 가장 가까운 수로 고칩니다(13월 → 12월, 2월 31일 → 29일).
  void _typed() {
    int? read(TextEditingController field, int last) {
      final value = int.tryParse(field.text);
      if (value == null || value < 1) return null;
      if (value > last) {
        field.value = TextEditingValue(
          text: '$last',
          selection: TextSelection.collapsed(offset: '$last'.length),
        );
        return last;
      }
      return value;
    }

    final month = read(_month, DateTime.monthsPerYear);
    final day = read(_day, LobbyBirthday.daysIn(month));
    if (month != null && day != null) {
      widget.onChanged(LobbyBirthday(month, day));
    } else {
      // 하나만 적은 동안에는 저장된 생일을 그대로 둡니다. 둘 다 지워야 지웁니다.
      final cleared = _month.text.isEmpty && _day.text.isEmpty;
      widget.onChanged(cleared ? null : widget.value);
    }
  }

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    return Row(
      children: <Widget>[
        Expanded(
          child: _field(
            m,
            'phone-birthday-month',
            _month,
            LobbyBirthdayText.month,
          ),
        ),
        SizedBox(width: m.px(8)),
        Expanded(
          child: _field(m, 'phone-birthday-day', _day, LobbyBirthdayText.day),
        ),
      ],
    );
  }

  Widget _field(
    LobbyMetrics m,
    String key,
    TextEditingController controller,
    String unit,
  ) {
    final locale = Localizations.maybeLocaleOf(context);
    final style = LobbyProtoStyle.text(m.px(26), weight: FontWeight.w900);
    return Container(
      height: m.px(60),
      padding: EdgeInsets.symmetric(horizontal: m.px(20)),
      decoration: BoxDecoration(
        color: LobbyProtoStyle.surface,
        borderRadius: BorderRadius.circular(m.px(20)),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Semantics(
              label: unit,
              child: TextField(
                key: ValueKey<String>(key),
                controller: controller,
                enabled: widget.enabled,
                maxLength: 2,
                textAlign: TextAlign.end,
                keyboardType: TextInputType.number,
                inputFormatters: <TextInputFormatter>[
                  FilteringTextInputFormatter.digitsOnly,
                ],
                onChanged: (_) => _typed(),
                cursorColor: LobbyProtoStyle.primary,
                style: style,
                decoration: InputDecoration(
                  filled: false,
                  contentPadding: EdgeInsets.zero,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  disabledBorder: InputBorder.none,
                  counterText: '',
                  isCollapsed: true,
                  hintText: '1',
                  hintStyle: style.copyWith(
                    color: LobbyProtoStyle.primaryA(.35),
                  ),
                ),
              ),
            ),
          ),
          SizedBox(width: m.px(8)),
          ExcludeSemantics(
            child: MosiText(
              unit,
              style: LobbyProtoStyle.text(
                m.px(17),
                weight: FontWeight.w700,
                locale: locale,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
