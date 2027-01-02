import 'dart:async';

import 'package:flutter/material.dart';
import 'package:game_kit/mosi_ui/mosi_pressable.dart';
import 'package:game_kit/mosi_ui/mosi_text.dart';
import 'package:project00/platform/analytics/analytics_consent.dart';
import 'package:project00/platform/analytics/widgets/analytics_consent_ui.dart';
import 'package:project00/platform/home/newgui/common/lobby_canvas.dart';
import 'package:project00/platform/home/newgui/common/lobby_strings.dart';
import 'package:project00/platform/theme/lobby_modal_tokens.dart';
import 'package:project00/platform/theme/lobby_prototype_style.dart';
import 'package:project00/platform/theme/lobby_motion_tokens.dart';

/// 익명 사용 통계 동의를 바꾸고 개인정보처리방침을 여는 칸입니다.
///
/// 휴대폰 '내 정보' 시트와 태블릿 '개인정보 설정' 팝업이 함께 씁니다. 저장된
/// 동의를 읽어 보여 주고, 누르면 바로 저장합니다.
class LobbyPrivacySection extends StatefulWidget {
  const LobbyPrivacySection({
    super.key,
    this.store,
    this.tracker,
    this.statsKey,
    this.policyKey,
    this.plain = false,
  });

  final AnalyticsConsentStore? store;
  final MosigameAnalytics? tracker;
  final Key? statsKey;
  final Key? policyKey;

  /// 바깥이 이미 칸을 그렸으면 켭니다. 테두리와 바탕 없이 내용만 그립니다.
  final bool plain;

  @override
  State<LobbyPrivacySection> createState() => _LobbyPrivacySectionState();
}

class _LobbyPrivacySectionState extends State<LobbyPrivacySection> {
  late final MosigameAnalytics _tracker =
      widget.tracker ?? MosigameAnalytics.instance;

  /// 저장된 값을 읽기 전에는 null입니다. 켜짐·꺼짐을 추측해 보여 주지 않습니다.
  bool? _on;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final consent = await (widget.store ?? const AnalyticsConsentStore())
        .read();
    if (!mounted || _on != null) return;
    setState(() => _on = consent == AnalyticsConsent.granted);
  }

  Future<void> _set(bool value) async {
    setState(() => _on = value);
    await _tracker.setConsent(
      value ? AnalyticsConsent.granted : AnalyticsConsent.denied,
    );
  }

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    final locale = Localizations.maybeLocaleOf(context);
    final on = _on;
    return Container(
      padding: widget.plain
          ? EdgeInsets.zero
          : EdgeInsets.symmetric(horizontal: m.px(16), vertical: m.px(6)),
      decoration: widget.plain
          ? null
          : BoxDecoration(
              color: LobbyProtoStyle.surface,
              borderRadius: BorderRadius.circular(
                m.px(LobbySheetSpec.sectionRadius),
              ),
              border: Border.all(color: LobbyProtoStyle.border),
            ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          MosiPressable(
            onPressed: on == null ? null : () => unawaited(_set(!on)),
            semanticLabel: PhoneAccountText.stats,
            builder: (context, pressed) => Semantics(
              toggled: on ?? false,
              child: ConstrainedBox(
                key: widget.statsKey,
                constraints: BoxConstraints(minHeight: m.px(68)),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          MosiText(
                            PhoneAccountText.stats,
                            style: LobbyProtoStyle.text(
                              m.px(widget.plain ? 19 : LobbySheetSpec.rowTitle),
                              weight: FontWeight.w900,
                              locale: locale,
                            ),
                          ),
                          SizedBox(height: m.px(3)),
                          MosiText(
                            switch (on) {
                              null => '',
                              true => PhoneAccountText.statsOn,
                              false => PhoneAccountText.statsOff,
                            },
                            style: LobbyProtoStyle.text(
                              m.px(
                                widget.plain ? 15 : LobbySheetSpec.labelText,
                              ),
                              weight: FontWeight.w500,
                              color: LobbyProtoStyle.textMuted,
                              locale: locale,
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(width: m.px(12)),
                    if (on != null) LobbySwitch(on: on),
                  ],
                ),
              ),
            ),
          ),
          Divider(height: 1, color: LobbyProtoStyle.primaryA(.1)),
          LobbyRowButton(
            key: widget.policyKey,
            label: PhoneAccountText.policy,
            large: widget.plain,
            onTap: () => showAnalyticsPrivacyPolicy(context),
          ),
        ],
      ),
    );
  }
}

/// 오른쪽 화살표가 있는 한 줄 단추입니다(처리방침·로그아웃).
class LobbyRowButton extends StatelessWidget {
  const LobbyRowButton({
    super.key,
    required this.label,
    required this.onTap,
    this.large = false,
  });

  final String label;
  final VoidCallback onTap;

  /// 휴대폰 설정처럼 큰 글자를 쓰는 화면인지입니다.
  final bool large;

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
              child: MosiText(
                label,
                style: LobbyProtoStyle.text(
                  m.px(large ? 19 : LobbySheetSpec.bodyText),
                  weight: large ? FontWeight.w900 : FontWeight.w700,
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
class LobbySwitch extends StatelessWidget {
  const LobbySwitch({super.key, required this.on});

  final bool on;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    final reduce = MediaQuery.disableAnimationsOf(context);
    final duration = reduce ? Duration.zero : LobbyMotion.swap;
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
