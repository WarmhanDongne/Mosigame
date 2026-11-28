/// Page 1 태블릿 규칙 보드 원문. 공용 4개 언어 문구로 옮기기 전까지 레인 B 소유입니다.
abstract final class ElevenTabletV2Copy {
  static const remainingTiles = '상대 남은 타일';
  static const first = '선공';
  static const firstBadge = '선';
  static const win = 'WIN';
  static const lose = 'LOSE';
  static const draw = 'DRAW';
  static const gameEnd = '게임 종료';
  static const earlyEnd = '게임 조기 종료';
  static const finalScore = '최종 점수';
  static const finalDraw = '무승부';
  static String remainingSeconds(int seconds) => '남은 시간 $seconds초';
  static const rulebookMarkdown = '''
# 게임 방법
두 사람이 각자 숫자 타일 11개(0–9, 11)로 11라운드를 겨뤄요. 10은 없어요.
라운드마다 선공이 먼저 타일 하나를 내고, 후공이 이어서 하나를 내요. 낸 타일은 다시 쓸 수 없어요.
제한 시간은 각각 60초예요. 시간이 지나면 남은 타일 중 하나가 무작위로 제출돼요.
점수는 태블릿에 나오지 않아요. 나와 상대 점수는 각자 휴대폰에서 확인해요.

# 카드 구성
흑 타일은 0, 2, 4, 6, 8, 11이고 백 타일은 1, 3, 5, 7, 9예요.
상대가 낸 타일의 색만 공개되고 숫자는 끝까지 공개되지 않아요.

# 승패 판정
두 숫자가 같으면 동점이에요. 둘 다 점수를 얻지 못해요.
두 숫자의 합이 20이면 11을 낸 사람이 이겨요.
합이 10보다 작으면 큰 숫자가 이기고, 10 이상이면 작은 숫자가 이겨요.
이긴 사람은 1점을 얻고 다음 라운드 선공이 돼요. 동점이면 선공이 그대로예요.

# 선공 뽑기
첫 라운드 선공은 태블릿의 뒤집힌 카드 11장(0–9, 11) 중 하나씩 골라 정해요.
더 큰 숫자를 뽑은 사람이 1라운드 선공이에요. 카드 숫자가 모두 달라서 같은 숫자는 나오지 않아요.

# 게임 종료
점수 차가 남은 라운드 수보다 커지면 바로 끝나요.
11라운드가 끝났을 때 점수가 같으면 무승부예요.
다시하기를 누르면 같은 두 사람이 바로 새 게임을 시작해요.
''';
}
