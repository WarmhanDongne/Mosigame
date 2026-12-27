// [lobby_season.dart] 는 행사 기간에 로비가 쓰는 키 컬러와 로고 꾸밈을 정하는 파일이다.
//
// - [Platform] : 테마
// - [Class] : 행사별 키 컬러([LobbySeason]), 로고에 얹는 작은 그림([LobbyOrnament])
//
// 화면 배치와 게임 표지·캐릭터는 그대로 두고 보라색이던 부분만 바뀝니다.
import 'package:flutter/material.dart';
import 'package:project00/platform/theme/platform_paints.dart';

/// 네모 로고 왼쪽 위에 작게 얹는 그림입니다. 크기와 자리는 로고 높이의 배수입니다.
@immutable
class LobbyOrnament {
  const LobbyOrnament({
    required this.asset,
    required this.offset,
    required this.width,
    required this.aspect,
    this.degrees = 0,
    this.tail,
  });

  final String asset;
  final Offset offset;
  final double width;

  /// 그림의 가로 ÷ 세로입니다.
  final double aspect;
  final double degrees;

  /// 글자까지 있는 로고의 오른쪽 위에 하나 더 다는 그림입니다.
  final String? tail;

  double get height => width / aspect;
}

/// 로비 한 벌의 키 컬러입니다. 나머지 색은 키 컬러에 흰색·검정을 섞어 만듭니다.
@immutable
class LobbySeason {
  const LobbySeason._({
    required this.id,
    required this.primary,
    this.warmKey = false,
    this.ornament,
  });

  final String id;
  final Color primary;

  /// 키 컬러가 빨강이라 경고 색과 헷갈리는지입니다.
  final bool warmKey;
  final LobbyOrnament? ornament;

  bool get isBase => id.isEmpty;

  Color get deep => isBase
      ? PlatformPaints.lobbyPrimaryDeep
      : Color.lerp(primary, Colors.black, .18)!;
  Color get soft => isBase
      ? PlatformPaints.lobbyPrimarySoft
      : Color.lerp(primary, Colors.white, .89)!;
  Color get canvas => isBase
      ? PlatformPaints.lobbyCanvas
      : Color.lerp(primary, Colors.white, .945)!;

  static const base = LobbySeason._(
    id: '',
    primary: PlatformPaints.lobbyPrimary,
  );

  static const _art = 'assets/images/seasonal/lobby_ornament_';

  static const all = <LobbySeason>[
    LobbySeason._(
      id: 'christmas',
      primary: Color(0xFF1B7A4B),
      ornament: LobbyOrnament(
        asset: '${_art}christmas.svg',
        offset: Offset(-.30, -.40),
        width: .80,
        aspect: 40 / 34,
        degrees: -16,
      ),
    ),
    LobbySeason._(id: 'new-year', primary: Color(0xFF27357F)),
    LobbySeason._(
      id: 'seollal',
      primary: Color(0xFFB5342B),
      warmKey: true,
      ornament: LobbyOrnament(
        asset: '${_art}seollal.svg',
        offset: Offset(-.36, -.46),
        width: .72,
        aspect: 40 / 43,
        degrees: -14,
      ),
    ),
    LobbySeason._(
      id: 'spring',
      primary: Color(0xFFC93A6E),
      ornament: LobbyOrnament(
        asset: '${_art}spring.svg',
        offset: Offset(-.38, -.42),
        width: 1.10,
        aspect: 46 / 42,
      ),
    ),
    LobbySeason._(
      id: 'chuseok',
      primary: Color(0xFF8F5D00),
      ornament: LobbyOrnament(
        asset: '${_art}chuseok.svg',
        offset: Offset(-.40, -.50),
        width: 1.12,
        aspect: 56 / 40,
        degrees: -10,
      ),
    ),
    LobbySeason._(
      id: 'halloween',
      primary: Color(0xFFBF4E08),
      ornament: LobbyOrnament(
        asset: '${_art}halloween.svg',
        offset: Offset(-.38, -.40),
        width: .80,
        aspect: 44 / 39,
        degrees: -12,
        tail: '${_art}bat.svg',
      ),
    ),
  ];

  /// 행사 이름으로 찾습니다. 모르는 이름이면 평소 색입니다.
  static LobbySeason of(String? id) =>
      all.where((season) => season.id == id).firstOrNull ?? base;

  /// 지금 로비에 입힌 행사입니다. 앱 셸이 행사 일정에 맞춰 바꿉니다.
  static LobbySeason current = base;
}
