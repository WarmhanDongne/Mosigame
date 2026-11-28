/// v2 휴대폰 보드에서 새로 쓰는 한국어 문구. 병합 때 공용 다국어 카피로 이동한다.
abstract final class ElevenPhoneV2Copy {
  static const firstDrawStatus = '카드를 뽑아요';
  static const drawPickEleven = '태블릿의 뒤집힌 카드 11장 중 하나를 골라 주세요';
  static const drawTitle = '무승부';
  static const resultOnTabletShort = '결과는 태블릿에서';
  static const otherTurn = '상대 차례예요 · 기다려 주세요';
  static String drawSemantics(int mine, int theirs) =>
      '무승부 · 최종 점수 $mine 대 $theirs';
}
