// 도전과제·플레이 기록·모은 캐릭터의 규칙입니다. 화면을 참조하지 않으며, 화면에
// 보이는 문구는 `newgui/common/lobby_collection_strings.dart`에 있습니다.
//
// 목표 값은 서버 `functions/src/progress/challenges.ts`와 같아야 하고,
// `functions/test/challenge-parity.test.mjs`가 이 파일을 읽어 비교합니다.
import 'dart:math' as math;

import 'package:project00/platform/home/collection/lobby_birthday.dart';
import 'package:flutter/foundation.dart';
import 'package:game_kit/core/constants/room_character.dart';

/// 지금까지의 플레이 기록입니다. 도전과제의 진행도를 이 값으로 계산합니다.
@immutable
class LobbyPlayRecord {
  const LobbyPlayRecord({
    this.plays = 0,
    this.wins = 0,
    this.bestStreak = 0,
    this.streak = 0,
    this.friends = 0,
    this.gamesWon = 0,
  });

  /// 서버의 `playStats` 값을 읽습니다. 없거나 잘못된 값은 0으로 봅니다.
  factory LobbyPlayRecord.fromMap(Object? raw) {
    if (raw is! Map) return const LobbyPlayRecord();
    int read(String key) {
      final value = raw[key];
      return value is num && value > 0 ? value.toInt() : 0;
    }

    return LobbyPlayRecord(
      plays: read('plays'),
      wins: read('wins'),
      bestStreak: read('bestStreak'),
      streak: read('streak'),
      friends: read('friends'),
      gamesWon: read('gamesWon'),
    );
  }

  final int plays;
  final int wins;

  /// 가장 길게 이어진 연승입니다.
  final int bestStreak;

  /// 지금 이어지는 연승입니다.
  final int streak;

  /// 함께 플레이한 서로 다른 사람 수입니다.
  final int friends;

  /// 1등을 해 본 게임의 가짓수입니다.
  final int gamesWon;

  int get winRate => plays == 0 ? 0 : (wins / plays * 100).round();
}

/// 도전과제 여덟 가지입니다. 하나를 이루면 간식 캐릭터 하나를 풀 수 있습니다.
enum LobbyChallenge {
  firstWin(characterId: 'icepop', goal: 1),
  regular(characterId: 'pudding', goal: 10),
  onFire(characterId: 'tteokbokki', goal: 3),
  friends(characterId: 'donut', goal: 30),
  allRounder(characterId: 'macaron', goal: 6),
  quietMaster(characterId: 'onigiri', goal: 60),
  century(characterId: 'bubbletea', goal: 100),
  legend(characterId: 'dubaicookie', goal: 50);

  const LobbyChallenge({required this.characterId, required this.goal});

  /// 이루면 풀리는 캐릭터의 저장 ID입니다.
  final String characterId;
  final int goal;

  /// 승률 도전과제는 이만큼 플레이한 뒤부터 셉니다.
  static const int winRateMinimumPlays = 20;

  RoomCharacter get character => roomCharacterById(characterId);

  /// 지금 어디까지 왔는지입니다. 목표보다 커지지 않습니다.
  int progress(LobbyPlayRecord record) {
    final value = switch (this) {
      LobbyChallenge.firstWin || LobbyChallenge.legend => record.wins,
      LobbyChallenge.regular || LobbyChallenge.century => record.plays,
      LobbyChallenge.onFire => record.bestStreak,
      LobbyChallenge.friends => record.friends,
      LobbyChallenge.allRounder => record.gamesWon,
      LobbyChallenge.quietMaster =>
        record.plays < winRateMinimumPlays ? 0 : record.winRate,
    };
    return math.min(value, goal);
  }
}

/// 내가 모은 캐릭터와 플레이 기록입니다.
@immutable
class LobbyCollection {
  const LobbyCollection({
    this.record = const LobbyPlayRecord(),
    this.unlocked = const <String>{},
    this.owned = const <String>{},
    this.games = const <String>{},
    this.giftedGames = const <String>{},
    this.birthday,
  });

  final LobbyPlayRecord record;

  /// 사거나 선물 받은 게임과, 그중 선물 받은 게임입니다.
  final Set<String> games;
  final Set<String> giftedGames;
  final LobbyBirthday? birthday;

  /// 도전과제로 푼 캐릭터의 저장 ID입니다.
  final Set<String> unlocked;

  /// 상점에서 산 캐릭터의 저장 ID입니다.
  final Set<String> owned;

  LobbyCollection copyWith({
    LobbyPlayRecord? record,
    Set<String>? unlocked,
    Set<String>? owned,
    LobbyBirthday? Function()? birthday,
  }) => LobbyCollection(
    record: record ?? this.record,
    unlocked: unlocked ?? this.unlocked,
    owned: owned ?? this.owned,
    games: games,
    giftedGames: giftedGames,
    birthday: birthday == null ? this.birthday : birthday(),
  );

  bool isUnlocked(LobbyChallenge challenge) =>
      unlocked.contains(challenge.characterId);

  /// 목표를 이뤘지만 아직 풀지 않은 도전과제인지입니다.
  bool isReady(LobbyChallenge challenge) =>
      !isUnlocked(challenge) && challenge.progress(record) >= challenge.goal;

  bool get hasReady => LobbyChallenge.values.any(isReady);

  int get unlockedCount => LobbyChallenge.values.where(isUnlocked).length;

  /// 홈 카드에 보여 줄 도전과제입니다. 바로 풀 수 있는 것이 먼저고, 없으면
  /// 목표에 가장 가까운 것입니다. 모두 풀었으면 마지막 것을 돌려줍니다.
  LobbyChallenge get next {
    LobbyChallenge? best;
    var bestRate = -1.0;
    for (final challenge in LobbyChallenge.values) {
      if (isReady(challenge)) return challenge;
      if (isUnlocked(challenge)) continue;
      final rate = challenge.progress(record) / challenge.goal;
      if (rate > bestRate) {
        best = challenge;
        bestRate = rate;
      }
    }
    return best ?? LobbyChallenge.values.last;
  }

  /// 프로필에서 고를 수 있는 캐릭터입니다: 기본 여덟, 산 것, 푼 것 순서입니다.
  List<RoomCharacter> get selectable => <RoomCharacter>[
    ...roomCharacters,
    for (final character in storeCharacters)
      if (owned.contains(character.id)) character,
    for (final character in challengeCharacters)
      if (unlocked.contains(character.id)) character,
  ];
}

/// 해금·구매를 서버에 요청한 결과입니다.
enum LobbyCollectionResult {
  /// 서버가 확인하고 저장했습니다.
  done,

  /// 사용자가 그만뒀습니다.
  canceled,

  /// 처리하지 못했습니다. 다시 시도할 수 있습니다.
  failed,

  /// 아직 서버·결제에 연결되지 않았습니다.
  unavailable,
}

/// 태블릿이 휴대폰으로 보낸 결제 요청의 상태입니다.
enum LobbyPayRequestStatus {
  sent,
  paying,
  done,
  declined,
  failed,
  unavailable;

  bool get waiting =>
      this == LobbyPayRequestStatus.sent ||
      this == LobbyPayRequestStatus.paying;
}
