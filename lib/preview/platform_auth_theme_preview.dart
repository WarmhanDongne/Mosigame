import 'package:project00/platform/theme/platform_input_style.dart';
import 'package:flutter/material.dart';
import 'package:project00/platform/auth/widgets/auth_design.dart';
import 'package:project00/platform/widgets/platform_components.dart';
import 'support/palette_preview_app.dart';

void main() => runApp(buildPlatformAuthThemePreview());
Widget buildPlatformAuthThemePreview() =>
    PalettePreviewApp(title: '로그인 공용 UI', builder: (_) => const _Auth());

class _Auth extends StatefulWidget {
  const _Auth();
  @override
  State<_Auth> createState() => _AuthState();
}

class _AuthState extends State<_Auth> {
  bool busy = false;
  @override
  Widget build(BuildContext context) => MosiAuthScaffold(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const MosiAuthHeader(title: '로그인', stepIndex: 0),
        TextField(
          decoration: platformInputDecoration(context, hintText: '이메일'),
        ),
        const MosiNotice(message: '입력한 정보를 확인해 주세요.'),
        Material(
          type: MaterialType.transparency,
          child: SwitchListTile(
            title: const Text('로딩 상태'),
            value: busy,
            onChanged: (v) => setState(() => busy = v),
          ),
        ),
        PlatformButton(label: '계속하기', loading: busy, onPressed: () {}),
      ],
    ),
  );
}
