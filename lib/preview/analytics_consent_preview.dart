import 'package:flutter/material.dart';
import 'package:project00/platform/analytics/analytics_consent.dart';
import 'package:project00/platform/analytics/widgets/analytics_consent_ui.dart';

final _previewStore = AnalyticsConsentStore(
  accountScope: () => 'analytics-preview-account',
);
final _previewTracker = MosigameAnalytics(
  store: _previewStore,
  useFirebase: false,
);

void main() => runApp(const AnalyticsConsentPreview());

Widget buildAnalyticsConsentPreview() => const AnalyticsConsentPreview();

class AnalyticsConsentPreview extends StatelessWidget {
  const AnalyticsConsentPreview({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: AnalyticsConsentGate(
        tracker: _previewTracker,
        store: _previewStore,
        child: Scaffold(
          backgroundColor: const Color(0xFF5A3FF0),
          appBar: AppBar(
            title: const Text('Analytics 동의 미리보기'),
            backgroundColor: const Color(0xFF5A3FF0),
            foregroundColor: Colors.white,
          ),
          body: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              const Text(
                '프로필 설정 행',
                style: TextStyle(color: Colors.white, fontSize: 18),
              ),
              const SizedBox(height: 12),
              Card(
                clipBehavior: Clip.antiAlias,
                child: AnalyticsConsentSettingsRow(
                  tracker: _previewTracker,
                  store: _previewStore,
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                '최초 동의 모달은 앱을 처음 열었을 때 자동으로 표시됩니다.\n'
                '프로필 행의 토글로 동의를 변경할 수 있습니다.',
                style: TextStyle(color: Colors.white, height: 1.5),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
