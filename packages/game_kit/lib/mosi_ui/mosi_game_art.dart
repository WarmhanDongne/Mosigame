// [mosi_game_art.dart] 는 게임 상자 표지와 선반 위 상자 옆면을 그리는 파일이다.
//
// - [Package] : 게임 공통 기반
// - [Design] : 시안의 300×400 표지를 Flutter 캔버스와 패키지 자산으로 구성
//
// 선반, 게임 상세, 상점, 게임 안 설정 모달이 같은 표지를 씁니다. 표지 그림이
// 없는 게임(새로 추가된 게임)은 이름으로 만든 기본 표지를 그립니다.

// ========================[ import ]==========================
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:game_kit/localization/game_locale.dart';

part 'mosi_game_art_yut_covers.dart';
part 'mosi_game_art_holdem_cover.dart';

// ============================================================

//=======================게임별 그림 정보==============================
/// 게임 id별 상자 그림 정보입니다. 등록되지 않은 게임은 [fallback]을 씁니다.
@immutable
class MosiGameArt {
  const MosiGameArt({
    required this.id,
    required this.koreanName,
    required this.englishName,
    required this.shelfTheme,
    required this.spineColor,
    required this.spineText,
    required this.accent,
    this.detailShelfTheme,
    this.lobbyDetailShelfTheme,
  });

  final String id;
  final String koreanName;
  final String englishName;
  final MosiShelfTheme shelfTheme;

  /// 설명보기(상세)를 열었을 때만 쓰는 테마입니다. 없으면 [shelfTheme]과 같습니다.
  final MosiShelfTheme? detailShelfTheme;
  MosiShelfTheme get detailTheme => detailShelfTheme ?? shelfTheme;

  /// 태블릿 로비에서 설명보기(상세)를 열었을 때 쓰는 테마입니다.
  /// 룰북은 [detailTheme]을 그대로 쓰고, 로비 상세만 다른 색이 필요한 게임은
  /// [lobbyDetailShelfTheme]을 둡니다. 없으면 [detailTheme]과 같습니다.
  final MosiShelfTheme? lobbyDetailShelfTheme;
  MosiShelfTheme get lobbyDetailTheme => lobbyDetailShelfTheme ?? detailTheme;
  final Color spineColor;
  final Color spineText;

  /// 상세 제목 옆 영문 라벨 색입니다.
  final Color accent;

  static const liarsPoker = MosiGameArt(
    id: 'liars_poker',
    koreanName: '라이어스 포커',
    englishName: "LIAR'S POKER",
    // 선반·대기실은 기존 보라+초록 로비 색을 유지합니다.
    shelfTheme: MosiShelfTheme.violet,
    // 설명보기는 먹빛 타로 표지·카드와 같은 색: 먹갈색 바탕, 뼈색 글자,
    // 카드 빨강 버튼.
    detailShelfTheme: MosiShelfTheme(
      ground: Color(0xFF2B1F1B),
      fg: Color(0xFFF2EADB),
      fgDim: Color(0xB3F2EADB),
      deep: Color(0xFF17110F),
      btnBg: Color(0xFFB8262B),
      btnFg: Color(0xFFF2EADB),
      accA: Color(0xFFE0243A),
      accB: Color(0xFFE2C27E),
    ),
    spineColor: Color(0xFF2A1D18),
    spineText: Color(0xFFE6D8BC),
    accent: Color(0xFFE0243A),
  );

  static const finalCall = MosiGameArt(
    id: 'final_call',
    koreanName: '파이널콜',
    englishName: 'FINAL CALL',
    shelfTheme: MosiShelfTheme.court,
    spineColor: Color(0xFFEFEDE8),
    spineText: Color(0xFF141414),
    accent: MosiColors.sun,
  );

  static const mafia = MosiGameArt(
    id: 'mafia',
    koreanName: '마피아',
    englishName: 'MAFIA',
    shelfTheme: MosiShelfTheme.midnight,
    spineColor: Color(0xFF10131A),
    spineText: MosiColors.white,
    accent: Color(0xFFFF4D4D),
  );

  static const holdem = MosiGameArt(
    id: 'holdem',
    koreanName: '홀덤',
    englishName: "TEXAS HOLD'EM",
    shelfTheme: MosiShelfTheme(
      ground: MosiColors.green,
      fg: MosiColors.white,
      fgDim: Color(0x99FFFFFF),
      deep: Color(0xFF103C2A),
      btnBg: Color(0xFFD7B56D),
      btnFg: MosiColors.navy,
      accA: Color(0xFFD7B56D),
      accB: Color(0xFFD7B56D),
    ),
    // 원본 빨간 표지의 장식 없는 영역 대표색.
    spineColor: Color(0xFFC42732),
    spineText: MosiColors.white,
    accent: Color(0xFFD7B56D),
  );

  static const yut = MosiGameArt(
    id: 'yut',
    koreanName: '윷놀이',
    englishName: 'YUT NORI',
    shelfTheme: MosiShelfTheme(
      ground: Color(0xFFB85A47),
      fg: MosiColors.white,
      fgDim: Color(0xB3FFFFFF),
      deep: Color(0xFF4D2A28),
      btnBg: Color(0xFFE8C77C),
      btnFg: Color(0xFF30201B),
      accA: Color(0xFFE8C77C),
      accB: Color(0xFF2C775F),
    ),
    spineColor: Color(0xFF8D3F35),
    spineText: MosiColors.white,
    accent: Color(0xFFE8C77C),
  );

  static const strategyYut = MosiGameArt(
    id: 'strategy_yut',
    koreanName: '전략 윷놀이',
    englishName: 'STRATEGY YUT',
    shelfTheme: MosiShelfTheme(
      ground: Color(0xFF286A68),
      fg: MosiColors.white,
      fgDim: Color(0xB3FFFFFF),
      deep: Color(0xFF173F47),
      btnBg: Color(0xFFE1C990),
      btnFg: Color(0xFF173F47),
      accA: Color(0xFFE1C990),
      accB: Color(0xFFCE5A4A),
    ),
    spineColor: Color(0xFF1D5353),
    spineText: MosiColors.white,
    accent: Color(0xFFE1C990),
  );

  static const strategyYutEdition = MosiGameArt(
    id: 'strategy_yut_edition',
    koreanName: '전략 윷놀이 에디션',
    englishName: 'STRATEGY YUT · EDITION',
    shelfTheme: MosiShelfTheme(
      ground: Color(0xFF151E58),
      fg: Color(0xFFF4E8CA),
      fgDim: Color(0xB3F4E8CA),
      deep: Color(0xFF0D143F),
      btnBg: Color(0xFFC99A48),
      btnFg: Color(0xFF111B55),
      accA: Color(0xFFC99A48),
      accB: Color(0xFFCF5A50),
    ),
    spineColor: Color(0xFF101747),
    spineText: Color(0xFFF2D58F),
    accent: Color(0xFFC99A48),
  );

  static const russianRoulette = MosiGameArt(
    id: 'russian_roulette',
    koreanName: '러시안 룰렛',
    englishName: 'RUSSIAN ROULETTE',
    shelfTheme: MosiShelfTheme(
      ground: Color(0xFFB3201F),
      fg: Color(0xFFECE3D0),
      fgDim: Color(0xB3ECE3D0),
      deep: Color(0xFF121110),
      btnBg: Color(0xFFECE3D0),
      btnFg: Color(0xFF121110),
      accA: Color(0xFFECE3D0),
      accB: Color(0xFF7E1414),
    ),
    spineColor: Color(0xFFB3201F),
    spineText: Color(0xFFECE3D0),
    accent: Color(0xFFECE3D0),
  );

  /// ELEVEN 선반과 태블릿 로비 상세는 12/3 시안(크림 바탕 · 검정 버튼)입니다.
  /// 오른쪽 방 패널(QR · 참여자)은 12/5 시안대로 기본 흰색이라 [panel]을 두지 않습니다.
  static const _elevenCream = MosiShelfTheme(
    ground: Color(0xFFEFE6D6),
    fg: Color(0xFF141414),
    fgDim: Color(0xFF3D3832),
    deep: Color(0xFF141414),
    btnBg: Color(0xFF141414),
    btnFg: Color(0xFFF7F0E4),
    accA: Color(0xFF141414),
    accB: Color(0xFFC9242A),
    btnShadow: Color(0xFF8F8576),
  );

  /// ELEVEN 선반과 로비 상세는 크림 시안을 쓰고, 룰북([detailTheme])은
  /// 시안 A(느와르 카드룸: 먹색 테이블, 크림 글자, 빨강 버튼)를 유지합니다.
  static const eleven = MosiGameArt(
    id: 'eleven',
    koreanName: '일레븐',
    englishName: 'ELEVEN',
    shelfTheme: _elevenCream,
    lobbyDetailShelfTheme: _elevenCream,
    detailShelfTheme: MosiShelfTheme(
      ground: Color(0xFF262524),
      fg: Color(0xFFF7F0E4),
      fgDim: Color(0xB3F7F0E4),
      deep: Color(0xFF141414),
      btnBg: Color(0xFFC9242A),
      btnFg: Color(0xFFF7F0E4),
      accA: Color(0xFFF7F0E4),
      accB: Color(0xFFC9242A),
    ),
    spineColor: Color(0xFF1B1B1B),
    spineText: Color(0xFFF7F0E4),
    accent: Color(0xFFE23A3A),
  );

  static const _known = <String, MosiGameArt>{
    'liars_poker': liarsPoker,
    'final_call': finalCall,
    'mafia': mafia,
    'holdem': holdem,
    'yut': yut,
    'strategy_yut': strategyYut,
    'strategy_yut_edition': strategyYutEdition,
    'russian_roulette': russianRoulette,
    'eleven': eleven,
  };

  /// 표지 그림이 등록된 게임인지 알려 줍니다.
  static bool isKnown(String id) => _known.containsKey(id);

  static MosiGameArt of(String id, {String? fallbackName}) =>
      _known[id] ??
      MosiGameArt(
        id: id,
        koreanName: fallbackName ?? id,
        englishName: (fallbackName ?? id).toUpperCase(),
        shelfTheme: MosiShelfTheme.paper,
        spineColor: MosiColors.violet,
        spineText: MosiColors.white,
        accent: MosiColors.violet,
      );
}

//=======================상자 표지==============================
/// 3:4 상자 표지입니다. [width]만 주면 높이는 4/3배입니다.
class MosiGameCover extends StatelessWidget {
  const MosiGameCover({
    super.key,
    required this.gameId,
    this.width = 240,
    this.shadow,
    this.shadowColor = MosiColors.navy,
    this.fallbackName,
    this.fallbackImageUrl,
    this.displayName,
    this.englishName,
  });

  final String gameId;
  final double width;

