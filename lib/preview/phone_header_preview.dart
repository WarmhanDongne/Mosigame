import 'package:flutter/material.dart';
import 'package:project00/firebase_bootstrap.dart';
import 'package:project00/generated/l10n/app_localizations.dart';
import 'package:project00/platform/home/phone/widgets/phone_header.dart';
import 'package:project00/platform/localization/locale_settings.dart';
import 'package:project00/platform/theme/platform_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeFirebaseBackend();
  runApp(const PhoneHeaderPreview());
}

/// 실제 휴대폰 로비 헤더를 렌더링해 세 원형 버튼의 공통 지름을 확인합니다.
class PhoneHeaderPreview extends StatelessWidget {
  const PhoneHeaderPreview({super.key});

  @override
  Widget build(BuildContext context) => LocaleSettingsHost(
    builder: (_, settings) => MaterialApp(
      debugShowCheckedModeBanner: false,
      locale: settings.language.locale,
      supportedLocales: AppLanguage.values.map((value) => value.locale),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      theme: PlatformTheme.light(),
      home: const Scaffold(body: PhoneHeader()),
    ),
  );
}
