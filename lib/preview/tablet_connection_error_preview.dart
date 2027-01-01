import 'package:flutter/material.dart';
import 'package:project00/platform/auth/widgets/auth_design.dart';
import 'package:project00/platform/auth/widgets/guest_sign_in_error_view.dart';
import 'support/palette_preview_app.dart';

void main() => runApp(buildTabletConnectionErrorPreview());

/// 태블릿이 서버에 연결하지 못했을 때의 카드를 확인합니다.
Widget buildTabletConnectionErrorPreview() => PalettePreviewApp(
  title: '태블릿 연결 실패',
  builder: (_) => const _ConnectionError(),
);

class _ConnectionError extends StatefulWidget {
  const _ConnectionError();
  @override
  State<_ConnectionError> createState() => _ConnectionErrorState();
}

class _ConnectionErrorState extends State<_ConnectionError> {
  int retries = 0;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      ListTile(title: Text('다시 시도 $retries번')),
      Expanded(
        child: MosiAuthScaffold(
          child: GuestSignInErrorView(onRetry: () => setState(() => retries++)),
        ),
      ),
    ],
  );
}