  /// 오프셋 그림자 크기입니다. null이면 너비의 4.7%입니다.
  final double? shadow;
  final Color shadowColor;
  final String? fallbackName;
  final String? displayName;
  final String? englishName;

  /// 그림이 등록되지 않은 게임은 서버 이미지를 표지로 씁니다.
  final String? fallbackImageUrl;

  @override
  Widget build(BuildContext context) {
    final ink = context.mosiColor(MosiColors.ink);
    final resolvedShadow = context.mosiColor(shadowColor);
    final height = width * 4 / 3;
    final s = shadow ?? (width * 0.047).roundToDouble();
    final known = MosiGameArt.isKnown(gameId);
    final artInfo = MosiGameArt.of(gameId, fallbackName: fallbackName);
    final localizedTitle = displayName?.trim().isNotEmpty == true
        ? displayName!.trim()
        : _localizedGameTitle(artInfo);
    final englishTitle = englishName?.trim().isNotEmpty == true
        ? englishName!.trim()
        : artInfo.englishName;
    final imageUrl = fallbackImageUrl;
    Widget art;
    if (gameId == 'yut' ||
        gameId == 'strategy_yut' ||
        gameId == 'strategy_yut_edition') {
      art = _YutCoverArtwork(gameId: gameId, width: width, height: height);
    } else if (gameId == 'holdem') {
      // 빨간 카드 상자 표지(749×1050)를 코드로 그려 상자 비율에 맞춥니다.
      art = SizedBox(
        key: const Key('holdem-cardbox-cover'),
        width: width,
        height: height,
        child: const FittedBox(
          fit: BoxFit.cover,
          child: SizedBox(
            width: 749,
            height: 1050,
            child: CustomPaint(painter: _HoldemCardboxPainter()),
          ),
        ),
      );
    } else if (gameId == 'final_call') {
      // 코드로 그린 새 표지입니다. 300×400 판을 상자 크기에 맞춰 줄입니다.
      art = SizedBox(
        width: width,
        height: height,
        child: FittedBox(
          fit: BoxFit.fill,
          child: SizedBox(
            width: 300,
            height: 400,
            child: _FinalCallCover(title: englishTitle),
          ),
        ),
      );
    } else if (known) {
      art = CustomPaint(
        size: Size(width, height),
        painter: _CoverPainter(
          gameId: gameId,
          displayName: localizedTitle,
          englishName: englishTitle,
        ),
      );
    } else if (imageUrl != null && imageUrl.isNotEmpty) {
      art = Image.network(
        imageUrl,
        width: width,
        height: height,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) =>
            _GenericCover(name: fallbackName ?? gameId, width: width),
      );
    } else {
      art = _GenericCover(name: fallbackName ?? gameId, width: width);
    }
    return Semantics(
      image: true,
      label: GameLocale.select(
        ko: '$localizedTitle 상자 표지',
        en: '$localizedTitle box cover',
        zhHans: '$localizedTitle 游戏盒封面',
        zhHant: '$localizedTitle 遊戲盒封面',
      ),
      excludeSemantics: true,
      child: Container(
        width: width,
        height: height,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: ink,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: ink, width: 3),
          boxShadow: s > 0
              ? [BoxShadow(color: resolvedShadow, offset: Offset(s, s))]
              : null,
        ),
        child: FittedBox(fit: BoxFit.cover, child: art),
      ),
    );
  }
}

/// 윷놀이 표지는 게임 디자인(300×400)을 그대로 코드로 그립니다. 벡터 그림은
/// 생성 파일 `mosi_game_art_yut_covers.dart`에 있고, 글자는 같은 좌표계에서
/// 그려 상자 크기가 바뀌어도 배치가 유지됩니다. 언어가 바뀌면 제목만
/// 번역하고, 길면 정해진 폭에 맞춰 줄입니다.
class _YutCoverArtwork extends StatelessWidget {
  const _YutCoverArtwork({
    required this.gameId,
    required this.width,
    required this.height,
  });

  final String gameId;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: width,
    height: height,
    child: CustomPaint(
      painter: _YutCoverPainter(
        gameId: gameId,
        language: GameLocale.current.toLanguageTag(),
      ),
    ),
  );
}

/// 300×400 디자인 좌표의 윷놀이 표지를 상자 크기에 맞춰 그립니다.
class _YutCoverPainter extends CustomPainter {
  const _YutCoverPainter({required this.gameId, required this.language});

  final String gameId;

  /// 언어가 바뀌면 다시 그리도록 비교에만 씁니다.
  final String language;

  static const _myeongjo = ['SongMyung', 'Noto Serif CJK KR', 'serif'];

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.scale(size.width / 300, size.height / 400);
    switch (gameId) {
      case 'yut':
        _paintYutClassicCover(canvas);
        _classicTitle(canvas);
      case 'strategy_yut_edition':
        _paintStrategyYutEditionCover(canvas);
        _strategyText(canvas, edition: true);
      default:
        _paintStrategyYutCover(canvas);
        _strategyText(canvas, edition: false);
    }
    canvas.restore();
  }

  /// 표지 밖으로 넘칠 만큼 큰 붓글씨 제목(한글판 `윷`, 영어판 `YUT`)입니다.
  void _classicTitle(Canvas canvas) {
    final english = GameLocale.isEnglish;
    final glyph = GameLocale.select(
      ko: '윷',
      en: 'YUT',
      zhHans: '柶',
      zhHant: '柶',
    );
    final style = english
        ? MosiFonts.playfair(
            size: 196,
            color: const Color(0xFFF4F1EA),
            height: 1,
          ).copyWith(letterSpacing: -10, fontWeight: FontWeight.w700)
        : const TextStyle(
            fontFamily: 'SongMyung',
            fontFamilyFallback: _myeongjo,
            fontSize: 410,
            height: 1,
          );
    final at = english ? const Offset(150, 300) : const Offset(128, 372);
    _coverText(
      canvas,
      glyph,
      at,
      style.copyWith(
        foreground: Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 14
          ..strokeJoin = StrokeJoin.round
          ..color = const Color(0xFF2B2A28),
      ),
      maxWidth: english ? 290 : 520,
    );
    _coverText(
      canvas,
      glyph,
      at,
      style.copyWith(color: const Color(0xFFF4F1EA)),
      maxWidth: english ? 290 : 520,
    );
  }

  void _strategyText(Canvas canvas, {required bool edition}) {
    final ink = edition ? const Color(0xFF0B0A12) : const Color(0xFFEFE6D3);
    final mark = TextStyle(
      fontFamily: 'SongMyung',
      fontFamilyFallback: _myeongjo,
      fontSize: 13,
      height: 1,
      color: ink,
    );
    // 판 모서리의 팔각 말 두 개에는 팀 글자(백·청)가 새겨져 있습니다.
    _coverText(canvas, '백', const Offset(40, 44.3), mark);
    _coverText(
      canvas,
      '청',
      const Offset(272, 152.3),
      mark.copyWith(color: edition ? Colors.white : const Color(0xFF2A3654)),
    );
    final label = edition ? 'SPECIAL EDITION · 吉祥' : 'KOREAN TRADITIONAL GAME';
    final caption = MosiFonts.playfair(
      size: 9.5,
      color: edition ? const Color(0xFFC9B8FF) : const Color(0xFF5C6478),
      height: 1,
    ).copyWith(letterSpacing: 4, fontWeight: FontWeight.w600);
    _coverText(canvas, label, const Offset(150, 306), caption, maxWidth: 230);

    // 제목은 언어에 맞추되 에디션도 `전략 윷놀이`만 씁니다.
    final title = GameLocale.select(
      ko: '전략 윷놀이',
      en: 'Strategy Yut',
      zhHans: '策略掷柶',
      zhHant: '策略擲柶',
    );
    final gradient = edition
        ? const LinearGradient(
            colors: [
              Color(0xFFC9B8FF),
              Color(0xFFA9E8F0),
              Color(0xFFF6C3DF),
              Color(0xFFD9F2E4),
              Color(0xFFB6C7FF),
              Color(0xFFF3D2F0),
            ],
          )
        : const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF2A3654), Color(0xFF1E2840)],
          );
    final titleStyle = GameLocale.isEnglish
        ? MosiFonts.playfair(
            size: 32,
            color: Colors.white,
            height: 1,
          ).copyWith(letterSpacing: 1)
        : const TextStyle(
            fontFamily: 'SongMyung',
            fontFamilyFallback: _myeongjo,
            fontSize: 34,
            fontWeight: FontWeight.w800,
            letterSpacing: 4,
            height: 1,
          );
    _coverText(
      canvas,
      title,
      const Offset(150, 342),
      titleStyle.copyWith(
        foreground: Paint()
          ..shader = gradient.createShader(
            const Rect.fromLTWH(60, 312, 180, 36),
          ),
      ),
      maxWidth: 220,
    );
    _coverText(
      canvas,
      'STRATEGIC YUT',
      const Offset(150, 366),
      MosiFonts.playfair(
        size: 10.5,
        color: edition ? const Color(0xFFE6DCFF) : const Color(0xFF5C6478),
        height: 1,
      ).copyWith(letterSpacing: 5, fontWeight: FontWeight.w600),
      maxWidth: 220,
    );
    if (!edition) return;
    canvas.save();
    canvas.translate(258, 42);
    canvas.rotate(math.pi / 4);
    _coverText(
      canvas,
      'LIMITED',
      Offset.zero,
      MosiFonts.playfair(
        size: 11,
        color: const Color(0xFF0B0A12),
        height: 1,
      ).copyWith(letterSpacing: 3, fontWeight: FontWeight.w600),
    );
    canvas.restore();
    _coverText(
      canvas,
      'No. 001',
      const Offset(268, 384),
      MosiFonts.playfair(
        size: 8.5,
        color: const Color(0xFFB9B0D6),
        height: 1,
      ).copyWith(letterSpacing: 1.5),
      align: TextAlign.right,
    );
  }

  @override
  bool shouldRepaint(_YutCoverPainter old) =>
      old.gameId != gameId || old.language != language;
}

/// SVG `<text>`처럼 [baseline] 위치에 글자를 놓습니다. [maxWidth]보다 길면
/// 가로로 줄여 표지 디자인을 흐트러뜨리지 않습니다.
void _coverText(
  Canvas canvas,
  String text,
  Offset baseline,
  TextStyle style, {
  double? maxWidth,
  TextAlign align = TextAlign.center,
}) {
  final painter = TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: TextDirection.ltr,
  )..layout();
  final ascent = painter.computeDistanceToActualBaseline(
    TextBaseline.alphabetic,
  );
  final scale = maxWidth != null && painter.width > maxWidth
      ? maxWidth / painter.width
      : 1.0;
  canvas.save();
  canvas.translate(baseline.dx, baseline.dy);
  canvas.scale(scale, scale);
  final dx = switch (align) {
    TextAlign.right || TextAlign.end => -painter.width,
    TextAlign.left || TextAlign.start => 0.0,
    _ => -painter.width / 2,
  };
  painter.paint(canvas, Offset(dx, -ascent));
  canvas.restore();
}

