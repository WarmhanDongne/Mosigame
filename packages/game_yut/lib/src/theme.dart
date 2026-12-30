import 'package:flutter/material.dart';
import 'package:game_kit/localization/game_locale.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:game_yut/src/rules.dart';

/// 글자 기본색(먹)입니다.
const _ink = Color(0xFF2E2A26);

abstract final class YutFonts {
  /// 붓글씨 명조(Song Myung): 윷 결과, 앞·뒤, 말 이름.
  static const brush = 'SongMyung';

  /// 본문(IBM Plex Sans KR).
  static const body = 'packages/game_kit/IBMPlexSansKR';

  static TextStyle stamp(
    double size, {
    Color color = _ink,
    double height = 1,
    List<Shadow>? shadows,
  }) => TextStyle(
    fontFamily: brush,
    fontFamilyFallback: const [body],
    fontSize: size,
    color: MosiRuntimeColors.resolve(color),
    height: height,
    shadows: shadows,
  );

  static TextStyle text(
    double size, {
    Color color = _ink,
    FontWeight weight = FontWeight.w600,
    double height = 1.3,
    double letterSpacing = 0,
  }) => TextStyle(
    fontFamily: body,
    fontSize: size,
    color: MosiRuntimeColors.resolve(color),
    fontWeight: weight,
    height: height,
    letterSpacing: letterSpacing,
  );
}

String yutText(String ko, String en, String zhHans, String zhHant) =>
    GameLocale.select(ko: ko, en: en, zhHans: zhHans, zhHant: zhHant);

/// 화면 문구입니다. 네 언어를 함께 둡니다.
abstract final class YutCopy {
  static String result(YutResult result) => switch (result) {
    YutResult.backDo => yutText('빽도', 'Back-do', '退道', '退道'),
    YutResult.doo => yutText('도', 'Do', '道', '道'),
    YutResult.gae => yutText('개', 'Gae', '开', '開'),
    YutResult.geol => yutText('걸', 'Geol', '杰', '傑'),
    YutResult.yut => yutText('윷', 'Yut', '柶', '柶'),
    YutResult.mo => yutText('모', 'Mo', '模', '模'),
  };

  static String steps(YutResult result) => result == YutResult.backDo
      ? yutText('1칸 뒤로', '1 back', '后退1格', '後退1格')
      : yutText(
          '${result.steps}칸',
          '${result.steps} step${result.steps == 1 ? '' : 's'}',
          '${result.steps}格',
          '${result.steps}格',
        );

  static String get start => yutText('출발', 'Start', '出发', '出發');
  static String get rules => yutText('규칙 보기', 'Rules', '规则', '規則');
  static String get settings => yutText('설정', 'Settings', '设置', '設定');
}
