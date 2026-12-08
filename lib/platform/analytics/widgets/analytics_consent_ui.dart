import 'dart:async';

import 'package:flutter/material.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:project00/platform/analytics/analytics_consent.dart';
import 'package:project00/platform/localization/platform_localizations.dart';

const _analyticsBody = '익명 사용 통계를 보내주시면 게임과 사용성을 개선하는 데 활용해요.';
const _analyticsItems =
    '앱 실행과 이용 시간, 기기 종류·OS·앱 버전\n'
    '방 생성·입장 성공 여부\n'
    '게임 시작·종료·중도 종료·다시 하기\n'
    '게임 이용 시간과 참가 인원\n'
    '튜토리얼과 룰북 이용';

/// 최초 선택을 받는 시안 모달입니다. 휴대폰·태블릿 모두 같은 구성으로
/// 쓰되, 화면 폭에 따라 카드 폭과 글자 크기만 조정합니다.
class AnalyticsConsentDialog extends StatelessWidget {
  const AnalyticsConsentDialog({super.key});

  @override
  Widget build(BuildContext context) {
    final tablet = MediaQuery.sizeOf(context).shortestSide >= 600;
    return MosiDialogFrame(
      width: tablet ? 500 : 340,
      padding: EdgeInsets.fromLTRB(tablet ? 30 : 22, 26, tablet ? 30 : 22, 20),
      radius: 22,
      shadowOffset: 9,
      semanticLabel: '익명 사용 통계 동의',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '모시겜을 함께 개선해 주세요',
            textAlign: TextAlign.center,
            style: MosiFonts.sans(
              locale: Localizations.maybeLocaleOf(context),
              size: tablet ? 24 : 20,
              weight: FontWeight.w900,
              color: MosiColors.navy,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            _analyticsBody,
            textAlign: TextAlign.center,
            style: MosiFonts.sans(
              locale: Localizations.maybeLocaleOf(context),
              size: tablet ? 15 : 13,
              color: MosiColors.muted,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFF1F4E8),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFD5E7B8), width: 1.5),
            ),
            child: Text(
              _analyticsItems,
              style: MosiFonts.sans(
                locale: Localizations.maybeLocaleOf(context),
                size: tablet ? 14 : 12,
                color: MosiColors.navy,
                height: 1.7,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            '수집한 통계는 14개월 뒤 삭제돼요.',
            textAlign: TextAlign.center,
            style: MosiFonts.sans(
              locale: Localizations.maybeLocaleOf(context),
              size: tablet ? 13 : 11,
              color: MosiColors.muted,
            ),
          ),
          const SizedBox(height: 14),
          TextButton(
            onPressed: () => _showPrivacy(context),
            child: Text(
              '개인정보처리방침 보기',
              style: MosiFonts.sans(
                locale: Localizations.maybeLocaleOf(context),
                size: tablet ? 13 : 12,
                color: MosiColors.violet,
                weight: FontWeight.w700,
              ).copyWith(decoration: TextDecoration.underline),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: MosiButton(
                  label: '동의하지 않기',
                  background: MosiColors.white,
                  borderWidth: 2,
                  height: tablet ? 52 : 46,
                  fontSize: tablet ? 15 : 13,
                  expand: true,
                  onPressed: () => Navigator.of(context).pop(false),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: MosiButton(
                  label: '동의',
                  height: tablet ? 52 : 46,
                  fontSize: tablet ? 15 : 13,
                  expand: true,
                  onPressed: () => Navigator.of(context).pop(true),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  static void _showPrivacy(BuildContext context) {
    final phone = MediaQuery.sizeOf(context).shortestSide < 600;
    showMosiDialog<void>(
      context: context,
      builder: (dialogContext) => MosiDialogFrame(
        width: phone ? 340 : 420,
        padding: EdgeInsets.all(phone ? 20 : 22),
        radius: 16,
        shadowOffset: 8,
        semanticLabel: '개인정보처리방침',
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '개인정보처리방침',
              style: MosiFonts.sans(
                size: 20,
                weight: FontWeight.w800,
                color: MosiColors.navy,
              ),
            ),
            const SizedBox(height: 12),
            MosiBalancedText(
              '동의한 경우에만 익명 통계를 전송합니다. '
              'Firebase Analytics로 게임 개선에 활용합니다. '
              '닉네임·UID·방 코드·카드 내용은 포함하지 않습니다. '
              '프로필에서 언제든지 철회할 수 있습니다.',
              maxLines: 4,
              style: MosiFonts.sans(
                size: 13,
                color: MosiColors.muted,
                height: 1.6,
              ),
            ),
            const SizedBox(height: 16),
            MosiButton(
              label: context.l10n.close,
              height: 46,
              expand: true,
              onPressed: () => Navigator.of(dialogContext).pop(),
            ),
          ],
        ),
      ),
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
  });

  final bool compact;
  final MosigameAnalytics? tracker;

  @override
  State<AnalyticsConsentSettingsRow> createState() =>
      _AnalyticsConsentSettingsRowState();
}

class _AnalyticsConsentSettingsRowState
    extends State<AnalyticsConsentSettingsRow> {
  late final MosigameAnalytics _tracker =
      widget.tracker ?? MosigameAnalytics.instance;
  bool _loading = true;
  AnalyticsConsent _consent = AnalyticsConsent.unknown;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final consent = await const AnalyticsConsentStore().read();
    if (!mounted) return;
    setState(() {
      _consent = consent;
      _loading = false;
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
              color: MosiColors.violet,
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
                          color: MosiColors.navy,
                        ),
                      ),
                      const SizedBox(width: 4),
                      InkWell(
                        onTap: () =>
                            AnalyticsConsentDialog._showPrivacy(context),
                        child: Icon(
                          Icons.info_outline_rounded,
                          size: widget.compact ? 15 : 17,
                          color: MosiColors.muted,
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
                      color: MosiColors.muted,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Switch.adaptive(
              key: const ValueKey('analytics-consent-toggle'),
              value: enabled,
              onChanged: _loading ? null : _set,
              // 로비의 보라색을 트랙에 사용하고, 상태와 무관하게 손잡이는
              // 흰색으로 유지해 작은 화면에서도 명확하게 보이도록 합니다.
              activeTrackColor: MosiColors.violet,
              inactiveTrackColor: MosiColors.violet.withValues(alpha: 0.38),
              activeThumbColor: MosiColors.white,
              inactiveThumbColor: MosiColors.white,
            ),
          ],
        ),
      ),
    );
  }
}
