import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:project00/platform/theme/platform_paints.dart';
import 'package:project00/platform/theme/platform_theme.dart';
import 'package:project00/platform/theme/platform_ui_dimensions.dart';
import 'package:project00/platform/theme/platform_ui_effects.dart';

/// 결제 SDK와 분리된 구매 확인 화면입니다. 성공 표시는 [onPay]가 서버 검증을
/// 마치고 true를 반환했을 때만 사용합니다.
class StorePurchaseFlow extends StatefulWidget {
  const StorePurchaseFlow({
    super.key,
    required this.title,
    required this.details,
    required this.listPrice,
    required this.salePrice,
    required this.discount,
    required this.discountAmount,
    required this.coverAsset,
    required this.onPay,
    required this.onClose,
    required this.onPlay,
  });

  final String title;
  final String details;
  final String listPrice;
  final String salePrice;
  final String discount;
  final String discountAmount;
  final String coverAsset;
  final Future<bool> Function() onPay;
  final VoidCallback onClose;
  final VoidCallback onPlay;

  @override
  State<StorePurchaseFlow> createState() => _StorePurchaseFlowState();
}

enum _PurchaseStep { confirm, paying, done, failed }

class _StorePurchaseFlowState extends State<StorePurchaseFlow> {
  _PurchaseStep step = _PurchaseStep.confirm;

  Future<void> _pay() async {
    if (step == _PurchaseStep.paying) return;
    setState(() => step = _PurchaseStep.paying);
    try {
      final verified = await widget.onPay();
      if (mounted) {
        setState(
          () => step = verified ? _PurchaseStep.done : _PurchaseStep.failed,
        );
      }
    } catch (_) {
      if (mounted) setState(() => step = _PurchaseStep.failed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.platformColors;
    final ink = PlatformPaints.resolve(
      MosiColorTheme.of(context),
      MosiColors.ink,
    );
    final navy = PlatformPaints.resolve(
      MosiColorTheme.of(context),
      MosiColors.navy,
    );
    final accent = colors.primary;
    return ColoredBox(
      color: PlatformPaints.navyAlpha66,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: colors.surface,
                border: Border.all(color: ink, width: 3),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(color: ink, offset: PlatformUiEffects.shadow0x8),
                ],
              ),
              child: switch (step) {
                _PurchaseStep.confirm => _confirm(context, navy, ink, accent),
                _PurchaseStep.paying => _paying(context, navy, accent),
                _PurchaseStep.done => _done(context, navy, ink, accent),
                _PurchaseStep.failed => _failed(context, navy, ink, accent),
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _confirm(BuildContext context, Color navy, Color ink, Color accent) {
    final colors = context.platformColors;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '이 게임을 구매할까요?',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            color: navy,
          ),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: colors.surfaceMuted,
            border: Border.all(color: ink, width: 2),
            borderRadius: BorderRadius.circular(11),
          ),
          child: Row(
            children: [
              SizedBox(
                width: 48,
                height: 62,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: SvgPicture.asset(widget.coverAsset, fit: BoxFit.cover),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.title,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: navy,
                      ),
                    ),
                    Text(
                      widget.details,
                      style: TextStyle(fontSize: 13, color: colors.textMuted),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    widget.listPrice,
                    style: TextStyle(
                      fontSize: 12,
                      decoration: TextDecoration.lineThrough,
                      color: colors.textMuted,
                    ),
                  ),
                  Text(
                    widget.salePrice,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: accent,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [Text(widget.discount), Text(widget.discountAmount)],
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              '결제 금액',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            Text(
              widget.salePrice,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
          ],
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(
              child: _button(
                context,
                '취소',
                colors.surface,
                navy,
                widget.onClose,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 2,
              child: _button(
                context,
                '${widget.salePrice} 결제하기',
                accent,
                colors.surface,
                _pay,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _paying(BuildContext context, Color navy, Color accent) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 26),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 56,
          height: 56,
          child: Center(child: MosiLoadingDots(color: accent, size: 11)),
        ),
        const SizedBox(height: 16),
        Text(
          '결제 중…',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: navy,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          '창을 닫지 말고 잠시만 기다려 주세요',
          style: TextStyle(
            fontSize: 13,
            color: context.platformColors.textMuted,
          ),
        ),
      ],
    ),
  );

  Widget _done(BuildContext context, Color navy, Color ink, Color accent) =>
      Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 8),
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: context.platformColors.success,
              border: Border.all(color: ink, width: 3),
            ),
            child: Icon(Icons.check, color: navy, size: 34),
          ),
          const SizedBox(height: 14),
          Text(
            '구매 완료!',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: navy,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '${widget.title}이 보유 게임에 추가됐어요',
            style: TextStyle(
              fontSize: 14,
              color: context.platformColors.textMuted,
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: _button(
                  context,
                  '상점으로',
                  context.platformColors.surface,
                  navy,
                  widget.onClose,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _button(
                  context,
                  '바로 플레이',
                  accent,
                  context.platformColors.surface,
                  widget.onPlay,
                ),
              ),
            ],
          ),
        ],
      );

  Widget _failed(BuildContext context, Color navy, Color ink, Color accent) =>
      Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.error_outline,
            color: context.platformColors.danger,
            size: 48,
          ),
          const SizedBox(height: 12),
          Text(
            '결제를 완료하지 못했어요',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: navy,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _button(
                  context,
                  '상점으로',
                  context.platformColors.surface,
                  navy,
                  widget.onClose,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _button(
                  context,
                  '다시 시도',
                  accent,
                  context.platformColors.surface,
                  () => setState(() => step = _PurchaseStep.confirm),
                ),
              ),
            ],
          ),
        ],
      );

  Widget _button(
    BuildContext context,
    String label,
    Color background,
    Color foreground,
    VoidCallback action,
  ) => MosiButton(
    label: label,
    onPressed: action,
    background: background,
    foreground: foreground,
    borderColor: PlatformPaints.resolve(
      MosiColorTheme.of(context),
      MosiColors.ink,
    ),
    height: PlatformUiDimensions.buttonHeight52,
    fontSize: PlatformUiDimensions.buttonFontSize16,
    radius: PlatformUiDimensions.buttonRadius8,
    shadowOffset: PlatformUiDimensions.buttonShadowOffset3,
    expand: true,
  );
}
