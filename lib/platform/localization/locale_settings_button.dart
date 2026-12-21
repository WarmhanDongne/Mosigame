import 'package:project00/platform/theme/locale_modal_style.dart';
import 'language_flag.dart';

import 'package:flutter/material.dart';
import 'package:game_kit/localization/game_locale.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:project00/platform/localization/platform_localizations.dart';
import 'package:project00/platform/theme/platform_theme.dart';
import 'package:project00/platform/theme/platform_ui_dimensions.dart';
import 'package:project00/platform/theme/platform_ui_effects.dart';
import 'locale_settings.dart';
import 'package:project00/platform/widgets/platform_popover.dart';

/// 휴대폰·태블릿 헤더에서 언어 선택 말풍선을 여는 버튼입니다.
class LocaleSettingsButton extends StatelessWidget {
  const LocaleSettingsButton({
    super.key,
    this.darkBackground = true,
    this.diameter = PlatformUiDimensions.tabletLobbyRailIconSize,
    this.iconSize = 28,
  });

  final bool darkBackground;
  final double diameter;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final settings = LocaleSettingsScope.maybeOf(context);
    final navy = context.mosiColor(MosiColors.navy);
    final white = context.mosiColor(MosiColors.white);
    return MosiPressShadow(
      offset: settings?.ready == true ? 3 : 0,
      circle: true,
      child: MosiPressSink(
        child: IconButton(
          tooltip: context.l10n.language,
          constraints: BoxConstraints.tightFor(
            width: diameter,
            height: diameter,
          ),
          padding: EdgeInsets.zero,
          style: IconButton.styleFrom(
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            backgroundColor: darkBackground ? Colors.transparent : navy,
            side: BorderSide(color: darkBackground ? white : navy, width: 2),
          ),
          icon: Icon(Icons.language, color: white, size: iconSize),
          onPressed: settings?.ready != true
              ? null
              : () => showLocaleSettingsDialog(context, settings!),
        ),
      ),
    );
  }
}

/// 언어 선택 카드를 엽니다. 누른 언어 버튼 자리에서 펼쳐집니다.
///
/// 열리는 방향과 말풍선 모양은 프로필 메뉴와 같은 [showPlatformPopover]
/// 규칙을 따릅니다: 왼쪽 줄 버튼이면 오른쪽 옆, 머리줄 버튼이면 아래.
Future<void> showLocaleSettingsDialog(
  BuildContext context,
  LocaleSettings settings,
) => showPlatformPopover<void>(
  context: context,
  builder: (_, anchor) => PlatformAnchoredPopover(
    anchor: anchor,
    width: LocaleModalStyle.cardWidth,
    child: LocaleSettingsDialog(settings: settings),
  ),
);

/// 프로토타입과 같은 언어 선택 카드입니다.
///
/// 언어 행을 누르면 즉시 저장·적용하고, 카드는 열린 상태로 선택 표시를
/// 갱신합니다. 바깥을 누르거나 시스템 뒤로가기로 닫을 수 있습니다.
class LocaleSettingsDialog extends StatefulWidget {
  const LocaleSettingsDialog({super.key, required this.settings});

  final LocaleSettings settings;

  @override
  State<LocaleSettingsDialog> createState() => _LocaleSettingsDialogState();
}

class _LocaleSettingsDialogState extends State<LocaleSettingsDialog> {
  late AppLanguage _language = widget.settings.language;
  bool _saving = false;
  String? _error;

