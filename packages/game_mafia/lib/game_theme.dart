import 'package:flutter/material.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:game_kit/localization/game_locale.dart';
import 'package:game_kit/phone/widgets/show_header.dart';
import 'package:game_mafia/shared/models/game_state.dart';

/// 마피아의 색입니다. 취조실의 낮과 밤, 역할마다 다른 방의 색으로 나눕니다.
abstract final class MafiaColors {
  static const room = Color(0xFF3F4D4B);
  static const night = Color(0xFF17161C);

  /// 사진과 신문, 쪽지 종이입니다.
  static const paper = Color(0xFFFBF7EC);
  static const note = Color(0xFFFFF6D8);
  static const ink = Color(0xFF241408);
  static const red = Color(0xFFA61E2B);
  static const stamp = Color(0xFFC4161F);
  static const green = Color(0xFF1F9D61);
  static const blue = Color(0xFF1D5FBF);
  static const gold = Color(0xFFFFD23F);
  static const mark = Color(0xFFD1131F);
  static const trust = Color(0xFF12804A);

  /// 밤의 안내 글자와 바탕입니다.
  static const nightInk = Color(0xFFE3E8FF);
  static const nightPanel = Color(0xFF12172F);

  /// 어두운 방에서 읽는 밝은 글자입니다(머리글·마피아·시민).
  static const cream = Color(0xFFFFF3DA);
  static const mafiaText = Color(0xFFFFE3DF);
  static const citizenText = Color(0xFFFFEFC2);

  /// 소품의 색입니다.
  static const blood = Color(0xFFE8494B);
  static const bloodDeep = Color(0xFF3A0306);
  static const bloodInk = Color(0xFF120102);
  static const policeDeep = Color(0xFF13244A);
  static const policeInk = Color(0xFF141C2C);
  static const medicine = Color(0xFF0E8F5B);
  static const brass = Color(0xFFE9BE5E);
  static const photo = Color(0xFFF3F0E6);
  static const faded = Color(0xFFC9A79C);

  /// 종이와 소품이 떨구는 그림자입니다.
  static const paperShadow = Color(0x6B121C28);
  static const paperShadowDeep = Color(0x80121C28);
  static const propShadow = Color(0x80000000);

  static const citizenWin = Color(0xFF1D4FA8);
  static const mafiaWin = Color(0xFFB3131E);

  static const confetti = [
    Color(0xFFFFD24D),
    Color(0xFFFFF8EA),
    Color(0xFFE2364A),
    Color(0xFF4C9BE8),
    Color(0xFF3DBE7B),
    Color(0xFFFF9ECF),
  ];

  /// 사진 바탕입니다. 앉은 순서로 돌려 씁니다.
  static const tints = [
    Color(0xFFD9D2F2),
    Color(0xFFEAD9C0),
    Color(0xFFCFE6D3),
    Color(0xFFCFE0F2),
    Color(0xFFF2E2B4),
    Color(0xFFF3D3D3),
    Color(0xFFEFD0E2),
    Color(0xFFCFE9E4),
  ];

  static Color role(MafiaRole role) => switch (role) {
    MafiaRole.mafia => const Color(0xFFA61E31),
    MafiaRole.police => const Color(0xFF2B4FB0),
    MafiaRole.doctor => const Color(0xFF128A7C),
    MafiaRole.citizen => const Color(0xFF94622E),
  };

  static List<Color> card(MafiaRole role) => switch (role) {
    MafiaRole.mafia => const [Color(0xFFA61E31), Color(0xFF4A0F1C)],
    MafiaRole.police => const [Color(0xFF3560D0), Color(0xFF182C6B)],
    MafiaRole.doctor => const [Color(0xFF19AD9B), Color(0xFF0C5A54)],
    MafiaRole.citizen => const [Color(0xFFC98A4B), Color(0xFF6E431C)],
  };
}

abstract final class MafiaStyle {
  static const header = ShowPhoneHeaderStyle(
    foreground: MafiaColors.cream,
    ring: Color(0xFFFFD24D),
    urgent: Color(0xFFFF5B45),
  );

  static TextStyle text(
    double size,
    Color color, {
    FontWeight weight = FontWeight.w900,
    double height = 1.3,
    double spacing = 0,
  }) => MosiFonts.sans(
    size: size,
    weight: weight,
    color: color,
    height: height,
    letterSpacing: spacing,
  );

  /// 붓글씨입니다. 정해진 한국어 문구의 글자만 들어 있어 이름처럼 바뀌는 말에는 쓰지
  /// 않습니다. 다른 언어는 굵은 본문 글꼴로 대신합니다.
  static TextStyle brush(double size, Color color) => GameLocale.isKorean
      ? TextStyle(
          fontFamily: 'EastSeaDokdo',
          package: 'game_mafia',
          fontSize: size,
          color: color,
          height: 1.05,
        )
      : text(size * .62, color, height: 1.2);
}