class _GenericCover extends StatelessWidget {
  const _GenericCover({required this.name, required this.width});

  final String name;
  final double width;

  @override
  Widget build(BuildContext context) {
    final violet = context.mosiColor(MosiColors.violet);
    final white = context.mosiColor(MosiColors.white);
    return Container(
      width: width,
      height: width * 4 / 3,
      color: violet,
      padding: EdgeInsets.all(width * 0.08),
      alignment: Alignment.topLeft,
      child: Text(
        name,
        style: MosiFonts.sans(
          size: width * 0.13,
          weight: FontWeight.w700,
          color: white,
          height: 1.1,
        ),
      ),
    );
  }
}

class _CoverPainter extends CustomPainter {
  const _CoverPainter({
    required this.gameId,
    required this.displayName,
    required this.englishName,
  });

  final String gameId;
  final String displayName;
  final String englishName;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 300, size.height / 400);
    switch (gameId) {
      case 'liars_poker':
        _paintLiar(canvas, displayName, englishName);
      case 'final_call':
        _paintFinal(canvas, displayName, englishName);
      case 'mafia':
        _paintMafia(canvas, displayName, englishName);
      case 'holdem':
        _paintHoldem(canvas);
      case 'yut':
      case 'strategy_yut':
      case 'strategy_yut_edition':
        _paintYut(canvas, gameId, displayName, englishName);
      case 'russian_roulette':
        _paintRussianRoulette(canvas, displayName, englishName);
      case 'eleven':
        _paintEleven(canvas, displayName, englishName);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _CoverPainter oldDelegate) =>
      oldDelegate.gameId != gameId ||
      oldDelegate.displayName != displayName ||
      oldDelegate.englishName != englishName;
}

/// 러시안 룰렛 표지(B안): 어두운 바탕 위 크림색 실린더 정면, 한 칸만 붉게 장전,
/// 가운데 둥근 글씨 "최후의 1인", 아래 붉은 제목 띠.
const _russianRoulettePlayerRange = '2–8';