  Future<void> _select(AppLanguage language) async {
    if (_saving || language == _language) return;
    setState(() {
      _language = language;
      _saving = true;
      _error = null;
    });
    final saved = await widget.settings.save(language, widget.settings.region);
    if (!mounted) return;
    setState(() {
      _saving = false;
      if (!saved) {
        _language = widget.settings.language;
        _error = context.l10n.saveFailed;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.platformColors;
    final locale = Localizations.maybeLocaleOf(context);
    final ink = context.mosiColor(MosiColors.ink);
    final navy = context.mosiColor(MosiColors.navy);
    final white = context.mosiColor(MosiColors.white);
    final media = MediaQuery.of(context);

    // GeneralDialog has no Material ancestor: establish the normal text style
    // here so headings do not inherit Flutter's yellow fallback underline.
    return Material(
      type: MaterialType.transparency,
      child: Semantics(
        scopesRoute: true,
        explicitChildNodes: true,
        namesRoute: true,
        label: context.l10n.language,
        // 테두리·그림자·꼬리는 감싸는 말풍선(PlatformPopoverBubble)이 그립니다.
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: media.size.height - media.padding.vertical - 96,
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: navy,
                        shape: BoxShape.circle,
                        border: Border.all(color: ink, width: 2.5),
                      ),
                      child: Icon(Icons.language, color: white, size: 30),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: SizedBox(
                        height: LocaleModalStyle.headerHeight,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            SizedBox(
                              height: LocaleModalStyle.titleHeight,
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  context.l10n.language,
                                  maxLines: 1,
                                  softWrap: false,
                                  style: MosiFonts.sans(
                                    locale: locale,
                                    size: PlatformUiDimensions.text22,
                                    weight: FontWeight.w900,
                                    color: navy,
                                    height: 1.2,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: LocaleModalStyle.textGap),
                            SizedBox(
                              height: LocaleModalStyle.hintHeight,
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  _languageHint(context),
                                  maxLines: 1,
                                  softWrap: false,
                                  style: MosiFonts.sans(
                                    locale: locale,
                                    size: PlatformUiDimensions.text12,
                                    color: colors.textMuted,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                for (final language in AppLanguage.values) ...[
                  _LanguageRow(
                    language: language,
                    selected: language == _language,
                    saving: _saving,
                    onTap: () => _select(language),
                  ),
                  if (language != AppLanguage.values.last)
                    const SizedBox(height: 7),
                ],
                if (_error != null) ...[
                  const SizedBox(height: 11),
                  Text(
                    _error!,
                    style: MosiFonts.sans(
                      locale: locale,
                      size: PlatformUiDimensions.text12,
                      weight: FontWeight.w700,
                      color: colors.danger,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _languageHint(BuildContext context) => GameLocale.selectFor(
    Localizations.localeOf(context),
    ko: '앱에 보이는 언어를 골라요',
    en: 'Choose your app language',
    zhHans: '选择应用显示的语言',
    zhHant: '選擇應用程式顯示的語言',
  );
}

class _LanguageRow extends StatelessWidget {
  const _LanguageRow({
    required this.language,
    required this.selected,
    required this.saving,
    required this.onTap,
  });

  final AppLanguage language;
  final bool selected;
  final bool saving;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.platformColors;
    final locale = Localizations.maybeLocaleOf(context);
    final ink = context.mosiColor(MosiColors.ink);
    final navy = context.mosiColor(MosiColors.navy);
    return Semantics(
      button: true,
      selected: selected,
      label: language.label,
      child: AnimatedContainer(
        key: ValueKey('language-row-${language.name}'),
        duration: MosiMotion.state,
        curve: MosiMotion.curve,
        height: 50,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: selected ? colors.primarySoft : colors.surface,
          border: Border.all(color: ink, width: 2),
          borderRadius: BorderRadius.circular(11),
          boxShadow: selected
              ? [BoxShadow(color: ink, offset: PlatformUiEffects.shadow0x3)]
              : null,
        ),
        child: Material(
          type: MaterialType.transparency,
          child: MosiPressSink(
            child: InkWell(
              onTap: saving ? null : onTap,
              borderRadius: BorderRadius.circular(9),
              child: Row(
                children: [
                  LanguageFlag(language: language),
                  const SizedBox(width: 11),
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        language.label,
                        maxLines: 1,
                        softWrap: false,
                        style: MosiFonts.sans(
                          locale: language.locale,
                          size: PlatformUiDimensions.text15,
                          weight: FontWeight.w700,
                          color: navy,
                        ),
                      ),
                    ),
                  ),
                  if (!selected) ...[
                    const SizedBox(width: LocaleModalStyle.rowTextGap),
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerRight,
                        child: Text(
                          _languageSub(context, language),
                          maxLines: 1,
                          softWrap: false,
                          style: MosiFonts.sans(
                            locale: locale,
                            size: PlatformUiDimensions.text12,
                            color: colors.textMuted,
                          ),
                        ),
                      ),
                    ),
                  ],
                  if (selected) ...[
                    const SizedBox(width: 8),
                    Container(
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        color: colors.danger,
                        shape: BoxShape.circle,
                        border: Border.all(color: ink, width: 2),
                      ),
                      child: Icon(Icons.check, color: colors.surface, size: 18),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _languageSub(BuildContext context, AppLanguage value) {
    return switch (value) {
      AppLanguage.korean => GameLocale.selectFor(
        Localizations.localeOf(context),
        ko: '한국어',
        en: 'Korean',
        zhHans: '韩语',
        zhHant: '韓語',
      ),
      AppLanguage.english => GameLocale.selectFor(
        Localizations.localeOf(context),
        ko: '영어',
        en: 'English',
        zhHans: '英语',
        zhHant: '英語',
      ),
      AppLanguage.simplifiedChinese => GameLocale.selectFor(
        Localizations.localeOf(context),
        ko: '중국어 간체',
        en: 'Simplified Chinese',
        zhHans: '简体中文',
        zhHant: '簡體中文',
      ),
      AppLanguage.traditionalChinese => GameLocale.selectFor(
        Localizations.localeOf(context),
        ko: '중국어 번체',
        en: 'Traditional Chinese',
        zhHans: '繁体中文',
        zhHant: '繁體中文',
      ),
    };
  }
}
