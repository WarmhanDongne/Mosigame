import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:project00/platform/auth/services/auth_service.dart';
import 'package:project00/platform/profile/widgets/phone_profile_menu.dart';
import 'support/palette_preview_app.dart';

void main() => runApp(buildPlatformProfileThemePreview());
Widget buildPlatformProfileThemePreview() => PalettePreviewApp(
  title: '플랫폼 프로필',
  builder: (_) => PhoneProfileMenu(
    authService: _Auth(),
    readUser: () => _User(),
    signOut: () async {},
    analyticsSettings: const ListTile(title: Text('통계 설정 — Preview 저장 안 함')),
  ),
);

class _User implements User {
  @override
  String get uid => 'preview-user';
  @override
  String? get displayName => '미리보기';
  @override
  String? get photoURL => null;
  @override
  String? get email => null;
  @override
  bool get isAnonymous => true;
  @override
  List<UserInfo> get providerData => const [];
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _Auth implements FirebaseAuthService {
  @override
  Future<void> updateDisplayName(String value) async {}
  @override
  Future<void> createUserDocument() async {}
  @override
  Future<void> deleteAccount() async {}
  @override
  Future<void> linkGuestWithEmail({
    required String email,
    required String password,
  }) async =>
      throw const AuthServiceException('preview', 'Preview: 계정 연결 실패 상태입니다.');
  @override
  Future<void> linkGuestWithGoogle() async =>
      throw const AuthServiceException('preview', 'Preview: 계정 연결 실패 상태입니다.');
  @override
  Future<void> linkGuestWithApple() async =>
      throw const AuthServiceException('preview', 'Preview: 계정 연결 실패 상태입니다.');
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}
