import 'package:flutter/material.dart';
import 'package:game_kit/localization/game_locale.dart';
import 'package:project00/platform/auth/legal/signup_terms.dart';
import 'package:project00/platform/auth/widgets/auth_design.dart';
import 'package:project00/platform/home/newgui/common/lobby_canvas.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_consent_sheet.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_legal_sheet.dart';

/// 회원가입(이메일·Google·Apple 공통)의 약관 동의 단계입니다.
///
/// 처음 시작할 때의 동의 창과 같은 항목이며 필수 셋만 받습니다. 버튼을 누르면
/// 항목이 차례로 켜진 뒤 [onAgreed]를 부릅니다.
class SignupTermsView extends StatelessWidget {
  const SignupTermsView({super.key, required this.onAgreed});

  final ValueChanged<SignupConsents> onAgreed;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: <Widget>[
      AuthBody(
        GameLocale.select(
          ko: '계정을 만들기 전에 약관을 확인해 주세요',
          en: 'Review the terms before creating your account',
          zhHans: '创建账号前，请确认条款',
          zhHant: '建立帳號前，請確認條款',
        ),
      ),
      SizedBox(height: LobbyMetrics.of(context).px(16)),
      PhoneConsentForm(
        signUpLabel: GameLocale.select(
          ko: '동의하고 계속하기',
          en: 'Agree and continue',
          zhHans: '同意并继续',
          zhHant: '同意並繼續',
        ),
        onView: (index) => showPhoneLegalSheet(
          context,
          index == 1 ? termsOfService : privacyPolicy,
        ),
        onAgree: ({required statistics}) => onAgreed(
          const SignupConsents(age14: true, terms: true, privacy: true),
        ),
      ),
    ],
  );
}
