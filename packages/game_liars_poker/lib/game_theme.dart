// [game_theme.dart] 라이어스 포커의 여러 화면이
// 공통으로 사용하는 색상·글꼴·룰렛 확률을 관리하는 파일이다.

// ========================[ import ]==========================
import 'package:flutter/painting.dart';

// ============================================================
// ---------------------------------------------------------------------------
// 라이어스포커 고유 색 (2026-10 GUI 리디자인 · 보랏빛 카지노와 금색)
// ---------------------------------------------------------------------------
abstract final class LiarsPokerColors {
  /// 휴대폰 바탕과 가장 어두운 면입니다.
  static const Color night = Color(0xFF160C1F);

  /// 자리판·목록 행의 기본 면입니다.
  static const Color panel = Color(0xFF22122F);

  /// 빈 룰렛 점과 비활성 글자입니다.
  static const Color dim = Color(0xFF5A4170);

  /// 금색 강조(진실·차례·선택)입니다.
  static const Color gold = Color(0xFFC9A25B);

  /// 카드·퍽 버튼의 상아색과 그 아래 두께입니다.
  static const Color ivory = Color(0xFFF3EEE6);

  /// 보조 글자입니다.
  static const Color muted = Color(0xFFA898BC);

  /// LIAR·거짓·탈락 위험입니다.
  static const Color red = Color(0xFFE0243A);

  // 복원한 게임 화면의 기존 색을 유지합니다. 위의 디자인 토큰은 로비
  // 미리보기에서도 사용하므로 그대로 남겨 둡니다.
  static const Color primary = Color(0xFF6E2A82);
  static const Color surface = Color(0xFF1B1022);
  static const Color title = Color(0xFFF8F4FA);
  static const Color description = Color(0xFFC7B8CC);
}

// ---------------------------------------------------------------------------
// 글꼴
// ---------------------------------------------------------------------------
/// 시안의 서부 간판 글꼴(Rye), 굵은 한글 제목(Black Han Sans), 본문입니다.
abstract final class LiarsPokerFonts {
  static const display = 'Rye';
  static const heading = 'BlackHanSans';
  static const body = 'IBMPlexSansKR';
  static const bodyPackage = 'game_kit';

  static TextStyle text({
    double size = 14,
    FontWeight weight = FontWeight.w500,
    Color color = LiarsPokerColors.ivory,
    double? height,
    double? letterSpacing,
  }) => TextStyle(
    fontFamily: body,
    package: bodyPackage,
    fontSize: size,
    fontWeight: weight,
    color: color,
    height: height,
    letterSpacing: letterSpacing,
  );

  /// `LIAR!`·`Liar`·`ACE'S TABLE`처럼 라틴 표시 문구입니다.
  static TextStyle western({
    double size = 24,
    Color color = LiarsPokerColors.ivory,
    List<Shadow>? shadows,
    double? letterSpacing,
  }) => TextStyle(
    fontFamily: display,
    fontSize: size,
    color: color,
    height: 1,
    shadows: shadows,
    letterSpacing: letterSpacing,
  );

  /// 남은 시간·`제출`·판정 제목처럼 굵은 한글 표시 문구입니다.
  static TextStyle headline({
    double size = 24,
    Color color = LiarsPokerColors.ivory,
    double? letterSpacing,
    double height = 1,
  }) => TextStyle(
    fontFamily: heading,
    fontSize: size,
    color: color,
    height: height,
    letterSpacing: letterSpacing,
  );
}

// ---------------------------------------------------------------------------
// 덱 구성
// ---------------------------------------------------------------------------
/// 서버 덱 규칙(functions/src/liars-poker/common/deck.ts)과 같은 인원별 장수입니다.
/// 전체는 2·3인 15장, 4인부터 인원×5장입니다. 짝수 덱은 진실·거짓이
/// 반반이고, 홀수 덱은 진실이 한 장 더 많습니다.
({int truth, int lie}) liarsPokerDeckCounts(int playerCount) {
  final total = playerCount * 5 < 15 ? 15 : playerCount * 5;
  final truth = (total / 2).ceil();
  return (truth: truth, lie: total - truth);
}

// ---------------------------------------------------------------------------
// 벌칙 룰렛 확률
// ---------------------------------------------------------------------------
