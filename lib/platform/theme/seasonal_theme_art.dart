import 'package:flutter/material.dart';

/// 두 시즌 시안 ZIP에서 추출한 배경과 배치. 게임 패키지는 이 맵을 참조하지 않습니다.
abstract final class SeasonalThemeArt {
  static const backgrounds = <String, Map<String, String>>{
    'christmas': {
      'auth': 'winter_lobby_bg_b54233cc.jpg',
      'lobby': 'winter_lobby_bg_b54233cc.jpg',
      'detail': 'winter_forest_snow.jpg',
      'waiting': 'winter_forest_snow.jpg',
      'seat': 'winter_lobby_bg_b54233cc.jpg',
      'profile': 'winter_forest_snow.jpg',
      'store': 'winter_sleigh_store.jpg',
    },
    'halloween': {
      'auth': 'halloween_lobby_bg_90db0594.jpg',
      'lobby': 'halloween_lobby_bg_90db0594.jpg',
      'detail': 'halloween_forest_scene.jpg',
      'waiting': 'halloween_forest_scene.jpg',
      'seat': 'halloween_lobby_bg_90db0594.jpg',
      'profile': 'halloween_forest_scene.jpg',
      'store': 'halloween_store_on.jpg',
    },
    'new-year': {
      'auth': 'newyear_lobby_bg_75f66003.jpg',
      'lobby': 'newyear_lobby_bg_75f66003.jpg',
      'detail': 'newyear_city_fireworks.jpg',
      'waiting': 'newyear_city_fireworks.jpg',
      'seat': 'newyear_lobby_bg_75f66003.jpg',
      'profile': 'newyear_city_fireworks.jpg',
      'store': 'newyear_store_on.jpg',
    },
  };

  static const baseColors = <String, Color>{
    'christmas': Color(0xFF0A1338),
    'halloween': Color(0xFF1A0B2E),
    'new-year': Color(0xFF0B0F2E),
  };

  static const snowColor = Color(0xFFEAF2FF);
  static const batColor = Color(0xFF080414);
  static const batFlockFlightDuration = Duration(milliseconds: 2800);
  static const batFlockEntryFraction = -.32;
  static const batFlockTravelFraction = 1.64;
  static const batFlockStartHeightMin = .62;
  static const batFlockStartHeightRange = .16;
  static const batFlockEndHeightMin = .08;
  static const batFlockEndHeightRange = .16;
  static const batFlockScaleBase = .28;
  static const batFlockScaleStep = .08;
  static const batWingFlapCycles = 12;
  static const batFlockFormation = <Offset>[
    Offset(-.13, -.025),
    Offset(-.08, .035),
    Offset(-.045, -.055),
    Offset(0, 0),
    Offset(.045, .055),
    Offset(.09, -.035),
    Offset(.14, .02),
  ];
  static const lightCableColor = Color(0xFF171328);
  static const lightMotionDuration = Duration(seconds: 16);
  static const lightBulbDensityPhone = 22.0;
  static const lightBulbDensityTablet = 32.0;
  static const lightBulbMinCount = 8;
  static const lightBulbMaxCount = 60;
  static const lightCableTop = 5.0;
  static const lightCableSag = 6.0;
  static const lightCableWidth = 2.0;
  static const lightGlowRadius = 5.0;
  static const lightBulbWidth = 5.0;
  static const lightBulbHeight = 8.0;
  static const lightBulbRadius = 2.0;
  static const lightGlowAlpha = .18;
  static const santaHat = 'assets/images/seasonal/santa_hat.svg';
  static const seatScrimOpacity = .55;
  static const seatPillOpacity = .08;
  static const seatPillLineOpacity = .7;
  static const onDarkText = Colors.white;
  static const onDarkMuted = Color(0xD9FFFFFF);
  static const santaHatWidthFactor = 1.05;
  static const santaHatHeightFactor = .75;
  static const santaHatTopFactor = -.38;
  static const santaHatLeftFactor = .20;
  static const lobbyFooterScrimStartOpacity = 0.0;
  static const lobbyFooterScrimEndOpacity = .95;
  static const lobbyFooterGradientStops = <double>[0, .3];
  static const noticeIconAssets = <String, String>{
    'christmas': 'assets/images/seasonal/christmas_notice_icon.svg',
    'halloween': 'assets/images/seasonal/halloween_notice_icon.svg',
    'new-year': 'assets/images/seasonal/newyear_notice_icon.svg',
  };
  static const fireworkColors = <Color>[
    Color(0xFFFFD36B),
    Color(0xFFFC8BC5),
    Color(0xFFB8CEFF),
  ];
  static const lightColors = <String, List<Color>>{
    'christmas': [
      Color(0xFFE83C47),
      Color(0xFFF6D45E),
      Color(0xFFF8F6EE),
      Color(0xFFA6D75A),
    ],
    'halloween': [
      Color(0xFFE8640F),
      Color(0xFF9A61EC),
      Color(0xFFFFD36B),
      Color(0xFFF8F6EE),
    ],
    'new-year': [
      Color(0xFFF6D45E),
      Color(0xFFD4307A),
      Color(0xFF4DE1EC),
      Color(0xFFF8F6EE),
    ],
  };

  static String? asset(String id, String scene) {
    final images = backgrounds[id];
    if (images == null) return null;
    final file =
        images[scene] ?? (scene == 'generic' ? images['detail'] : null);
    return file == null ? null : 'assets/images/seasonal/$file';
  }
}