void _paintRussianRoulette(
  Canvas canvas,
  String displayName,
  String englishName,
) {
  const ink = Color(0xFF121110);
  const red = Color(0xFFB3201F);
  const cream = Color(0xFFECE3D0);

  // 그림 칸(위 296)
  const picture = Rect.fromLTWH(0, 0, 300, 296);
  canvas.drawRect(
    picture,
    Paint()
      ..shader = const RadialGradient(
        center: Alignment(0, -0.1),
        radius: 0.9,
        colors: [Color(0xFF2A1A17), Color(0xFF151211), Color(0xFF070606)],
        stops: [0, 0.6, 1],
      ).createShader(picture),
  );
  final ray = Paint()
    ..color = cream.withValues(alpha: 0.07)
    ..strokeWidth = 0.6;
  for (var i = 0; i < 48; i++) {
    final a = i * 7.5 * math.pi / 180;
    canvas.drawLine(
      const Offset(150, 140),
      Offset(150 + 420 * math.cos(a), 140 + 420 * math.sin(a)),
      ray,
    );
  }
  canvas.drawRect(
    const Rect.fromLTWH(10, 10, 280, 276),
    _stroke(cream.withValues(alpha: 0.5), 0.8),
  );
  for (final (x, y, r) in const [
    (10.0, 10.0, 0.0),
    (290.0, 10.0, 90.0),
    (290.0, 286.0, 180.0),
    (10.0, 286.0, 270.0),
  ]) {
    canvas.save();
    canvas.translate(x, y);
    canvas.rotate(r * math.pi / 180);
    canvas.drawLine(Offset.zero, const Offset(14, 0), _stroke(cream, 1.4));
    canvas.drawLine(Offset.zero, const Offset(0, 14), _stroke(cream, 1.4));
    canvas.rotate(math.pi / 4);
    canvas.drawRect(const Rect.fromLTWH(-3, -3, 6, 6), _fill(cream));
    canvas.restore();
  }

  // 실린더 정면: 테두리 홈 6개, 약실 6개 중 하나만 붉게.
  var cylinder = Path()
    ..addOval(Rect.fromCircle(center: Offset.zero, radius: 110));
  for (var i = 0; i < 6; i++) {
    final a = -math.pi / 3 + i * math.pi / 3;
    final notch = Path()
      ..addOval(
        Rect.fromCircle(
          center: Offset(116 * math.cos(a), 116 * math.sin(a)),
          radius: 24,
        ),
      );
    cylinder = Path.combine(PathOperation.difference, cylinder, notch);
  }
  canvas.save();
  canvas.translate(150, 144);
  canvas.rotate(-8 * math.pi / 180);
  canvas.save();
  canvas.translate(6, 7);
  canvas.drawPath(cylinder, _fill(Colors.black.withValues(alpha: 0.55)));
  canvas.restore();
  canvas.drawPath(cylinder, _fill(cream));
  canvas.drawCircle(Offset.zero, 101, _stroke(ink.withValues(alpha: 0.25), 1));
  for (var i = 0; i < 6; i++) {
    final a = -math.pi / 2 + i * math.pi / 3;
    final c = Offset(66 * math.cos(a), 66 * math.sin(a));
    if (i == 1) {
      canvas.drawCircle(c, 30, _fill(red));
      canvas.drawCircle(c, 23, _stroke(cream, 2.5));
      canvas.drawCircle(c, 10, _fill(cream));
      canvas.drawCircle(c, 4, _fill(red));
    } else {
      canvas.drawCircle(c, 30, _fill(ink));
    }
  }
  canvas.drawCircle(Offset.zero, 36, _fill(cream));
  canvas.drawCircle(Offset.zero, 36, _stroke(ink, 2.5));
  canvas.drawCircle(Offset.zero, 13, _fill(ink));
  final ring = GameLocale.select(
    ko: '최후의 1인 · 최후의 1인 · ',
    en: 'LAST ONE · LAST ONE · ',
    zhHans: '最后一人 · 最后一人 · ',
    zhHant: '最後一人 · 最後一人 · ',
  ).characters.toList();
  for (var i = 0; i < ring.length; i++) {
    final a = -math.pi / 2 + i * math.pi * 2 / ring.length;
    final painter = TextPainter(
      text: TextSpan(
        text: ring[i],
        style: MosiFonts.sans(
          size: 9,
          weight: FontWeight.w700,
          color: ink,
          height: 1,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    canvas.save();
    canvas.translate(24 * math.cos(a), 24 * math.sin(a));
    canvas.rotate(a + math.pi / 2);
    painter.paint(canvas, Offset(-painter.width / 2, -painter.height / 2));
    canvas.restore();
  }
  canvas.restore();

  // 인원 표시
  final badge = RRect.fromRectAndRadius(
    const Rect.fromLTWH(238, 18, 44, 22),
    Radius.zero,
  );
  canvas.drawRRect(badge, _fill(cream));
  canvas.drawRRect(badge, _stroke(ink, 1.5));
  _text(
    canvas,
    _russianRoulettePlayerRange,
    260,
    34,
    _grotesk(14, ink, 0.5),
    align: TextAlign.center,
    maxWidth: 44,
  );

  // 아래 제목 띠
  canvas.drawRect(const Rect.fromLTWH(0, 290, 300, 6), _fill(ink));
  canvas.drawRect(const Rect.fromLTWH(0, 296, 300, 2), _fill(cream));
  const band = Rect.fromLTWH(0, 298, 300, 102);
  canvas.drawRect(
    band,
    Paint()
      ..shader = const RadialGradient(
        center: Alignment(0, -1),
        radius: 1.2,
        colors: [Color(0xFFC42824), red, Color(0xFF8E1715)],
        stops: [0, 0.45, 1],
      ).createShader(band),
  );
  _text(
    canvas,
    displayName,
    150,
    356,
    _plex(36, cream),
    align: TextAlign.center,
    maxWidth: 280,
  );
  final line = _stroke(cream.withValues(alpha: 0.7), 1);
  canvas.drawLine(const Offset(52, 377), const Offset(80, 377), line);
  canvas.drawLine(const Offset(220, 377), const Offset(248, 377), line);
  _text(
    canvas,
    englishName,
    150,
    381,
    _grotesk(10, cream, 3.2),
    align: TextAlign.center,
    maxWidth: 136,
  );
}

/// CSS `linear-gradient(<deg>, …)`와 같은 축으로 [rect]를 칠하는 셰이더입니다.
/// 색 경계를 딱 끊으려면 같은 위치에 색을 두 번 둡니다(시안의 흑·빨강·백 사선).
Shader _cssLinearShader(
  Rect rect,
  double degrees,
  List<Color> colors,
  List<double> stops,
) {
  final a = degrees * math.pi / 180;
  final dir = Offset(math.sin(a), -math.cos(a));
  final length =
      (rect.width * math.sin(a)).abs() + (rect.height * math.cos(a)).abs();
  final half = dir * (length / 2);
  return ui.Gradient.linear(
    rect.center - half,
    rect.center + half,
    colors,
    stops,
  );
}

/// ELEVEN 사선 카드의 흑 → 빨간 선 → 백 색 배열입니다.
List<Color> _elevenSplitColors() => const [
  Color(0xFF1B1B1B),
  Color(0xFF1B1B1B),
  Color(0xFFE23A3A),
  Color(0xFFE23A3A),
  Color(0xFFF7F0E4),
  Color(0xFFF7F0E4),
];

/// ELEVEN 표지(H1 · 색만 보고 읽어라): 어두운 테이블 가운데에 흑·백으로 갈린
/// 카드와 빨간 물음표, 주변에 흐릿한 후보 숫자, 아래 먹색 제목 띠.
void _paintEleven(Canvas canvas, String displayName, String englishName) {
  const ink = Color(0xFF141414);
  const cream = Color(0xFFF7F0E4);
  const red = Color(0xFFE23A3A);

  canvas.drawRect(const Rect.fromLTWH(0, 0, 300, 400), _fill(ink));
  const picture = Rect.fromLTWH(0, 0, 300, 296);
  canvas.drawRect(
    picture,
    Paint()
      ..shader = ui.Gradient.radial(
        const Offset(150, 140),
        200,
        const [Color(0xFF3A3735), Color(0xFF262524), ink],
        const [0, 0.45, 1],
      ),
  );

  // 흐릿한 후보 숫자: 상대가 낸 숫자를 추측하는 느낌.
  void hint(
    String value,
    double left,
    double top,
    double size,
    Color color,
    double degrees, {
    bool fromRight = false,
  }) {
    final painter = TextPainter(
      text: TextSpan(
        text: value,
        style: TextStyle(
          fontFamily: 'StardosStencil',
          fontWeight: FontWeight.w700,
          fontSize: size,
          height: 1.2,
          color: color,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final x = fromRight ? 300 - left - painter.width : left;
    canvas.save();
    canvas.translate(x + painter.width / 2, top + painter.height / 2);
    canvas.rotate(degrees * math.pi / 180);
    painter.paint(canvas, Offset(-painter.width / 2, -painter.height / 2));
    canvas.restore();
  }

  hint('0', 22, 92, 30, cream.withValues(alpha: 0.32), -10);
  hint('4', 40, 170, 34, cream.withValues(alpha: 0.22), 6);
  hint('8', 28, 84, 36, cream.withValues(alpha: 0.36), 8, fromRight: true);
  hint('2', 40, 160, 30, cream.withValues(alpha: 0.24), -6, fromRight: true);
  hint('11', 18, 212, 40, red.withValues(alpha: 0.7), 4, fromRight: true);

  // 가운데 카드: 126° 사선 위는 흑, 아래는 백, 사이에 빨간 선.
  const cardRect = Rect.fromLTWH(92, 40, 116, 156);
  final card = RRect.fromRectAndRadius(cardRect, const Radius.circular(16));
  canvas.drawRRect(card.inflate(6), _fill(cream.withValues(alpha: 0.06)));
  canvas.drawRRect(
    card.shift(const Offset(0, 7)),
    _fill(const Color(0xFF000000)),
  );
  canvas.drawRRect(
    card,
    Paint()
      ..shader = _cssLinearShader(cardRect, 126, _elevenSplitColors(), const [
        0,
        0.49,
        0.49,
        0.515,
        0.515,
        1,
      ]),
  );
  canvas.drawRRect(
    RRect.fromRectAndRadius(cardRect.deflate(9), const Radius.circular(9)),
    _stroke(const Color(0x99B9AE9C), 1),
  );
  canvas.drawRRect(card.deflate(1.5), _stroke(ink, 3));
  final mark = TextPainter(
    text: TextSpan(
      text: '?',
      style: TextStyle(
        fontFamily: 'StardosStencil',
        fontWeight: FontWeight.w700,
        fontSize: 86,
        height: 1,
        foreground: _stroke(ink, 6),
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  final markFill = TextPainter(
    text: const TextSpan(
      text: '?',
      style: TextStyle(
        fontFamily: 'StardosStencil',
        fontWeight: FontWeight.w700,
        fontSize: 86,
        height: 1,
        color: red,
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  final markAt =
      cardRect.center - Offset(markFill.width / 2, markFill.height / 2);
  mark.paint(canvas, markAt);
  markFill.paint(canvas, markAt);

  // 아래 제목 띠
  canvas.drawRect(
    const Rect.fromLTWH(0, 290, 300, 6),
    _fill(const Color(0xFFC9242A)),
  );
  _text(
    canvas,
    displayName,
    150,
    352,
    _plex(34, cream),
    align: TextAlign.center,
    maxWidth: 280,
  );
  _text(
    canvas,
    '$englishName · 1 VS 1 MIND GAME',
    150,
    378,
    _grotesk(10, const Color(0xFFB9AE9C), 3.2),
    align: TextAlign.center,
    maxWidth: 270,
  );
}

//=======================캔버스 도우미==============================
Paint _fill(Color color) => Paint()..color = color;

Paint _stroke(Color color, double width) => Paint()
  ..color = color
  ..style = PaintingStyle.stroke
  ..strokeWidth = width
  ..strokeJoin = StrokeJoin.round;

/// SVG `<text>`처럼 기준선 [y]에 글자를 놓습니다.
void _text(
  Canvas canvas,
  String text,
  double x,
  double y,
  TextStyle style, {
  TextAlign align = TextAlign.left,
  double maxWidth = 276,
}) => _coverText(
  canvas,
  text,
  Offset(x, y),
  style,
  maxWidth: maxWidth,
  align: align,
);

TextStyle _playfair(double size, Color color) =>
    MosiFonts.playfair(size: size, color: color, height: 1);

TextStyle _plex(double size, Color color) => MosiFonts.sans(
  size: size,
  weight: FontWeight.w700,
  color: color,
  height: 1,
);

TextStyle _grotesk(double size, Color color, double spacing) =>
    MosiFonts.grotesk(
      size: size,
      color: color,
      letterSpacing: spacing,
      height: 1,
    );

/// (tx,ty) 이동 후 (cx,cy) 기준 회전 — SVG `translate() rotate(a cx cy)`.
void _withTransform(
  Canvas canvas,
  double tx,
  double ty,
  double degrees,
  double cx,
  double cy,
  void Function() draw,
) {
  canvas.save();
  canvas.translate(tx, ty);
  if (degrees != 0) {
    canvas.translate(cx, cy);
    canvas.rotate(degrees * math.pi / 180);
    canvas.translate(-cx, -cy);
  }
  draw();
  canvas.restore();
}

//=======================라이어스 포커 · 세 장의 거짓말==============================
void _paintLiar(Canvas canvas, String displayName, String englishName) {
  const ink = Color(0xFF17110F);
  const bone = Color(0xFFF2EADB);
  // 빨강을 빼고 먹갈 톤으로 가라앉힌 표지(C안)입니다.
  const corner = Color(0xFF4A3328);
  // HTML 시안의 전면은 책등이 아니라 200×320 판화 한 장입니다. 선반에서
  // 전면을 볼 때 왼쪽 책등이 섞여 보이지 않도록 이 캔버스에는 그리지 않습니다.
  canvas.drawRect(const Rect.fromLTWH(0, 0, 300, 400), _fill(ink));
  final topCorner = Path()
    ..moveTo(0, 0)
    ..lineTo(225, 0)
    ..lineTo(0, 312.5)
    ..close();
  final brownCorner = Path()
    ..moveTo(300, 150)
    ..lineTo(300, 400)
    ..lineTo(90, 400)
    ..close();
  canvas.drawPath(topCorner, _fill(corner));
  canvas.drawPath(brownCorner, _fill(const Color(0xFF2B1F1B)));

  _text(
    canvas,
    displayName,
    24,
    62,
    const TextStyle(
      fontFamily: 'DoHyeon',
      fontSize: 42,
      height: 1,
      color: bone,
    ),
    maxWidth: 190,
  );
  _text(
    canvas,
    'THE LIARS',
    27,
    82,
    _grotesk(8.5, bone.withValues(alpha: .85), 4.5),
    maxWidth: 180,
  );
  _paintLiarMask(canvas);
  _paintLiarGrain(canvas);
  canvas.drawRect(
    const Rect.fromLTWH(0, 0, 300, 400),
    Paint()
      ..shader = const RadialGradient(
        center: Alignment(.05, -.12),
        radius: 1.08,
        colors: [Color(0x00000000), Color(0x99000000)],
        stops: [.48, 1],
      ).createShader(const Rect.fromLTWH(0, 0, 300, 400)),
  );
}

/// 원본 SVG의 `translate(104 196) scale(1.38)` 가면·왕관을 300×400
/// 표지 비율로 옮긴 것입니다. 왕관 하단은 시안처럼 표지 아래에서 잘립니다.
void _paintLiarMask(Canvas canvas) {
  const ink = Color(0xFF17110F);
  const bone = Color(0xFFF2EADB);
  // 왕관은 어두운 갈색에 금 테두리, 입은 금색입니다(C안).
  const crownFill = Color(0xFF3A2A23);
  const gold = Color(0xFFE2C27E);
  canvas.save();
  canvas.translate(156, 245);
  canvas.scale(2.07, 1.725);
  final crown = Path()
    ..moveTo(-70, 70)
    ..lineTo(-30, 40)
    ..lineTo(-8, 92)
    ..lineTo(10, 44)
    ..lineTo(40, 96)
    ..lineTo(52, 42)
    ..lineTo(90, 74)
    ..lineTo(80, 140)
    ..lineTo(-80, 140)
    ..close();
  canvas.drawPath(crown, _fill(crownFill));
  canvas.drawPath(crown, _stroke(gold, 1.8));
  canvas.drawPath(
    Path()
      ..moveTo(-46, 64)
      ..lineTo(-24, 52)
      ..lineTo(-14, 100)
      ..close(),
    _fill(gold.withValues(alpha: .3)),
  );
  canvas.drawPath(
    Path()
      ..moveTo(30, 60)
      ..lineTo(46, 104)
      ..lineTo(56, 58)
      ..close(),
    _fill(gold.withValues(alpha: .3)),
  );
  final head = Path()
    ..moveTo(-46, -56)
    ..cubicTo(-40, -92, 40, -92, 46, -56)
    ..cubicTo(54, -10, 40, 40, 0, 58)
    ..cubicTo(-40, 40, -54, -10, -46, -56)
    ..close();
  canvas.drawPath(head, _fill(bone));
  canvas.save();
  canvas.clipRect(const Rect.fromLTWH(0, -86, 54, 148));
  canvas.drawPath(head, _fill(ink));
  canvas.restore();
  canvas.drawCircle(const Offset(-20, -22), 10, _stroke(ink, 5));
  final cross = _stroke(bone, 5)..strokeCap = StrokeCap.square;
  canvas.drawLine(const Offset(12, -32), const Offset(32, -12), cross);
  canvas.drawLine(const Offset(32, -32), const Offset(12, -12), cross);
  final smile = Path()
    ..moveTo(-30, 8)
    ..quadraticBezierTo(0, 40, 36, 4)
    ..quadraticBezierTo(30, 30, 0, 34)
    ..quadraticBezierTo(-22, 30, -30, 8)
    ..close();
  canvas.drawPath(smile, _fill(gold));
  canvas.drawPath(smile, _stroke(ink, 2.6));
  for (var x = -24.0; x <= 26; x += 10) {
    canvas.drawLine(
      Offset(x, 12 + (x + 24) * .12),
      Offset(x - 2, 22 + (x + 24) * .12),
      _stroke(ink, 1.5),
    );
  }
  canvas.restore();
}

/// SVG turbulence의 종이·잉크 입자를 외부 이미지 없이 고정된 판화 질감으로
/// 바꿉니다. 좌표가 고정되어 표지가 리빌드되어도 깜빡이지 않습니다.
void _paintLiarGrain(Canvas canvas) {
  const light = Color(0xFFF2EADB);
  const dark = Color(0xFF080504);
  for (var index = 0; index < 300; index++) {
    final x = ((index * 47.3) % 300) + ((index % 4) * .19);
    final y = ((index * 71.7) % 400) + ((index % 7) * .13);
    final length = 1 + (index % 5) * .75;
    canvas.drawLine(
      Offset(x, y),
      Offset(x + length, y + (index.isEven ? .2 : -.2)),
      _stroke(
        (index % 3 == 0 ? light : dark).withValues(alpha: .045),
        index % 11 == 0 ? 1.1 : .55,
      ),
    );
  }
}

//=======================파이널콜 · 네 장의 손패==============================
void _paintFinal(Canvas canvas, String displayName, String englishName) {
  canvas.drawRect(
    const Rect.fromLTWH(0, 0, 300, 400),
    _fill(MosiGameArt.finalCall.spineColor),
  );
  canvas.drawCircle(
    const Offset(150, 300),
    170,
    _stroke(const Color(0xFFDCD8CF), 1.5),
  );
  canvas.drawCircle(
    const Offset(40, 360),
    110,
    _stroke(const Color(0xFFDCD8CF), 1.5),
  );
  _text(
    canvas,
    englishName.toUpperCase(),
    24,
    84,
    _playfair(40, const Color(0xFF141414)),
  );
  canvas.drawRect(
    const Rect.fromLTWH(22, 94, 134, 12),
    _fill(const Color(0xFFE5DB00)),
  );
  if (displayName.toUpperCase() != englishName.toUpperCase()) {
    _text(canvas, displayName, 26, 128, _plex(14, const Color(0xFF141414)));
  }
  canvas.drawOval(
    Rect.fromCenter(center: const Offset(150, 356), width: 240, height: 22),
    _fill(const Color(0xFFD2CEC5)),
  );

  void card(String number, Color line) {
    final rect = RRect.fromRectAndRadius(
      const Rect.fromLTWH(0, 0, 110, 154),
      const Radius.circular(6),
    );
    canvas.drawRRect(rect, _fill(const Color(0xFF111111)));
    canvas.drawRRect(rect, _stroke(const Color(0xFF000000), 2));
    canvas.drawRect(const Rect.fromLTWH(8, 8, 94, 138), _stroke(line, 1.6));
    canvas.drawRect(const Rect.fromLTWH(14, 14, 82, 126), _stroke(line, 0.8));
    final corners = _stroke(line, 1.4);
    canvas.drawLine(const Offset(8, 26), const Offset(26, 8), corners);
    canvas.drawLine(const Offset(84, 8), const Offset(102, 26), corners);
    canvas.drawLine(const Offset(8, 128), const Offset(26, 146), corners);
    canvas.drawLine(const Offset(84, 146), const Offset(102, 128), corners);
    _text(
      canvas,
      number,
      55,
      96,
      _playfair(52, MosiColors.white),
      align: TextAlign.center,
    );
  }

  _withTransform(
    canvas,
    95,
    196,
    -27,
    55,
    154,
    () => card('7', const Color(0xFFE0302E)),
  );
  _withTransform(
    canvas,
    95,
    196,
    -9,
    55,
    154,
    () => card('3', const Color(0xFFE0302E)),
  );
  _withTransform(
    canvas,
    95,
    196,
    9,
    55,
    154,
    () => card('2', const Color(0xFFE5DB00)),
  );
  _withTransform(
    canvas,
    95,
    196,
    27,
    55,
    154,
    () => card('7', const Color(0xFF2F5BEA)),
  );
  _text(
    canvas,
    'MOSIGAME',
    276,
    386,
    _grotesk(10, const Color(0xFF141414), 2.5),
    align: TextAlign.right,
  );
}

//=======================마피아==============================
void _paintMafia(Canvas canvas, String displayName, String englishName) {
  final night = MosiGameArt.mafia.spineColor;
  const gold = Color(0xFFFFC400);
  canvas.drawRect(const Rect.fromLTWH(0, 0, 300, 400), _fill(night));
  canvas.drawCircle(const Offset(206, 92), 56, _fill(gold));
  canvas.drawCircle(const Offset(206, 92), 56, _stroke(MosiColors.ink, 3));
  canvas.drawCircle(const Offset(226, 80), 56, _fill(night));
  final star = _fill(MosiColors.white);
  canvas.drawCircle(const Offset(40, 40), 3, star);
  canvas.drawCircle(const Offset(96, 70), 2.5, star);
  canvas.drawCircle(const Offset(130, 28), 3, star);
  canvas.drawCircle(const Offset(268, 170), 2, star);
  final skyline = Path()
    ..moveTo(0, 230)
    ..relativeLineTo(40, 0)
    ..relativeLineTo(0, -40)
    ..relativeLineTo(36, 0)
    ..relativeLineTo(0, 24)
    ..relativeLineTo(30, 0)
    ..relativeLineTo(0, -60)
    ..relativeLineTo(52, 0)
    ..relativeLineTo(0, 46)
    ..relativeLineTo(34, 0)
    ..relativeLineTo(0, -30)
    ..relativeLineTo(46, 0)
    ..relativeLineTo(0, 40)
    ..relativeLineTo(62, 0)
    ..relativeLineTo(0, 190)
    ..lineTo(0, 420)
    ..close();
  canvas.drawPath(skyline, _fill(const Color(0xFF212730)));
  canvas.drawPath(skyline, _stroke(MosiColors.ink, 3));
  final window = _fill(gold);
  canvas.drawRect(const Rect.fromLTWH(12, 246, 18, 22), window);
  canvas.drawRect(const Rect.fromLTWH(50, 210, 16, 20), window);
  canvas.drawRect(
    const Rect.fromLTWH(116, 172, 34, 40),
    _fill(const Color(0xFF000000)),
  );
  canvas.drawRect(const Rect.fromLTWH(116, 172, 34, 40), _stroke(gold, 2));
  final eye = _fill(const Color(0xFFFF0000));
  canvas.drawOval(
    Rect.fromCenter(center: const Offset(126, 192), width: 8, height: 5.2),
    eye,
  );
  canvas.drawOval(
    Rect.fromCenter(center: const Offset(140, 192), width: 8, height: 5.2),
    eye,
  );
  canvas.drawRect(const Rect.fromLTWH(198, 198, 18, 22), window);
  canvas.drawRect(const Rect.fromLTWH(250, 214, 18, 22), window);
  canvas.drawRect(
    const Rect.fromLTWH(0, 292, 300, 108),
    _fill(const Color(0xFFFF0000)),
  );
  canvas.drawLine(
    const Offset(0, 292),
    const Offset(300, 292),
    _stroke(MosiColors.ink, 3),
  );
  _text(
    canvas,
    displayName,
    150,
    352,
    MosiFonts.sans(
      size: 56,
      weight: FontWeight.w700,
      color: MosiColors.white,
      letterSpacing: -2,
      height: 1,
    ),
    align: TextAlign.center,
  );
  if (displayName.toUpperCase() != englishName.toUpperCase()) {
    _text(
      canvas,
      englishName.toUpperCase(),
      150,
      382,
      _grotesk(16, night, 8),
      align: TextAlign.center,
    );
  }
}

void _paintHoldem(Canvas canvas) {
  const felt = Color(0xFF0A5B3E);
  const deep = Color(0xFF063B2B);
  const ivory = Color(0xFFF7F1DE);
  const gold = Color(0xFFD7B56D);
  canvas.drawRect(const Rect.fromLTWH(0, 0, 300, 400), _fill(deep));
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      const Rect.fromLTWH(22, 34, 256, 250),
      const Radius.circular(118),
    ),
    _fill(felt),
  );
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      const Rect.fromLTWH(22, 34, 256, 250),
      const Radius.circular(118),
    ),
    _stroke(gold, 5),
  );
  _text(canvas, 'A', 91, 196, _playfair(96, ivory), align: TextAlign.center);
  _text(canvas, '♠', 207, 202, _playfair(92, ivory), align: TextAlign.center);
  _text(
    canvas,
    "TEXAS HOLD'EM",
    150,
    334,
    _grotesk(21, gold, 3),
    align: TextAlign.center,
  );
  _text(
    canvas,
    'MOSIGAME',
    150,
    370,
    _grotesk(12, ivory, 5),
    align: TextAlign.center,
  );
}

void _paintYut(
  Canvas canvas,
  String gameId,
  String displayName,
  String englishName,
) {
  final edition = gameId == 'strategy_yut_edition';
  final strategy = gameId != 'yut';
  final art = MosiGameArt.of(gameId);
  final ground = edition ? const Color(0xFF101747) : art.shelfTheme.ground;
  final ink = edition ? const Color(0xFFF2D58F) : const Color(0xFFF5EEDC);
  final line = edition ? const Color(0xFFC99A48) : const Color(0xFF203C42);
  canvas.drawRect(const Rect.fromLTWH(0, 0, 300, 400), _fill(ground));

  // Quiet Korean pattern around the title keeps the three covers related while
  // the board geometry and palette distinguish the strategy edition.
  for (var i = -1; i < 5; i++) {
    final x = 28.0 + i * 62;
    canvas.drawCircle(
      Offset(x, 24),
      22,
      _stroke(line.withValues(alpha: .55), 1),
    );
    canvas.drawCircle(
      Offset(x, 24),
      13,
      _stroke(line.withValues(alpha: .4), 1),
    );
  }
  _text(
    canvas,
    displayName,
    150,
    104,
    MosiFonts.sans(
      size: displayName.length > 8 ? 25 : 32,
      weight: FontWeight.w900,
      color: ink,
      letterSpacing: -1,
      height: 1,
    ),
    align: TextAlign.center,
  );
  _text(
    canvas,
    englishName.toUpperCase(),
    150,
    132,
    _grotesk(10, ink.withValues(alpha: .82), 2.2),
    align: TextAlign.center,
  );

  final board = RRect.fromRectAndRadius(
    const Rect.fromLTWH(35, 168, 230, 184),
    const Radius.circular(16),
  );
  canvas.drawRRect(board, _fill(edition ? const Color(0xFF18235F) : ink));
  canvas.drawRRect(board, _stroke(line, 3));
  final track = Path()
    ..moveTo(150, 194)
    ..lineTo(236, 260)
    ..lineTo(150, 326)
    ..lineTo(64, 260)
    ..close();
  canvas.drawPath(track, _stroke(edition ? ink : line, 5));
  canvas.drawLine(
    const Offset(64, 260),
    const Offset(236, 260),
    _stroke(edition ? ink : line, 4),
  );
  canvas.drawLine(
    const Offset(150, 194),
    const Offset(150, 326),
    _stroke(edition ? ink : line, 4),
  );
  for (final point in const [
    Offset(150, 194),
    Offset(236, 260),
    Offset(150, 326),
    Offset(64, 260),
    Offset(150, 260),
  ]) {
    canvas.drawCircle(point, 9, _fill(edition ? line : art.accent));
    canvas.drawCircle(point, 9, _stroke(edition ? ink : line, 2));
  }

  for (var i = 0; i < 4; i++) {
    canvas.save();
    canvas.translate(60 + i * 52, 365);
    canvas.rotate((i - 1.5) * .08);
    final stickColor = !strategy && i == 0
        ? const Color(0xFFB83D37)
        : edition
        ? const Color(0xFFE6D2A2)
        : const Color(0xFFD7B878);
    final stick = RRect.fromRectAndRadius(
      const Rect.fromLTWH(0, -38, 16, 50),
      const Radius.circular(8),
    );
    canvas.drawRRect(stick, _fill(stickColor));
    canvas.drawRRect(stick, _stroke(line, 2));
    canvas.restore();
  }
  _text(
    canvas,
    'MOSIGAME',
    150,
    397,
    _grotesk(8, ink.withValues(alpha: .72), 3),
    align: TextAlign.center,
  );
}

//=======================선반 위 상자 옆면==============================
/// 선반에 꽂힌 상자의 옆면입니다. 누르면 그 게임을 고릅니다.
class MosiGameSpine extends StatelessWidget {
  const MosiGameSpine({
    super.key,
    required this.gameId,
    required this.onTap,
    this.fallbackName,
    this.displayName,
    this.englishName,
    this.deep = MosiColors.navy,
    this.width = 46,
    this.height = 288,
  });

  final String gameId;
  final VoidCallback onTap;
  final String? fallbackName;
  final String? displayName;
  final String? englishName;
  final Color deep;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    final art = MosiGameArt.of(gameId, fallbackName: fallbackName);
    final localizedTitle = displayName?.trim().isNotEmpty == true
        ? displayName!.trim()
        : _localizedGameTitle(art);
    final englishTitleValue = englishName?.trim().isNotEmpty == true
        ? englishName!.trim()
        : art.englishName;
    final englishTitle = Text(
      englishTitleValue,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: gameId == 'mafia'
          ? MosiFonts.grotesk(size: 16, color: art.spineText, letterSpacing: 4)
          : MosiFonts.playfair(
              size: 18,
              color: art.spineText,
              letterSpacing: 1,
            ),
    );
    if (gameId == 'final_call') {
      return Semantics(
        button: true,
        label: GameLocale.select(
          ko: '$localizedTitle 선택',
          en: 'Select $localizedTitle',
          zhHans: '选择 $localizedTitle',
          zhHant: '選擇 $localizedTitle',
        ),
        excludeSemantics: true,
        child: GestureDetector(
          onTap: onTap,
          child: _FinalCallSpine(
            title: englishTitleValue,
            deep: deep,
            width: width,
            height: height,
          ),
        ),
      );
    }
    if (gameId == 'eleven') {
      return Semantics(
        button: true,
        label: GameLocale.select(
          ko: '$localizedTitle 선택',
          en: 'Select $localizedTitle',
          zhHans: '选择 $localizedTitle',
          zhHant: '選擇 $localizedTitle',
        ),
        excludeSemantics: true,
        child: GestureDetector(
          onTap: onTap,
          child: _ElevenSpine(
            title: localizedTitle,
            deep: deep,
            width: width,
            height: height,
          ),
        ),
      );
    }
    if (gameId == 'russian_roulette') {
      return Semantics(
        button: true,
        label: GameLocale.select(
          ko: '$localizedTitle 선택',
          en: 'Select $localizedTitle',
          zhHans: '选择 $localizedTitle',
          zhHant: '選擇 $localizedTitle',
        ),
        excludeSemantics: true,
        child: GestureDetector(
          onTap: onTap,
          child: _RouletteSpine(
            title: localizedTitle,
            deep: deep,
            width: width,
            height: height,
          ),
        ),
      );
    }
    return Semantics(
      button: true,
      label: GameLocale.select(
        ko: '$localizedTitle 선택',
        en: 'Select $localizedTitle',
        zhHans: '选择 $localizedTitle',
        zhHant: '選擇 $localizedTitle',
      ),
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: width,
          height: height,
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: art.spineColor,
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: MosiColors.ink, width: 3),
            boxShadow: [BoxShadow(color: deep, offset: const Offset(5, 5))],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _SpineBadge(gameId: gameId),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: RotatedBox(
                    quarterTurns: 1,
                    child: Center(child: englishTitle),
                  ),
                ),
              ),
              switch (gameId) {
                'final_call' => Container(
                  width: 8,
                  height: 22,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE5DB00),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                'mafia' => Container(
                  width: 18,
                  height: 18,
                  decoration: const BoxDecoration(
                    color: Color(0xFFFF0000),
                    shape: BoxShape.circle,
                  ),
                ),
                _ => RotatedBox(
                  quarterTurns: 1,
                  child: Text(
                    localizedTitle,
                    style: MosiFonts.sans(
                      size: 11,
                      weight: FontWeight.w700,
                      color: art.spineText,
                    ),
                  ),
                ),
              },
            ],
          ),
        ),
      ),
    );
  }
}

