import 'package:flutter/material.dart';
import 'package:game_kit/mosi_ui/mosi_pressable.dart';
import 'package:game_kit/mosi_ui/mosi_text.dart';
import 'package:project00/platform/auth/legal/signup_terms.dart';
import 'package:project00/platform/home/newgui/common/lobby_canvas.dart';
import 'package:project00/platform/home/newgui/common/lobby_modal.dart';
import 'package:project00/platform/home/newgui/common/lobby_strings.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_lobby_steps.dart';
import 'package:project00/platform/theme/lobby_prototype_style.dart';

/// 약관 전문을 아래에서 올라오는 창으로 보여 줍니다.
class PhoneLegalSheet extends StatelessWidget {
  const PhoneLegalSheet({
    super.key,
    required this.document,
    required this.onClose,
    required this.onAgree,
  });

  final LegalDocument document;
  final VoidCallback onClose;
  final VoidCallback onAgree;

  @override
  Widget build(BuildContext context) => Stack(
    children: <Widget>[
      Positioned.fill(
        child: GestureDetector(
          onTap: onClose,
          child: ColoredBox(color: LobbyProtoStyle.modalScrim),
        ),
      ),
      Align(
        alignment: Alignment.bottomCenter,
        child: LobbyModalSheetMotion(
          child: PhoneLegalCard(
            document: document,
            onClose: onClose,
            onAgree: onAgree,
          ),
        ),
      ),
    ],
  );
}

/// 화면 위에 약관 전문을 엽니다. '확인하고 동의하기'를 누르면 true입니다.
Future<bool?> showPhoneLegalSheet(
  BuildContext context,
  LegalDocument document,
) => showLobbySheet<bool>(
  context: context,
  builder: (sheetContext) => LobbyModalScope(
    builder: (context, metrics, _) => LobbyMetricsScope(
      metrics: metrics,
      child: Material(
        type: MaterialType.transparency,
        child: PhoneLegalCard(
          document: document,
          onClose: () => Navigator.of(sheetContext).pop(),
          onAgree: () => Navigator.of(sheetContext).pop(true),
        ),
      ),
    ),
  ),
);

/// 약관 전문을 담은 흰 창입니다.
class PhoneLegalCard extends StatelessWidget {
  const PhoneLegalCard({
    super.key,
    required this.document,
    required this.onClose,
    required this.onAgree,
  });

  final LegalDocument document;
  final VoidCallback onClose;
  final VoidCallback onAgree;

  /// 화면 높이에서 창이 차지하는 가장 큰 비율입니다.
  static const double _maxHeightFactor = .86;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    final locale = Localizations.maybeLocaleOf(context);
    TextStyle body(double size, {FontWeight weight = FontWeight.w400}) =>
        LobbyProtoStyle.text(
          m.px(size),
          weight: weight,
          height: 1.6,
          color: weight == FontWeight.w400
              ? LobbyProtoStyle.textBody
              : LobbyProtoStyle.ink,
          locale: locale,
        );
    return Container(
      width: double.infinity,
      constraints: BoxConstraints(maxHeight: m.size.height * _maxHeightFactor),
      padding: EdgeInsets.fromLTRB(m.px(20), m.px(14), m.px(20), m.px(34)),
      decoration: BoxDecoration(
        color: LobbyProtoStyle.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(m.px(32))),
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
        crossAxisAlignment: CrossAxisAlignment.stretch,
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
            children: <Widget>[
              Expanded(
                child: MosiText(
                  document.title,
                  style: LobbyProtoStyle.text(
                    m.px(22),
                    weight: FontWeight.w900,
                    locale: locale,
                  ),
                ),
              ),
              MosiPressable(
                key: const ValueKey('legal-document-close'),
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
            <String>[
              PhoneLobbyText.effectiveFrom(document.effectiveDate),
              if (document.isDraft) PhoneLobbyText.legalDraft,
            ].join(' · '),
            style: LobbyProtoStyle.text(
              m.px(13),
              color: LobbyProtoStyle.textSubtle,
              locale: locale,
            ),
          ),
          SizedBox(height: m.px(10)),
          Flexible(
            child: ListView(
              key: const ValueKey('legal-document-body'),
              shrinkWrap: true,
              padding: EdgeInsets.symmetric(vertical: m.px(6)),
              children: <Widget>[
                if (document.intro != null) ...<Widget>[
                  MosiText(document.intro!, style: body(14)),
                  SizedBox(height: m.px(14)),
                ],
                for (final (heading, text) in document.sections) ...<Widget>[
                  MosiText(heading, style: body(15, weight: FontWeight.w700)),
                  SizedBox(height: m.px(4)),
                  MosiText(text, style: body(14)),
                  SizedBox(height: m.px(16)),
                ],
              ],
            ),
          ),
          SizedBox(height: m.px(12)),
          PhonePrimaryButton(
            key: const ValueKey('legal-document-agree'),
            label: PhoneLobbyText.legalAgree,
            onPressed: onAgree,
          ),
        ],
      ),
    );
  }
}
