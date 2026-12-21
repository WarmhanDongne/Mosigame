import 'package:project00/platform/theme/platform_theme.dart';
import 'package:project00/platform/theme/platform_ui_dimensions.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:project00/platform/analytics/analytics_consent.dart';
import 'package:project00/platform/localization/platform_localizations.dart';

/// 모으는 정보를 묶음별로 보여 줍니다(동의 팝업 A안).
const _analyticsGroups = <(String, List<String>)>[
  ('기기·앱', ['앱 실행과 이용 시간, 기기 종류·OS·앱 버전']),
  ('방', ['방 생성·입장 성공 여부']),
  ('게임', ['게임 시작·종료·중도 종료·다시 하기', '게임 이용 시간과 참가 인원']),
  ('도움말', ['튜토리얼과 룰북 이용']),
];

/// 개인정보처리방침의 항목입니다. 보호책임자·시행일은 확정되면 추가합니다.
const _privacySections = <(String, String)>[
  (
    '1. 수집하는 정보',
    '위의 익명 사용 통계만 수집합니다. 닉네임·UID·방 코드·카드 내용은 '
        '포함하지 않습니다.',
  ),
  (
    '2. 수집 및 이용 목적',
    '수집한 정보는 익명 사용 통계로서 게임과 서비스의 사용성 개선에 '
        '이용하며, 게임별 이용 현황과 이탈 구간 분석에 활용합니다. '
        'Firebase Analytics로 처리합니다.',
  ),
  (
    '3. 보유 및 이용 기간',
    '개별 이벤트 데이터는 수집일로부터 최대 14개월간 보관하며, 기간이 '
        '지나면 복구할 수 없는 방법으로 파기합니다.',
  ),
  (
    '4. 동의를 거부할 권리',
    '동의한 경우에만 익명 통계를 전송합니다. 동의하지 않아도 모든 게임과 '
        '기능을 똑같이 이용할 수 있습니다.',
  ),
  (
    '5. 동의 철회',
    '프로필에서 언제든지 철회하거나 다시 동의할 수 있으며, 철회한 뒤에는 '
        '통계를 전송하지 않습니다.',
  ),
];

/// 최초 선택을 받는 시안 모달입니다(디자인 캔버스 '통계 동의 팝업 · A안').
///
/// 개인정보처리방침을 누르면 같은 카드 안에서 화면 안 전환으로 방침이
/// 열리고, 돌아가기로 다시 동의 화면이 됩니다.
class AnalyticsConsentDialog extends StatefulWidget {
  const AnalyticsConsentDialog({super.key});

  @override
  State<AnalyticsConsentDialog> createState() => _AnalyticsConsentDialogState();

  static void _showPrivacy(BuildContext context) {
    final phone = MediaQuery.sizeOf(context).shortestSide < 600;
    showMosiDialog<void>(
      context: context,
      builder: (dialogContext) => MosiDialogFrame(
        width: phone ? 340 : 560,
        padding: EdgeInsets.all(phone ? 20 : 26),
        radius: 22,
        shadowOffset: 8,
        semanticLabel: '개인정보처리방침',
        child: _PrivacyPolicyView(
          phone: phone,
          onClose: () => Navigator.of(dialogContext).pop(),
        ),
      ),
    );
  }
}

class _AnalyticsConsentDialogState extends State<AnalyticsConsentDialog> {
  bool _policy = false;

  @override
  Widget build(BuildContext context) {
    final phone = MediaQuery.sizeOf(context).shortestSide < 600;
    return MosiDialogFrame(
      width: phone ? 340 : 560,
      padding: EdgeInsets.fromLTRB(phone ? 20 : 32, 26, phone ? 20 : 32, 26),
      radius: 22,
      shadowOffset: 8,
      semanticLabel: '익명 사용 통계 동의',
      child: AnimatedSize(
        duration: MosiMotion.of(context, MosiTransitions.swap),
        curve: MosiMotion.curve,
        alignment: Alignment.topCenter,
        child: MosiSwap(
          forward: _policy,
          child: _policy
              ? _PrivacyPolicyView(
                  key: const ValueKey('analytics-policy'),
                  phone: phone,
                  onBack: () => setState(() => _policy = false),
                )
              : _ConsentView(
                  key: const ValueKey('analytics-consent'),
                  phone: phone,
                  onOpenPolicy: () => setState(() => _policy = true),
                ),
        ),
      ),
    );
  }
}

class _ConsentView extends StatelessWidget {
  const _ConsentView({
    super.key,
    required this.phone,
    required this.onOpenPolicy,
  });