/// New Yut covers can also appear in contexts without a GameInfo object.
/// Keep those covers in sync with the app language instead of falling back to
/// the Korean catalog label.
String _localizedGameTitle(MosiGameArt art) => switch (art.id) {
  'yut' => GameLocale.select(
    ko: '윷놀이',
    en: 'Yut Nori',
    zhHans: '掷柶游戏',
    zhHant: '擲柶遊戲',
  ),
  'strategy_yut' => GameLocale.select(
    ko: '전략 윷놀이',
    en: 'Strategy Yut',
    zhHans: '策略掷柶',
    zhHant: '策略擲柶',
  ),
  'strategy_yut_edition' => GameLocale.select(
    ko: '전략 윷놀이 에디션',
    en: 'Strategy Yut · Edition',
    zhHans: '策略掷柶 · 特别版',
    zhHant: '策略擲柶 · 特別版',
  ),
  'liars_poker' => GameLocale.select(
    ko: '라이어스 포커',
    en: "Liar's Poker",
    zhHans: '骗子扑克',
    zhHant: '騙子撲克',
  ),
  'final_call' => GameLocale.select(
    ko: '파이널 콜',
    en: 'Final Call',
    zhHans: '最后叫牌',
    zhHant: '最後叫牌',
  ),
  'mafia' => GameLocale.select(
    ko: '마피아',
    en: 'Mafia',
    zhHans: '黑手党',
    zhHant: '黑手黨',
  ),
  'holdem' => GameLocale.select(
    ko: '텍사스 홀덤',
    en: "Texas Hold'em",
    zhHans: '德州扑克',
    zhHant: '德州撲克',
  ),
  'russian_roulette' => GameLocale.select(
    ko: '러시안 룰렛',
    en: 'Russian Roulette',
    zhHans: '俄罗斯轮盘',
    zhHant: '俄羅斯輪盤',
  ),
  'eleven' => GameLocale.select(
    ko: '일레븐',
    en: 'ELEVEN',
    zhHans: 'ELEVEN',
    zhHant: 'ELEVEN',
  ),
  _ => art.koreanName,
};

