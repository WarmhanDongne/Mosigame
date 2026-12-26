import 'package:flutter/services.dart';

/// 기기 설정의 이 앱 화면을 엽니다. 카메라 권한을 거절한 사람을 보냅니다.
abstract final class CameraSettingsService {
  static const _channel = MethodChannel('mosigame/camera_settings');

  /// 열지 못했으면 false입니다.
  static Future<bool> open() async {
    try {
      await _channel.invokeMethod<void>('open');
      return true;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }
}
