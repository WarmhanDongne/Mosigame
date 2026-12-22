import 'package:flutter/material.dart';
import 'package:game_kit/phone/widgets/exit_modal.dart';

void main() => runApp(const _PhoneExitModalPreview());

class _PhoneExitModalPreview extends StatelessWidget {
  const _PhoneExitModalPreview();

  Future<void> _openExitPreview(BuildContext context) {
    return Navigator.of(context).push<void>(
      PageRouteBuilder<void>(
        opaque: true,
        transitionDuration: const Duration(milliseconds: 260),
        pageBuilder: (_, _, _) => const Material(
          // Preview route 자체도 배경을 칠해 iOS 시뮬레이터에서
          // 투명 페이지가 이전 화면처럼 보이지 않게 합니다.
          color: Color(0xFF5A3FF0),
          child: SharedPhoneExitModal(
            doorImage: Icon(Icons.person_outline_rounded),
            characterId: 'frog',
            surfaceColor: Colors.transparent,
            primaryColor: Color(0xFF5A3FF0),
            titleColor: Colors.white,
            descriptionColor: Colors.white,
            showSurface: false,
          ),
        ),
        transitionsBuilder: (_, animation, _, child) => FadeTransition(
          opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
          child: child,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      theme: ThemeData(fontFamily: 'IBMPlexSansKR'),
      // _PhoneExitModalPreview 자체의 context는 MaterialApp 바깥이므로
      // Navigator가 없습니다. Builder로 Navigator 하위 context를 받아
      // 전체화면 Preview route를 엽니다.
      home: Builder(
        builder: (context) => Scaffold(
          backgroundColor: const Color(0xFF351707),
          body: Center(
            child: FilledButton(
              onPressed: () => _openExitPreview(context),
              child: const Text('휴대폰 나가기 화면 열기'),
            ),
          ),
        ),
      ),
    );
  }
}