class _SpineBadge extends StatelessWidget {
  const _SpineBadge({required this.gameId});

  final String gameId;

  @override
  Widget build(BuildContext context) {
    final (background, border, label, labelColor) = switch (gameId) {
      'final_call' => (
        const Color(0xFF111111),
        const Color(0xFFE0302E),
        '7',
        MosiColors.white,
      ),
      'mafia' => (const Color(0xFFFFC400), MosiColors.ink, '', MosiColors.ink),
      'russian_roulette' => (
        const Color(0xFF121110),
        const Color(0xFFECE3D0),
        '•',
        const Color(0xFFB3201F),
      ),
      'eleven' => (
        const Color(0xFF1B1B1B),
        const Color(0xFFF7F0E4),
        '11',
        const Color(0xFFF7F0E4),
      ),
      _ => (MosiColors.white, MosiColors.ink, 'A', MosiColors.ink),
    };
    return Container(
      width: 22,
      height: 30,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(gameId == 'mafia' ? 11 : 3),
        border: Border.all(color: border, width: 1.5),
      ),
      child: Text(
        label,
        style: MosiFonts.playfair(size: 14, color: labelColor),
      ),
    );
  }
}

/// 아직 비어 있는 선반 칸입니다.
class MosiEmptySpine extends StatelessWidget {
  const MosiEmptySpine({super.key, required this.color, this.height = 266});

