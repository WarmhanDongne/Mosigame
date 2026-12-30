import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:project00/platform/profile/services/phone_profile_setup.dart';
import 'package:project00/platform/profile/widgets/phone_profile_setup_dialog.dart';
import 'package:project00/platform/profile/providers/profile_update_controller.dart';
import 'package:project00/platform/theme/platform_theme.dart';
import 'package:project00/platform/theme/platform_ui_dimensions.dart';
import 'package:project00/platform/theme/special_day_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _pumpDialog(
  WidgetTester tester,
  ThemeData theme, {
  EdgeInsets mediaPadding = EdgeInsets.zero,
}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      key: UniqueKey(),
      theme: theme,
      home: Scaffold(
        body: MediaQuery(
          data: MediaQueryData(
            size: const Size(390, 844),
            padding: mediaPadding,
          ),
          child: const Center(
            child: PhoneProfileSetupDialog(readUser: _noUser),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
}

User? _noUser() => null;

Color? _buttonBackground(WidgetTester tester, Key key) {
  final button = tester.widget<MosiButton>(
    find.descendant(of: find.byKey(key), matching: find.byType(MosiButton)),
  );
  return button.background;
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('닉네임 2자 이상이어야 다음으로 넘어가고 캐릭터 8개를 고른다', (tester) async {
    await _pumpDialog(tester, PlatformTheme.light());

    expect(find.byKey(const Key('profile-setup-name')), findsOneWidget);
    final next = find.descendant(
      of: find.byKey(const Key('profile-setup-next')),
      matching: find.byType(MosiButton),
    );
    expect(tester.widget<MosiButton>(next).onPressed, isNull);

    await tester.enterText(
      find.byKey(const Key('profile-setup-nickname')),
      '팝',
    );
    await tester.pump();
    expect(find.text('두 글자 이상 적어 주세요'), findsOneWidget);

    await tester.tap(find.byKey(const Key('profile-setup-roll')));
    await tester.pump();
    expect(tester.widget<MosiButton>(next).onPressed, isNotNull);

    await tester.tap(find.byKey(const Key('profile-setup-next')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('profile-setup-character')), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (w) =>
            w.key is ValueKey<String> &&
            (w.key! as ValueKey<String>).value.startsWith(
              'profile-setup-character-',
            ),
      ),
      findsNWidgets(8),
    );

    await tester.tap(find.byKey(const Key('profile-setup-back')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('profile-setup-name')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('버튼은 기본·시즌 테마의 키컬러(primary)를 그대로 쓴다', (tester) async {
    await _pumpDialog(tester, PlatformTheme.light());
    await tester.enterText(
      find.byKey(const Key('profile-setup-nickname')),
      '팝콘',
    );
    await tester.pump();
    expect(
      _buttonBackground(tester, const Key('profile-setup-next')),
      PlatformColors.light.primary,
    );

    final season = SpecialDayThemeData.fromMap({
      'enabled': true,
      'colors': {'primary': '#C8323C'},
    });
    await _pumpDialog(tester, PlatformTheme.light(specialDayTheme: season));
    await tester.enterText(
      find.byKey(const Key('profile-setup-nickname')),
      '팝콘',
    );
    await tester.pump();
    expect(
      _buttonBackground(tester, const Key('profile-setup-next')),
      const Color(0xFFC8323C),
    );
    await tester.tap(find.byKey(const Key('profile-setup-next')));
    await tester.pumpAndSettle();
    expect(
      _buttonBackground(tester, const Key('profile-setup-start')),
      const Color(0xFFC8323C),
    );
  });

  test('이름이 없는 로그인 계정만 설정이 필요하다', () async {
    expect(await PhoneProfileSetup.needsSetup(null), isFalse);
  });

  testWidgets('프로필 단계의 닉네임과 이미지를 저장 콜백으로 함께 전달한다', (tester) async {
    PendingProfileUpdate? saved;
    var done = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: PlatformTheme.light(),
        home: Scaffold(
          body: Center(
            child: PhoneProfileSetupDialog(
              ownerUid: 'preview-user',
              readUser: _noUser,
              onSave: (draft) async => saved = draft,
              onDone: () => done = true,
            ),
          ),
        ),
      ),
    );
    await tester.enterText(
      find.byKey(const Key('profile-setup-nickname')),
      '팝콘',
    );
    await tester.pump();
    await tester.tap(find.byKey(const Key('profile-setup-next')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('profile-setup-character-cat')));
    await tester.tap(find.byKey(const Key('profile-setup-start')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    expect(saved?.ownerUid, 'preview-user');
    expect(saved?.nickname, '팝콘');
    expect(saved?.nicknameChanged, isTrue);
    expect(saved?.profileCharacterId, 'cat');
    expect(done, isTrue);
  });

  testWidgets('노치 안전영역이 있어도 캐릭터 제목과 그리드 사이 여백을 짧게 유지한다', (tester) async {
    await _pumpDialog(
      tester,
      PlatformTheme.light(),
      mediaPadding: const EdgeInsets.only(top: 59, bottom: 34),
    );
    await tester.enterText(
      find.byKey(const Key('profile-setup-nickname')),
      '팝콘',
    );
    await tester.pump();
    await tester.tap(find.byKey(const Key('profile-setup-next')));
    await tester.pumpAndSettle();

    final title = tester.getRect(
      find.byKey(const Key('profile-setup-heading')),
    );
    final firstCharacter = tester.getRect(
      find.byKey(const Key('profile-setup-character-cat')),
    );
    expect(
      firstCharacter.top - title.bottom,
      closeTo(PlatformUiDimensions.profileSetupTitleGridGap, 0.1),
    );
  });
}
