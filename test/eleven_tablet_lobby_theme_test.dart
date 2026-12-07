import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:game_kit/mosi_ui/mosi_game_art.dart';
import 'package:project00/platform/home/tablet/screens/tablet_game_detail.dart';
import 'package:project00/platform/home/tablet/widgets/tablet_room_panel.dart';
import 'package:project00/preview/eleven_tablet_lobby.dart';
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

    test('선반과 로비 상세는 크림 바탕 · 검정 버튼, 룰북은 느와르 색을 쓴다', () {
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

      expect(shelf.lobbyDetailTheme, same(theme));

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

    test('다른 게임의 로비 상세 색은 기존 상세 색과 같다', () {
      for (final id in [
        'liars_poker',
        'final_call',
        'mafia',
        'holdem',
        'yut',
        'strategy_yut',
        'strategy_yut_edition',
        'russian_roulette',
      ]) {
        final art = MosiGameArt.of(id);
        expect(art.lobbyDetailTheme, same(art.detailTheme), reason: id);
      }
    });

    test('다른 게임 테마는 새 그림자·패널 색을 쓰지 않는다', () {
      for (final id in [
        'liars_poker',
        'final_call',
        'mafia',
        'holdem',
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
      for (final id in [
        'liars_poker',
        'final_call',
        'mafia',
        'russian_roulette',
      ]) {
        final fg = MosiGameArt.of(id).shelfTheme.btnFg;
        expect(tabletRoomStartForeground(fg, enabled: false), fg, reason: id);
      }
    });
  });

  testWidgets('Preview: 크림 선반 → 크림 상세 → 다른 게임으로 바탕이 바뀐다', (tester) async {
    tester.view.physicalSize = const Size(1194, 834 + 120);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(buildElevenTabletLobbyPreview());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    Color ground() =>
        tester.widget<ColoredBox>(find.byKey(const Key('lobby-ground'))).color;

    expect(ground(), const Color(0xFFEFE6D6));
    final card = tester.widget<MosiBox>(
      find.descendant(
        of: find.byType(TabletRoomPanel),
        matching: find.byType(MosiBox),
      ),
    );
    expect(card.color, MosiColors.white);
    final start = tester.widget<MosiButton>(
      find.byKey(const Key('room-start-button')),
    );
    expect(start.background, const Color(0xFF141414));
    expect(start.shadowColor, const Color(0xFF8F8576));
    final reset = tester.widget<MosiButton>(
      find.byKey(const Key('room-reset-button')),
    );
    expect(reset.shadowColor, const Color(0xFF8F8576));
    expect(start.foreground, const Color(0xFFF7F0E4));

    // 인원이 없으면 꺼진 회색 버튼 위 '플레이어를 기다리는 중'을 다른 게임처럼
    // 남색 글자로 보입니다(크림 글자는 회색 위에서 보이지 않음).
    tester
        .widget<FilledButton>(find.widgetWithText(FilledButton, '방 인원 0명'))
        .onPressed!();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    final waiting = tester.widget<MosiButton>(
      find.byKey(const Key('room-start-button')),
    );
    expect(waiting.onPressed, isNull);
    expect(waiting.foreground, MosiColors.navy);

    tester
        .widget<FilledButton>(find.widgetWithText(FilledButton, '방 인원 2명'))
        .onPressed!();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    await tester.tap(find.text('설명 보기 상세 열기'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(TabletGameDetailContent), findsOneWidget);
    expect(ground(), const Color(0xFFEFE6D6));
    final detailCard = tester.widget<MosiBox>(
      find.descendant(
        of: find.byType(TabletRoomPanel),
        matching: find.byType(MosiBox),
      ),
    );
    expect(detailCard.color, MosiColors.white);
    final title = tester.widget<Text>(
      find.descendant(
        of: find.byType(TabletGameDetailContent),
        matching: find.text('일레븐'),
      ),
    );
    expect(title.style?.color, const Color(0xFF141414));
    final description = tester.widget<MosiBalancedText>(
      find.descendant(
        of: find.byType(TabletGameDetailContent),
        matching: find.byType(MosiBalancedText),
      ),
    );
    expect(description.style?.color, const Color(0xFF3D3832));

    await tester.tap(find.text('다른 게임 선택'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(ground(), MosiGameArt.liarsPoker.shelfTheme.ground);
    final otherCard = tester.widget<MosiBox>(
      find.descendant(
        of: find.byType(TabletRoomPanel),
        matching: find.byType(MosiBox),
      ),
    );
    expect(otherCard.color, MosiColors.white);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });
}