  final Color color;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '곧 나올 게임'.localized,
      excludeSemantics: true,
      child: MosiDashedBorder(
        color: color,
        radius: 4,
        child: SizedBox(
          width: 46,
          height: height,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Icon(Icons.add_rounded, size: 16, color: color),
                RotatedBox(
                  quarterTurns: 1,
                  child: Text(
                    'COMING SOON',
                    style: MosiFonts.grotesk(
                      size: 12,
                      color: color,
                      letterSpacing: 3,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

//=======================자리 배치 테마==============================
/// 좌우 팀 자리배치에서 한 진영의 표시를 정의합니다.
@immutable
class MosiSeatTeamSide {
  const MosiSeatTeamSide({
    required this.nameKo,
    required this.nameEn,
    required this.nameZhHans,
    required this.nameZhHant,
    required this.markKo,
    required this.markEn,
    required this.markZhHans,
    required this.markZhHant,
    required this.accent,
    required this.zone,
    required this.badge,
    required this.badgeFg,
  });

  final String nameKo;
  final String nameEn;
  final String nameZhHans;
  final String nameZhHant;
  final String markKo;
  final String markEn;
  final String markZhHans;
  final String markZhHant;
  final Color accent;
  final Color zone;
  final Color badge;
  final Color badgeFg;

  String get name => GameLocale.select(
    ko: nameKo,
    en: nameEn,
    zhHans: nameZhHans,
    zhHant: nameZhHant,
  );

  String get mark => GameLocale.select(
    ko: markKo,
    en: markEn,
    zhHans: markZhHans,
    zhHant: markZhHant,
  );
}

/// 짝수 좌석은 왼쪽, 홀수 좌석은 오른쪽인 4인 팀전 자리배치입니다.
@immutable
class MosiSeatTeams {
  const MosiSeatTeams({
    required this.left,
    required this.right,
    required this.divider,
  });

  final MosiSeatTeamSide left;
  final MosiSeatTeamSide right;
  final Color divider;
}

/// 자리 배치 화면(시안 SeatSync)의 게임별 색입니다.
@immutable
class MosiSeatTheme {
  const MosiSeatTheme({
    required this.ground,
    required this.deep,
    required this.table,
    required this.dots,
    required this.pill,
    required this.pillLine,
    required this.button,
    required this.buttonFg,
    required this.selected,
    required this.ring,
    this.teams,
    this.tableFit = 0.93,
    this.tableDy = -0.014,
  });

  final Color ground;
  final Color deep;
  final Color table;
  final Color dots;
  final Color pill;
  final Color pillLine;
  final Color button;
  final Color buttonFg;
  final Color selected;
  final Color ring;
  final MosiSeatTeams? teams;

  /// 플랫 테이블이 실제 테이블 그림의 '보이는 원'과 맞도록 하는 비율·위치입니다.
  final double tableFit;
  final double tableDy;

  static const liarsPoker = MosiSeatTheme(
    // 라이어스의 카드·게임 배경과 같은 어두운 월넛, 양피지, 황동 팔레트입니다.
    // 자리 배치에서 설정 완료 후 게임 화면으로 확대될 때 보라색 카지노
    // 에셋이 끼어들지 않도록 게임별 색상도 같은 콘셉트로 맞춥니다.
    ground: Color(0xFF1A0906),
    deep: Color(0xFF140805),
    table: Color(0xFF351707),
    dots: Color(0x12E6D8BC),
    pill: Color(0xB321100B),
    pillLine: Color(0xAAB9A782),
    button: Color(0xFFB9A782),
    buttonFg: Color(0xFF17110F),
    selected: Color(0xFFF2EADB),
    ring: Color(0xAAB9A782),
    tableFit: 0.921,
    tableDy: -0.0144,
  );

  static const finalCall = MosiSeatTheme(
    ground: Color(0xFF141414),
    deep: Color(0xFF000000),
    table: Color(0xFFF7F6F2),
    dots: Color(0x12FFFFFF),
    pill: Color(0x14FFFFFF),
    pillLine: Color(0x99E5DB00),
    button: Color(0xFFE5DB00),
    buttonFg: Color(0xFF141414),
    selected: Color(0xFFE5DB00),
    ring: Color(0x99E5DB00),
    tableFit: 0.937,
    tableDy: -0.0136,
  );

  static const mafia = MosiSeatTheme(
    ground: Color(0xFF10131A),
    deep: Color(0xFF000000),
    table: Color(0xFF212730),
    dots: Color(0x0FFFFFFF),
    pill: Color(0x0DFFFFFF),
    pillLine: Color(0x80FF2A2A),
    button: Color(0xFFFF2A2A),
    buttonFg: MosiColors.white,
    selected: Color(0xFFFFD6D6),
    ring: Color(0x8CFF2A2A),
  );

  static const holdem = MosiSeatTheme(
    ground: Color(0xFF07130F),
    deep: Color(0xFF031E16),
    table: Color(0xFF0A5B3E),
    dots: Color(0x12FFFFFF),
    pill: Color(0xB3063B2B),
    pillLine: Color(0x99D7B56D),
    button: Color(0xFFD7B56D),
    buttonFg: Color(0xFF101713),
    selected: Color(0xFFF7F1DE),
    ring: Color(0x99D7B56D),
    tableFit: 0.93,
  );

  static const fallback = MosiSeatTheme(
    ground: MosiColors.navy,
    deep: MosiColors.navyDeepest,
    table: MosiColors.violet,
    dots: Color(0x14FFFFFF),
    pill: Color(0x14FFFFFF),
    pillLine: Color(0x99A4D65E),
    button: MosiColors.lime,
    buttonFg: MosiColors.navy,
    selected: MosiColors.lime,
    ring: Color(0x99A4D65E),
  );

  static const russianRoulette = MosiSeatTheme(
    ground: Color(0xFF121110),
    deep: Color(0xFF080707),
    table: Color(0xFFB3201F),
    dots: Color(0x12ECE3D0),
    pill: Color(0xB37E1414),
    pillLine: Color(0x99ECE3D0),
    button: Color(0xFFECE3D0),
    buttonFg: Color(0xFF121110),
    selected: Color(0xFFB3201F),
    ring: Color(0x99ECE3D0),
    // 원탁 그림(layout_table.webp)의 테두리 지름이 그림 폭의 92%이고 가운데에 있습니다.
    tableFit: 0.92,
    tableDy: 0,
  );

  /// ELEVEN 대기실: 먹색 테이블, 빨강 선택·버튼(시안 A 토큰).
  static const eleven = MosiSeatTheme(
    ground: Color(0xFF262524),
    deep: Color(0xFF141414),
    table: Color(0xFF1B1B1B),
    dots: Color(0x09FFFFFF),
    pill: Color(0x14FFFFFF),
    pillLine: Color(0x99F7F0E4),
    button: Color(0xFFC9242A),
    buttonFg: Color(0xFFF7F0E4),
    selected: Color(0xFFC9242A),
    ring: Color(0x99F7F0E4),
  );

  static const strategyYut = MosiSeatTheme(
    ground: MosiColors.navy,
    deep: MosiColors.navyDeepest,
    table: MosiColors.violet,
    dots: Color(0x14FFFFFF),
    pill: Color(0x14FFFFFF),
    pillLine: Color(0x99A4D65E),
    button: MosiColors.lime,
    buttonFg: MosiColors.navy,
    selected: MosiColors.lime,
    ring: Color(0x99A4D65E),
    teams: MosiSeatTeams(
      left: MosiSeatTeamSide(
        nameKo: '청군',
        nameEn: 'Blue Team',
        nameZhHans: '青军',
        nameZhHant: '青軍',
        markKo: '청',
        markEn: 'B',
        markZhHans: '青',
        markZhHant: '青',
        accent: Color(0xFF71B0FF),
        zone: Color(0x323478DF),
        badge: Color(0xFF397DE7),
        badgeFg: MosiColors.white,
      ),
      right: MosiSeatTeamSide(
        nameKo: '백군',
        nameEn: 'White Team',
        nameZhHans: '白军',
        nameZhHant: '白軍',
        markKo: '백',
        markEn: 'W',
        markZhHans: '白',
        markZhHant: '白',
        accent: Color(0xFFFFF9E9),
        zone: Color(0x20F7F4EC),
        badge: Color(0xFFEAE7DF),
        badgeFg: MosiColors.navy,
      ),
      divider: MosiColors.lime,
    ),
  );

  /// 전략 윷놀이(한옥 마당): 마주 앉은 두 사람이 한 팀입니다. 짝수 자리가
  /// 청팀, 홀수 자리가 홍팀입니다.
  static const hanokYut = MosiSeatTheme(
    ground: Color(0xFFE0C28C),
    deep: Color(0xFF2A2A31),
    table: Color(0xFFE0C28C),
    dots: Color(0x142A2A31),
    pill: Color(0xFFFFFBF0),
    pillLine: Color(0x992A2A31),
    button: Color(0xFFB9301F),
    buttonFg: MosiColors.white,
    selected: Color(0xFFB9301F),
    ring: Color(0x99B9301F),
    teams: MosiSeatTeams(
      left: MosiSeatTeamSide(
        nameKo: '청팀',
        nameEn: 'Blue Team',
        nameZhHans: '青队',
        nameZhHant: '青隊',
        markKo: '청',
        markEn: 'B',
        markZhHans: '青',
        markZhHant: '青',
        accent: Color(0xFF1F5FAE),
        zone: Color(0x321F5FAE),
        badge: Color(0xFF1F5FAE),
        badgeFg: MosiColors.white,
      ),
      right: MosiSeatTeamSide(
        nameKo: '홍팀',
        nameEn: 'Red Team',
        nameZhHans: '红队',
        nameZhHant: '紅隊',
        markKo: '홍',
        markEn: 'R',
        markZhHans: '红',
        markZhHant: '紅',
        accent: Color(0xFFCB382C),
        zone: Color(0x32CB382C),
        badge: Color(0xFFCB382C),
        badgeFg: MosiColors.white,
      ),
      divider: Color(0xFFFFF6E2),
    ),
  );

  static MosiSeatTheme of(String? gameId) => switch (gameId) {
    'liars_poker' => liarsPoker,
    'final_call' => finalCall,
    'mafia' => mafia,
    'holdem' => holdem,
    'strategy_yut' => hanokYut,
    'strategy_yut_edition' => strategyYut,
    'russian_roulette' => russianRoulette,
    'eleven' => eleven,
    _ => fallback,
  };
}

//=======================ELEVEN 책등==============================
/// ELEVEN 책등(S1 · 흑백 대각선): 162° 빨간 사선으로 위는 흑, 아래는 백.
/// 위 칸에 사선 카드와 빨간 물음표, 가운데 세로 제목, 아래 백 면에 스텐실 11.
/// 시안은 110×564이며 폭에 비례해 줄입니다.
class _ElevenSpine extends StatelessWidget {
  const _ElevenSpine({
    required this.title,
    required this.deep,
    required this.width,
    required this.height,
  });

  final String title;
  final Color deep;
  final double width;
  final double height;

  static const _ink = Color(0xFF141414);
  static const _cream = Color(0xFFF7F0E4);
  static const _red = Color(0xFFE23A3A);

  @override
  Widget build(BuildContext context) {
    final s = width / 110;
    final cjk = RegExp(r'[\u3131-\uD79D\u4E00-\u9FFF]').hasMatch(title);
    final titleStyle = MosiFonts.sans(
      size: 44 * s,
      weight: FontWeight.w700,
      color: _cream,
      height: 1.08,
    );
    final label = cjk
        ? Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final ch in title.characters)
                if (ch.trim().isNotEmpty) Text(ch, style: titleStyle),
            ],
          )
        : RotatedBox(
            quarterTurns: 1,
            child: Text(
              title,
              maxLines: 1,
              style: titleStyle.copyWith(fontSize: 34 * s, height: 1),
            ),
          );
    return Container(
      width: width,
      height: height,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: const Color(0xFF111111), width: 3),
        boxShadow: [BoxShadow(color: deep, offset: const Offset(4, 4))],
      ),
      child: CustomPaint(
        painter: const _ElevenSpinePainter(),
        child: Column(
          children: [
            Container(
              height: 86 * s,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: _cream, width: 5 * s),
                ),
              ),
              child: _ElevenSplitCardIcon(width: 40 * s),
            ),
            Expanded(
              child: Padding(
                padding: EdgeInsets.fromLTRB(4, 26 * s, 4, 4),
                child: Align(
                  alignment: Alignment.topCenter,
                  child: FittedBox(fit: BoxFit.scaleDown, child: label),
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.only(bottom: 18 * s),
              child: Text(
                '11',
                style: TextStyle(
                  fontFamily: 'StardosStencil',
                  fontWeight: FontWeight.w700,
                  fontSize: 50 * s,
                  height: 1,
                  color: _ink,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ElevenSpinePainter extends CustomPainter {
  const _ElevenSpinePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = _cssLinearShader(rect, 162, _elevenSplitColors(), const [
          0,
          0.66,
          0.66,
          0.676,
          0.676,
          1,
        ]),
    );
  }

  @override
  bool shouldRepaint(_ElevenSpinePainter oldDelegate) => false;
}

/// 흑·백 사선 카드와 빨간 물음표 아이콘(책등 위 칸).
class _ElevenSplitCardIcon extends StatelessWidget {
  const _ElevenSplitCardIcon({required this.width});

  final double width;

  @override
  Widget build(BuildContext context) {
    final height = width * 54 / 40;
    final s = width / 40;
    return SizedBox(
      width: width,
      height: height,
      child: CustomPaint(
        painter: _ElevenSplitCardPainter(border: 3 * s),
        child: Center(
          child: Stack(
            alignment: Alignment.center,
            children: [
              Text(
                '?',
                style: TextStyle(
                  fontFamily: 'StardosStencil',
                  fontWeight: FontWeight.w700,
                  fontSize: 34 * s,
                  height: 1,
                  foreground: _stroke(_ElevenSpine._ink, 4 * s),
                ),
              ),
              Text(
                '?',
                style: TextStyle(
                  fontFamily: 'StardosStencil',
                  fontWeight: FontWeight.w700,
                  fontSize: 34 * s,
                  height: 1,
                  color: _ElevenSpine._red,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ElevenSplitCardPainter extends CustomPainter {
  const _ElevenSplitCardPainter({required this.border});

  final double border;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final card = RRect.fromRectAndRadius(rect, Radius.circular(border * 8 / 3));
    canvas.drawRRect(
      card,
      Paint()
        ..shader = _cssLinearShader(rect, 126, _elevenSplitColors(), const [
          0,
          0.49,
          0.49,
          0.53,
          0.53,
          1,
        ]),
    );
    canvas.drawRRect(
      card.deflate(border / 2),
      _stroke(_ElevenSpine._cream, border),
    );
  }

  @override
  bool shouldRepaint(_ElevenSplitCardPainter oldDelegate) =>
      oldDelegate.border != border;
}

//=======================러시안 룰렛 책등==============================
/// 러시안 룰렛 책등(B안): 붉은 바탕, 위쪽 먹색 칸의 작은 실린더, 세로 제목.
class _RouletteSpine extends StatelessWidget {
  const _RouletteSpine({
    required this.title,
    required this.deep,
    required this.width,
    required this.height,
  });

  final String title;
  final Color deep;
  final double width;
  final double height;

  static const _red = Color(0xFFB3201F);
  static const _ink = Color(0xFF121110);
  static const _cream = Color(0xFFECE3D0);

  @override
  Widget build(BuildContext context) {
    final cjk = RegExp(r'[\u3131-\uD79D\u4E00-\u9FFF]').hasMatch(title);
    final label = cjk
        ? Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final ch in title.characters)
                ch.trim().isEmpty
                    ? const SizedBox(height: 10)
                    : Text(
                        ch,
                        style: MosiFonts.sans(
                          size: 22,
                          weight: FontWeight.w700,
                          color: _cream,
                          height: 1.08,
                        ),
                      ),
            ],
          )
        : RotatedBox(
            quarterTurns: 1,
            child: Text(
              title,
              maxLines: 1,
              style: MosiFonts.sans(
                size: 20,
                weight: FontWeight.w700,
                color: _cream,
                height: 1,
              ),
            ),
          );
    return Container(
      width: width,
      height: height,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: _red,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: const Color(0xFF111111), width: 3),
        boxShadow: [BoxShadow(color: deep, offset: const Offset(4, 4))],
      ),
      child: Column(
        children: [
          Container(
            height: 46,
            color: _ink,
            alignment: Alignment.center,
            child: const CustomPaint(
              size: Size.square(26),
              painter: _MiniCylinderPainter(),
            ),
          ),
          Container(height: 3, color: _cream),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Center(child: FittedBox(child: label)),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              _russianRoulettePlayerRange,
              style: MosiFonts.grotesk(size: 11, color: _cream),
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniCylinderPainter extends CustomPainter {
  const _MiniCylinderPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final s = size.width / 26;
    canvas.drawCircle(c, 12 * s, _fill(const Color(0xFFB3201F)));
    canvas.drawCircle(c, 4 * s, _fill(const Color(0xFF121110)));
    for (var i = 0; i < 6; i++) {
      final a = -math.pi / 2 + i * math.pi / 3;
      canvas.drawCircle(
        c + Offset(7.5 * s * math.cos(a), 7.5 * s * math.sin(a)),
        2.4 * s,
        _fill(const Color(0xFF121110)),
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

//=======================파이널콜 표지·책등 (코드로 그림)==============================
const Color _fcRed = Color(0xFFFF5A5F);
const Color _fcBlue = Color(0xFF3D7BFF);
const Color _fcYellow = Color(0xFFFFC93C);
const Color _fcInk = Color(0xFF1B1530);

/// 외곽선과 아래 그림자를 가진 굵은 흰 글자입니다.
Widget _fcTitleText(String text, double size, {double stroke = 10}) {
  TextStyle style({Color? color, Paint? foreground}) => TextStyle(
    fontFamily: MosiFonts.body,
    package: MosiFonts.package,
    fontSize: size,
    fontWeight: FontWeight.w700,
    height: 1,
    color: foreground == null ? color : null,
    foreground: foreground,
  );
  Paint pen(double width) => Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeJoin = StrokeJoin.round
    ..color = _fcInk;
  return Stack(
    clipBehavior: Clip.none,
    children: [
      Transform.translate(
        offset: Offset(0, size * .09),
        child: Text(text, style: style(foreground: pen(stroke + 2))),
      ),
      Text(text, style: style(foreground: pen(stroke))),
      Text(text, style: style(color: Colors.white)),
    ],
  );
}

class _FcDots extends CustomPainter {
  const _FcDots();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = const Color(0x2EFFFFFF);
    for (var y = 12.0; y < size.height; y += 24) {
      for (var x = 12.0; x < size.width; x += 24) {
        canvas.drawCircle(Offset(x, y), 2, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _FcBurst extends CustomPainter {
  const _FcBurst();

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final path = Path();
    const points = 10;
    for (var i = 0; i < points * 2; i++) {
      final angle = -math.pi / 2 + i * math.pi / points;
      final radius = size.width / 2 * (i.isEven ? 1 : .68);
      final point = center + Offset(math.cos(angle), math.sin(angle)) * radius;
      i == 0
          ? path.moveTo(point.dx, point.dy)
          : path.lineTo(point.dx, point.dy);
    }
    path.close();
    canvas.drawPath(path.shift(const Offset(0, 5)), Paint()..color = _fcInk);
    canvas.drawPath(path, Paint()..color = _fcYellow);
    canvas.drawPath(
      path,
      Paint()
        ..color = _fcInk
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// 숫자 카드 한 장입니다(게임의 색 카드와 같은 모양).
class _FcCard extends StatelessWidget {
  const _FcCard({
    required this.color,
    required this.value,
    required this.angle,
  });

  final Color color;
  final int value;
  final double angle;

  @override
  Widget build(BuildContext context) => Transform.rotate(
    angle: angle * math.pi / 180,
    child: Container(
      width: 78,
      height: 110,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _fcInk, width: 3),
        boxShadow: const [BoxShadow(color: _fcInk, offset: Offset(0, 4))],
      ),
      child: Text(
        '$value',
        style: TextStyle(
          fontFamily: MosiFonts.body,
          package: MosiFonts.package,
          fontSize: 54,
          fontWeight: FontWeight.w700,
          height: 1,
          color: Colors.white,
          shadows: const [Shadow(color: _fcInk, offset: Offset(3, 3))],
        ),
      ),
    ),
  );
}

/// 파이널콜 표지: 위 파랑 팀과 아래 빨강 팀이 마주 보는 정면 대치입니다.
class _FinalCallCover extends StatelessWidget {
  const _FinalCallCover({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final words = title.trim().toUpperCase().split(RegExp(r'\s+'));
    final first = words.first;
    final second = words.length > 1 ? words.skip(1).join(' ') : null;
    Widget half(Color color) => Expanded(
      child: CustomPaint(
        painter: const _FcDots(),
        child: ColoredBox(color: color, child: const SizedBox.expand()),
      ),
    );
    return Stack(
      children: [
        Positioned.fill(
          child: Column(
            children: [
              half(_fcBlue),
              Container(height: 6, color: _fcInk),
              half(_fcRed),
            ],
          ),
        ),
        const Positioned(
          left: 40,
          top: 20,
          child: _FcCard(color: _fcBlue, value: 7, angle: 188),
        ),
        const Positioned(
          left: 118,
          top: 14,
          child: _FcCard(color: _fcBlue, value: 2, angle: 172),
        ),
        Positioned(
          left: 0,
          right: 0,
          top: second == null ? 168 : 134,
          child: Center(child: _fcTitleText(first, 56)),
        ),
        if (second != null)
          Positioned(
            left: 0,
            right: 0,
            top: 206,
            child: Center(child: _fcTitleText(second, 56)),
          ),
        Positioned(
          right: 4,
          top: 170,
          width: 54,
          height: 54,
          child: CustomPaint(
            painter: const _FcBurst(),
            child: Center(
              child: Text(
                'VS',
                style: TextStyle(
                  fontFamily: MosiFonts.body,
                  package: MosiFonts.package,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  height: 1,
                  color: _fcInk,
                ),
              ),
            ),
          ),
        ),
        const Positioned(
          left: 56,
          bottom: 18,
          child: _FcCard(color: _fcRed, value: 7, angle: -8),
        ),
        const Positioned(
          left: 134,
          bottom: 24,
          child: _FcCard(color: _fcRed, value: 3, angle: 8),
        ),
      ],
    );
  }
}

/// 파이널콜 책등: 위 파랑·아래 빨강 반반에 흰 제목을 세로로 씁니다.
class _FinalCallSpine extends StatelessWidget {
  const _FinalCallSpine({
    required this.title,
    required this.deep,
    required this.width,
    required this.height,
  });

  final String title;
  final Color deep;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) => Container(
    width: width,
    height: height,
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(4),
      border: Border.all(color: MosiColors.ink, width: 3),
      boxShadow: [BoxShadow(color: deep, offset: const Offset(5, 5))],
    ),
    child: Stack(
      children: [
        Positioned.fill(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Expanded(child: ColoredBox(color: _fcBlue)),
              Container(height: 4, color: _fcInk),
              const Expanded(child: ColoredBox(color: _fcRed)),
            ],
          ),
        ),
        Center(
          child: RotatedBox(
            quarterTurns: 1,
            child: _fcTitleText(title.toUpperCase(), 17, stroke: 5),
          ),
        ),
      ],
    ),
  );
}
