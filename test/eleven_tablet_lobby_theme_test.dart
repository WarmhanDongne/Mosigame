import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:game_kit/mosi_ui/mosi_game_art.dart';
import 'package:project00/platform/home/tablet/widgets/tablet_room_panel.dart';
import 'package:shared_preferences/shared_preferences.dart';

double _contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final hi = la > lb ? la : lb;
  final lo = la > lb ? lb : la;
  return (hi + .05) / (lo + .05);
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('ELEVEN 태블릿 로비 테마', () {
    const shelf = MosiGameArt.eleven;

    test('선반은 크림 바탕 · 검정 버튼, 룰북은 느와르 색을 쓴다', () {
      final theme = shelf.shelfTheme;
      expect(theme.ground, const Color(0xFFEFE6D6));
      expect(theme.fg, const Color(0xFF141414));
      expect(theme.fgDim, const Color(0xFF3D3832));
      expect(theme.deep, const Color(0xFF141414));
      expect(theme.btnBg, const Color(0xFF141414));
      expect(theme.btnFg, const Color(0xFFF7F0E4));
      expect(theme.accB, const Color(0xFFC9242A));
      expect(theme.btnShadow, const Color(0xFF8F8576));
      // 방 패널(QR · 참여자)은 시안대로 기본 흰색입니다.
      expect(theme.panel, isNull);

      final detail = shelf.detailTheme;
      expect(detail.ground, const Color(0xFF262524));
      expect(detail.fg, const Color(0xFFF7F0E4));
      expect(detail.btnBg, const Color(0xFFC9242A));
      expect(detail.btnShadow, isNull);
      expect(detail.panel, isNull);
    });

    test('크림 바탕 글자와 검정 버튼 글자가 충분히 읽힌다', () {
      final theme = shelf.shelfTheme;
      expect(_contrast(theme.fgDim, theme.ground), greaterThan(4.5));
      expect(_contrast(theme.fg, theme.ground), greaterThan(7));
      expect(_contrast(theme.btnFg, theme.btnBg), greaterThan(7));
    });

    test('다른 게임 테마는 새 그림자·패널 색을 쓰지 않는다', () {
      for (final id in [
        'liars_poker',
        'final_call',
        'yut',
        'strategy_yut',
        'strategy_yut_edition',
        'russian_roulette',
      ]) {
        final art = MosiGameArt.of(id);
        expect(art.shelfTheme.btnShadow, isNull, reason: id);
        expect(art.shelfTheme.panel, isNull, reason: id);
        expect(
          tabletRoomCoverGemColor(id, art.shelfTheme),
          art.shelfTheme.ground == MosiColors.navy
              ? art.shelfTheme.btnBg
              : art.shelfTheme.ground,
          reason: id,
        );
      }
    });

    test('흰 덮개 위 ELEVEN 마름모는 크림 대신 검정으로 보인다', () {
      final gem = tabletRoomCoverGemColor('eleven', shelf.shelfTheme);
      expect(gem, const Color(0xFF141414));
      expect(_contrast(gem, Colors.white), greaterThan(7));
    });

    test('꺼진 시작 버튼은 밝은 글자만 남색으로 바꾸고 어두운 글자는 그대로 둔다', () {
      expect(
        tabletRoomStartForeground(shelf.shelfTheme.btnFg, enabled: false),
        MosiColors.navy,
      );
      expect(
        tabletRoomStartForeground(shelf.shelfTheme.btnFg, enabled: true),
        const Color(0xFFF7F0E4),
      );
      for (final id in ['liars_poker', 'final_call', 'russian_roulette']) {
        final fg = MosiGameArt.of(id).shelfTheme.btnFg;
        expect(tabletRoomStartForeground(fg, enabled: false), fg, reason: id);
      }
    });
  });
}