  final bool phone;
  final VoidCallback onOpenPolicy;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.maybeLocaleOf(context);
    final navy = context.mosiColor(MosiColors.navy);
    final ink = context.mosiColor(MosiColors.ink);
    final muted = context.mosiColor(MosiColors.muted);
    final violet = context.mosiColor(MosiColors.violet);
    final white = context.mosiColor(MosiColors.white);
    final lime = context.mosiColor(MosiColors.lime);
    final colors = context.platformColors;
    final lilacLine = colors.border;
    final listGround = colors.primarySoft;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Container(
              width: phone ? 44 : 52,
              height: phone ? 44 : 52,
              decoration: BoxDecoration(
                color: lime,
                shape: BoxShape.circle,
                border: Border.all(color: ink, width: 3),
              ),
              child: Icon(
                Icons.bar_chart_rounded,
                size: phone ? 22 : 26,
                color: ink,
              ),
            ),
            SizedBox(width: phone ? 12 : 14),
            Expanded(
              child: Text(
                '모시겜을 함께 개선해 주세요',
                maxLines: 2,
                style: MosiFonts.sans(
                  locale: locale,
                  size: phone ? 20 : 25,
                  weight: FontWeight.w700,
                  color: navy,
                  height: 1.3,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        DecoratedBox(
          decoration: BoxDecoration(
            color: listGround,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: ink, width: 2.5),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (index, (group, items)) in _analyticsGroups.indexed)
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: phone ? 12 : 16,
                    vertical: phone ? 9 : 11,
                  ),
                  decoration: index == _analyticsGroups.length - 1
                      ? null
                      : BoxDecoration(
                          border: Border(
                            bottom: BorderSide(color: lilacLine, width: 2),
                          ),
                        ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: phone ? 48 : 56,
                        child: Text(
                          group,
                          maxLines: 1,
                          softWrap: false,
                          style: MosiFonts.sans(
                            locale: locale,
                            size: phone ? 12 : 14,
                            weight: FontWeight.w700,
                            color: violet,
                            height: phone ? 1.7 : 1.72,
                          ),
                        ),
                      ),
                      SizedBox(width: phone ? 10 : 16),
                      Expanded(
                        child: Text(
                          mosiKeepWords(items.join('\n')),
                          style: MosiFonts.sans(
                            locale: locale,
                            size: phone ? 14 : 16,
                            weight: FontWeight.w600,
                            color: navy,
                            height: 1.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 4,
          children: [
            Text(
              '개별 이벤트 데이터는 최대 14개월 보관돼요',
              style: MosiFonts.sans(
                locale: locale,
                size: phone ? 12 : 13,
                color: muted,
              ),
            ),
            Text(
              '·',
              style: MosiFonts.sans(locale: locale, size: 13, color: muted),
            ),
            MosiPressSink(
              child: GestureDetector(
                key: const ValueKey('analytics-open-policy'),
                behavior: HitTestBehavior.opaque,
                onTap: onOpenPolicy,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Text(
                    '개인정보처리방침',
                    style: MosiFonts.sans(
                      locale: locale,
                      size: phone ? 12 : 13,
                      weight: FontWeight.w700,
                      color: violet,
                    ).copyWith(decoration: TextDecoration.underline),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: MosiButton(
                label: '동의하지 않기',
                background: white,
                height: phone ? 50 : 58,
                fontSize: phone ? 15 : 17,
                expand: true,
                onPressed: () => Navigator.of(context).pop(false),
              ),
            ),
            SizedBox(width: phone ? 10 : 14),
            Expanded(
              child: MosiButton(
                label: '동의',
                height: phone ? 50 : 58,
                fontSize: phone ? 15 : 17,
                expand: true,
                onPressed: () => Navigator.of(context).pop(true),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// 개인정보처리방침 본문입니다. 동의 팝업 안([onBack])과 프로필의 안내
/// 버튼([onClose]) 두 곳에서 씁니다.
class _PrivacyPolicyView extends StatelessWidget {
  const _PrivacyPolicyView({
    super.key,
    required this.phone,
    this.onBack,
    this.onClose,
  });

  final bool phone;
  final VoidCallback? onBack;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.maybeLocaleOf(context);
    final navy = context.mosiColor(MosiColors.navy);
    final ink2 = context.mosiColor(MosiColors.ink2);
    final violet = context.mosiColor(MosiColors.violet);
    final white = context.mosiColor(MosiColors.white);
    final maxBody = MediaQuery.sizeOf(context).height * (phone ? .5 : .46);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            if (onBack != null) ...[
              MosiButton(
                label: '← 돌아가기',
                background: white,
                height: 44,
                fontSize: phone ? 13 : 15,
                onPressed: onBack,
              ),
              const SizedBox(width: 12),
            ],
            Expanded(
              child: Text(
                '개인정보처리방침',
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.ellipsis,
                style: MosiFonts.sans(
                  locale: locale,
                  size: phone ? 18 : 22,
                  weight: FontWeight.w700,
                  color: navy,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxBody),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (index, (title, body)) in _privacySections.indexed)
                  Padding(
                    padding: EdgeInsets.only(top: index == 0 ? 0 : 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: MosiFonts.sans(
                            locale: locale,
                            size: phone ? 13 : 14,
                            weight: FontWeight.w700,
                            color: violet,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          mosiKeepWords(body),
                          style: MosiFonts.sans(
                            locale: locale,
                            size: phone ? 13 : 14,
                            color: ink2,
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
        if (onClose != null) ...[
          const SizedBox(height: 16),
          MosiButton(
            label: context.l10n.close,
            height: PlatformUiDimensions.buttonHeight46,
            expand: true,
            onPressed: onClose,
          ),
        ],
      ],
    );
  }
}

/// 실제 앱의 Home 위에 최초 동의 모달을 한 번만 띄우는 게이트입니다.
class AnalyticsConsentGate extends StatefulWidget {
  const AnalyticsConsentGate({
    super.key,
    required this.child,
    this.enabled = true,
    this.tracker,
    this.store,
  });

  final Widget child;
  final bool enabled;
  final MosigameAnalytics? tracker;
  final AnalyticsConsentStore? store;

  @override
  State<AnalyticsConsentGate> createState() => _AnalyticsConsentGateState();
}

class _AnalyticsConsentGateState extends State<AnalyticsConsentGate> {
  late final MosigameAnalytics _tracker =
      widget.tracker ?? MosigameAnalytics.instance;
  late final AnalyticsConsentStore _store =
      widget.store ?? const AnalyticsConsentStore();
  bool _dialogOpen = false;

  @override
  void initState() {
    super.initState();
    if (!widget.enabled) {
    } else {
      unawaited(_load());
    }
  }

  Future<void> _load() async {
    final consent = await _store.read();
    if (!mounted) return;
    if (consent == AnalyticsConsent.unknown) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_openDialog());
      });
    } else if (_tracker.consent != consent) {
      await _tracker.setConsent(consent);
    }
  }

  Future<void> _openDialog() async {
    if (_dialogOpen || !mounted) return;
    _dialogOpen = true;
    final agreed = await showMosiDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const AnalyticsConsentDialog(),
    );
    _dialogOpen = false;
    final consent = agreed == true
        ? AnalyticsConsent.granted
        : AnalyticsConsent.denied;
    await _tracker.setConsent(consent);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// 프로필 메뉴에서 동의를 확인·변경하는 시안형 설정 행입니다.
class AnalyticsConsentSettingsRow extends StatefulWidget {
  const AnalyticsConsentSettingsRow({
    super.key,
    this.compact = false,
    this.tracker,
    this.store,
  });

  final bool compact;
  final MosigameAnalytics? tracker;
  final AnalyticsConsentStore? store;

  @override
  State<AnalyticsConsentSettingsRow> createState() =>
      _AnalyticsConsentSettingsRowState();
}

class _AnalyticsConsentSettingsRowState
    extends State<AnalyticsConsentSettingsRow> {
  late final MosigameAnalytics _tracker =
      widget.tracker ?? MosigameAnalytics.instance;
  bool _loading = true;
  bool _initializing = true;
  AnalyticsConsent _consent = AnalyticsConsent.unknown;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final consent = await (widget.store ?? const AnalyticsConsentStore())
        .read();
    if (!mounted) return;
    setState(() {
      _consent = consent;
      _loading = false;
      _initializing = false;
    });
  }

  Future<void> _set(bool value) async {
    final consent = value ? AnalyticsConsent.granted : AnalyticsConsent.denied;
    setState(() {
      _consent = consent;
      _loading = true;
    });
    await _tracker.setConsent(consent);
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = _consent == AnalyticsConsent.granted;
    final colors = MosiColorTheme.of(context);
    final violet = context.mosiColor(MosiColors.violet);
    final navy = context.mosiColor(MosiColors.navy);
    final muted = context.mosiColor(MosiColors.muted);
    final white = context.mosiColor(MosiColors.white);
    final text = enabled ? '개선을 위해 익명 통계를 보내고 있어요' : '익명 통계를 보내지 않아요';
    return Semantics(
      container: true,
      label: '익명 사용 통계',
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: widget.compact ? 12 : 16,
          vertical: widget.compact ? 9 : 12,
        ),
        child: Row(
          children: [
            Icon(
              Icons.bar_chart_rounded,
              size: widget.compact ? 20 : 24,
              color: violet,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        '익명 사용 통계',
                        style: MosiFonts.sans(
                          size: widget.compact ? 13 : 15,
                          weight: FontWeight.w700,
                          color: navy,
                        ),
                      ),
                      const SizedBox(width: 4),
                      MosiPressSink(
                        child: InkWell(
                          onTap: () =>
                              AnalyticsConsentDialog._showPrivacy(context),
                          child: Icon(
                            Icons.info_outline_rounded,
                            size: widget.compact ? 15 : 17,
                            color: muted,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    text,
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.ellipsis,
                    style: MosiFonts.sans(
                      size: widget.compact ? 10 : 11,
                      color: muted,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            if (_initializing)
              const SizedBox(width: 59, height: 32)
            else
              Switch.adaptive(
                key: const ValueKey('analytics-consent-toggle'),
                value: enabled,
                onChanged: _loading ? null : _set,
                // 동의 상태는 성공 의미 색상으로 표시합니다. 시즌 primary를
                // 재사용하면 크리스마스 등에서 on 상태가 빨간색으로 바뀝니다.
                activeTrackColor: colors.success,
                inactiveTrackColor: violet.withValues(alpha: 0.38),
                activeThumbColor: white,
                inactiveThumbColor: white,
              ),
          ],
        ),
      ),
    );
  }
}
