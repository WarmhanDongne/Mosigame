import 'package:flutter/widgets.dart';

/// 화면 아래에서 그리는 방 캐릭터의 스킨(행사 그림)을 정합니다.
///
/// 어떤 스킨을 쓸지는 앱이 서버(Firestore) 행사 일정으로 정해 이 위젯에 넘기고,
/// 캐릭터 그림 위젯은 값만 읽습니다. 값이 없거나 해당 스킨 그림이 없으면 기본 그림입니다.
class RoomCharacterSkinScope extends InheritedWidget {
  const RoomCharacterSkinScope({
    super.key,
    required this.skin,
    required super.child,
  });

  /// 스킨 ID입니다. null이면 기본 그림입니다.
  final String? skin;

  static String? of(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<RoomCharacterSkinScope>()
      ?.skin;

  @override
  bool updateShouldNotify(RoomCharacterSkinScope oldWidget) =>
      skin != oldWidget.skin;
}
