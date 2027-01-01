import 'package:flutter/foundation.dart';

/// 생일입니다. 월과 일만 받고 태어난 해는 받지 않습니다.
@immutable
class LobbyBirthday {
  const LobbyBirthday(this.month, this.day);

  final int month;
  final int day;

  static const List<int> _days = <int>[
    31, 29, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31, //
  ];

  /// 그 달에 고를 수 있는 날의 수입니다. 달을 아직 고르지 않았으면 31입니다.
  static int daysIn(int? month) => month == null ? 31 : _days[month - 1];

  static LobbyBirthday? fromMap(Object? raw) {
    if (raw is! Map) return null;
    final month = raw['month'], day = raw['day'];
    if (month is! int || day is! int) return null;
    if (month < 1 || month > 12 || day < 1 || day > daysIn(month)) return null;
    return LobbyBirthday(month, day);
  }

  Map<String, int> toMap() => <String, int>{'month': month, 'day': day};

  /// 서버(`functions/src/birthday/birthday.ts`)와 같이 한국 날짜로 봅니다. 2월
  /// 29일생은 평년에 2월 28일에 축하합니다.
  bool isToday(DateTime now) {
    final today = now.toUtc().add(const Duration(hours: 9));
    final leap = DateTime.utc(today.year, 2, 29).month == 2;
    final at = month == 2 && day == 29 && !leap ? 28 : day;
    return today.month == month && today.day == at;
  }

  @override
  bool operator ==(Object other) =>
      other is LobbyBirthday && other.month == month && other.day == day;

  @override
  int get hashCode => Object.hash(month, day);
}

/// 서버에 생일을 저장한 결과입니다.
enum LobbyBirthdaySave {
  done,

  /// 1년에 한 번만 바꿀 수 있는데 이미 바꿨습니다.
  locked,

  /// 닿지 못했습니다. 다시 시도할 수 있습니다.
  failed,
}

/// 생일 선물을 물어본 답입니다.
@immutable
class LobbyBirthdayGift {
  const LobbyBirthdayGift({this.gameId, this.needsAccount = false});

  /// 받은 게임입니다. 줄 게임이 없으면 null이고 축하만 합니다.
  final String? gameId;

  /// 게스트라서 받지 못했습니다. 계정을 연결하면 그날 안에 받을 수 있습니다.
  final bool needsAccount;
}
