import 'package:flutter/material.dart';
import 'package:project00/platform/auth/widgets/auth_design.dart';
import 'package:project00/platform/auth/widgets/guest_sign_in_error_view.dart';
import 'support/palette_preview_app.dart';

void main() => runApp(buildTabletConnectionErrorPreview());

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
  bool tablet = true;
  int retries = 0;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      SwitchListTile(
        title: Text(tablet ? '태블릿(로그인 없음)' : '휴대폰(게스트)'),
        subtitle: Text('다시 시도 $retries번'),
        value: tablet,
        onChanged: (value) => setState(() => tablet = value),
      ),
      Expanded(
        child: MosiAuthScaffold(
          child: tablet
              ? GuestSignInErrorView.tablet(onRetry: _retry)
              : GuestSignInErrorView(
                  message: '게스트 로그인에 실패했습니다. 다시 시도해주세요.',
                  onRetry: _retry,
                  onUseExistingAccount: () {},
                ),
        ),
      ),
    ],
  );

  void _retry() => setState(() => retries++);
}
