import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:project00/platform/home/store/widgets/store_purchase_flow.dart';
import 'package:project00/preview/seasonal_store_preview.dart';
import 'package:project00/platform/theme/platform_theme.dart';
import 'package:project00/platform/theme/seasonal_theme_schedule.dart';
import 'package:project00/platform/theme/special_day_theme.dart';
import 'package:project00/platform/theme/special_day_theme_widgets.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  runApp(const StorePurchaseFlowPreview());
}

/// ZIP의 구매 확인 → 결제 중 → 완료 연출을 모의 결제로 확인합니다.
/// 실제 앱의 결제 게이트웨이는 여전히 비활성입니다.
class StorePurchaseFlowPreview extends StatefulWidget {
  const StorePurchaseFlowPreview({super.key});

  @override
  State<StorePurchaseFlowPreview> createState() =>
      _StorePurchaseFlowPreviewState();
}

class _StorePurchaseFlowPreviewState extends State<StorePurchaseFlowPreview> {
  String season = 'christmas';
  bool visible = true;
  bool failPayment = false;
  int revision = 0;

  SpecialDayThemeData get theme => SpecialDayThemeData.fromMap({
    'id': season,
    'enabled': true,
    'colors': SeasonalThemeSchedule.palette[season],
  });

  void _reopen() => setState(() {
    revision++;
    visible = true;
  });

  @override
  Widget build(BuildContext context) => SpecialDayThemeScope(
    data: theme,
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: PlatformTheme.light(specialDayTheme: theme),
      home: Builder(
        builder: (context) {
          return Scaffold(
            body: Stack(
              children: [
                Positioned.fill(
                  child: SeasonalStorePreview(
                    key: ValueKey('purchase-store-$season'),
                    initialSelectedId: season,
                    showMenu: false,
                  ),
                ),
                if (!visible)
                  Center(
                    child: FilledButton(
                      onPressed: _reopen,
                      child: const Text('구매 화면 다시 보기'),
                    ),
                  ),
                if (visible)
                  Positioned.fill(
                    child: StorePurchaseFlow(
                      key: ValueKey('purchase-$revision'),
                      title: '일레븐',
                      details: '20분 · 3~8명',
                      listPrice: '₩5,900',
                      salePrice: '₩4,130',
                      discount: '할인 30%',
                      discountAmount: '−₩1,770',
                      coverAsset:
                          'assets/images/seasonal/eleven_purchase_preview.svg',
                      onPay: () async {
                        await Future<void>.delayed(
                          const Duration(milliseconds: 900),
                        );
                        return !failPayment;
                      },
                      onClose: () => setState(() => visible = false),
                      onPlay: () => setState(() => visible = false),
                    ),
                  ),
                Positioned(
                  right: 8,
                  top: 80,
                  child: PopupMenuButton<String>(
                    key: const ValueKey('purchase-preview-menu'),
                    tooltip: '구매 미리보기 설정',
                    onSelected: (value) => setState(() {
                      if (value == 'retry') {
                        failPayment = !failPayment;
                      } else {
                        season = value;
                      }
                      revision++;
                      visible = true;
                    }),
                    itemBuilder: (_) => [
                      const PopupMenuItem(
                        value: 'christmas',
                        child: Text('크리스마스'),
                      ),
                      const PopupMenuItem(
                        value: 'halloween',
                        child: Text('할로윈'),
                      ),
                      const PopupMenuItem(value: 'new-year', child: Text('새해')),
                      PopupMenuItem(
                        value: 'retry',
                        child: Text(failPayment ? '결제 성공 보기' : '결제 실패 보기'),
                      ),
                    ],
                    child: const CircleAvatar(radius: 18, child: Text('≡')),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    ),
  );
}
