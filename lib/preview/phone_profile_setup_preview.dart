import 'package:flutter/material.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:project00/platform/profile/widgets/phone_profile_setup_dialog.dart';
import 'package:project00/platform/theme/platform_theme.dart';

/// 첫 실행 휴대폰 프로필 설정 Preview입니다.
///
/// 실제 [PhoneProfileSetupDialog]를 사용하고 저장 경계만 메모리 콜백으로
/// 대체해, 닉네임과 프로필 이미지가 함께 전달되는 동작을 확인합니다.
void main() => runApp(const _PhoneProfileSetupPreviewApp());

class _PhoneProfileSetupPreviewApp extends StatelessWidget {
  const _PhoneProfileSetupPreviewApp();

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: PlatformTheme.light(),
      home: Scaffold(
        backgroundColor: MosiColors.violet,
        body: SafeArea(
          child: Center(
            child: PhoneProfileSetupDialog(
              ownerUid: 'preview-user',
              onSave: (_) async {},
              onDone: () {},
            ),
          ),
        ),
      ),
    );
  }
}
