import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:project00/platform/home/collection/lobby_birthday.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 처음 정한 닉네임·캐릭터·생일입니다. 서버가 받을 때까지 기기에 남겨 둡니다.
@immutable
class PhoneProfileDraft {
  const PhoneProfileDraft({
    required this.nickname,
    required this.characterId,
    this.birthday,
    this.profileSaved = false,
  });

  final String nickname;
  final String characterId;
  final LobbyBirthday? birthday;

  /// 닉네임과 캐릭터는 저장됐고 생일만 남았는지입니다.
  final bool profileSaved;

  PhoneProfileDraft get onlyBirthday => PhoneProfileDraft(
    nickname: nickname,
    characterId: characterId,
    birthday: birthday,
    profileSaved: true,
  );

  static PhoneProfileDraft? decode(String? raw) {
    if (raw == null) return null;
    try {
      final json = jsonDecode(raw);
      if (json is! Map) return null;
      final nickname = json['nickname'], characterId = json['characterId'];
      if (nickname is! String || characterId is! String) return null;
      return PhoneProfileDraft(
        nickname: nickname,
        characterId: characterId,
        birthday: LobbyBirthday.fromMap(json['birthday']),
        profileSaved: json['profileSaved'] == true,
      );
    } on FormatException {
      return null;
    }
  }

  String encode() => jsonEncode(<String, Object?>{
    'nickname': nickname,
    'characterId': characterId,
    'birthday': birthday?.toMap(),
    'profileSaved': profileSaved,
  });
}

/// 첫 실행 프로필 설정이 필요한지 판단하고, 마친 계정을 기억합니다.
///
/// 서버 저장이 늦거나 끊겨도 같은 것을 다시 묻지 않도록, 설정을 마친 순간 기기에
/// 먼저 적고([remember]) 서버가 받으면 지웁니다([finish]).
abstract final class PhoneProfileSetup {
  static const _doneKeyPrefix = 'profile.setupDone.';
  static const _draftKeyPrefix = 'profile.setupDraft.';
  static const _nicknameKeyPrefix = 'profile.setupNickname.';

  /// 이름이 아직 없거나 정하다 만 로그인 계정이면 참입니다. 이 기기에서 이미
  /// 마친 계정은 서버 반영이 늦어도 다시 묻지 않습니다.
  static Future<bool> needsSetup(User? user) async {
    if (user == null) return false;
    final named = (user.displayName ?? '').trim().isNotEmpty;
    try {
      final preferences = await SharedPreferences.getInstance();
      if (preferences.getBool('$_doneKeyPrefix${user.uid}') ?? false) {
        return false;
      }
      return !named ||
          preferences.containsKey('$_nicknameKeyPrefix${user.uid}');
    } catch (_) {
      return !named;
    }
  }

  /// 닉네임을 서버에 확인하기 직전에 적습니다. 확인되면 서버에는 이름이 생기므로,
  /// 이 기록이 없으면 캐릭터를 고르기 전에 앱을 껐을 때 설정을 건너뛰게 됩니다.
  static Future<void> begin(String uid, String nickname) => _write(
    (preferences) => preferences.setString('$_nicknameKeyPrefix$uid', nickname),
  );

  /// 정하다 만 닉네임입니다. 없으면 빈 글자입니다.
  static Future<String> unfinishedNickname(String uid) async {
    try {
      final preferences = await SharedPreferences.getInstance();
      return preferences.getString('$_nicknameKeyPrefix$uid') ?? '';
    } catch (_) {
      return '';
    }
  }

  /// 설정을 마쳤다고 적고, 서버로 보낼 내용을 남깁니다.
  static Future<void> remember(String uid, PhoneProfileDraft draft) =>
      _write((preferences) async {
        await preferences.setString('$_draftKeyPrefix$uid', draft.encode());
        await preferences.setBool('$_doneKeyPrefix$uid', true);
      });

  /// 아직 서버가 받지 못한 내용입니다.
  static Future<PhoneProfileDraft?> pending(String uid) async {
    try {
      final preferences = await SharedPreferences.getInstance();
      return PhoneProfileDraft.decode(
        preferences.getString('$_draftKeyPrefix$uid'),
      );
    } catch (_) {
      return null;
    }
  }

  /// 서버가 모두 받았습니다.
  static Future<void> finish(String uid) => _write((preferences) async {
    await preferences.remove('$_draftKeyPrefix$uid');
    await preferences.remove('$_nicknameKeyPrefix$uid');
    await preferences.setBool('$_doneKeyPrefix$uid', true);
  });

  /// 서버가 거절해(이미 쓰는 닉네임 등) 다시 정해야 합니다.
  static Future<void> reject(String uid) => _write((preferences) async {
    await preferences.remove('$_draftKeyPrefix$uid');
    await preferences.remove('$_doneKeyPrefix$uid');
  });

  static Future<void> _write(
    Future<void> Function(SharedPreferences preferences) action,
  ) async {
    try {
      await action(await SharedPreferences.getInstance());
    } catch (error) {
      // 기록하지 못해도 서버 이름이 생기면 다음 실행에 다시 뜨지 않습니다.
      debugPrint('프로필 설정을 기기에 적지 못했습니다: $error');
    }
  }
}
