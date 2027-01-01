import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:game_kit/characters/character_mood.dart';
import 'package:game_kit/characters/character_mood_view.dart';
import 'package:game_kit/mosi_ui/mosi_text.dart';
import 'package:game_kit/phone/widgets/show_canvas.dart';
import 'package:game_mafia/game_copy.dart';
import 'package:game_mafia/game_theme.dart';
import 'package:game_mafia/phone/widgets/night_props.dart';
import 'package:game_mafia/shared/models/game_state.dart';

/// 내 신분을 보여 주는 장면입니다. 역할마다 다른 방에 내 사진이 걸려 있습니다.
///
/// 처음 확인할 때와 '내 신분 보기'가 같은 장면을 씁니다. 아래쪽 버튼만 [footer]로 바뀝니다.
class MafiaRoleScene extends StatelessWidget {
  const MafiaRoleScene({
    super.key,
    required this.role,
    required this.characterId,
    required this.nickname,
    required this.mates,
    required this.footer,
  });

  final MafiaRole role;
  final String characterId;
  final String nickname;

  /// 같은 편 마피아의 이름입니다.
  final List<String> mates;
  final Widget footer;

  /// 사진이 시작되는 높이와, 줄이지 않았을 때 사진 자리의 높이입니다.
  static const _pictureTop = 96.0;
  static const _pictureHeight = 444.0;

  @override
  Widget build(BuildContext context) => Stack(
    clipBehavior: Clip.none,
    children: [
      if (role.isMafia)
        const Positioned(left: 0, top: _pictureTop, child: MafiaRope()),
      // 화면이 낮으면 사진만 줄입니다. 글은 언제나 버튼 위에 놓입니다.
      Positioned.fill(
        child: Padding(
          padding: const EdgeInsets.only(top: _pictureTop, bottom: 26),
          child: Column(
            children: [
              Expanded(
                child: Column(
                  children: [
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.topCenter,
                        child: SizedBox(
                          width: ShowPhoneCanvas.width,
                          height: _pictureHeight,
                          child: Stack(
                            clipBehavior: Clip.none,
                            children: [
                              Positioned(
                                left: 0,
                                right: 0,
                                top: -_pictureTop,
                                height: _pictureTop + _pictureHeight,
                                child: _picture(),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    MosiText(
                      MafiaCopy.role(role),
                      style: switch (role) {
                        MafiaRole.mafia => MafiaStyle.brush(92, Colors.white),
                        MafiaRole.citizen => MafiaStyle.brush(
                          92,
                          const Color(0xFFFFD98A),
                        ),
                        MafiaRole.police => MafiaStyle.text(
                          66,
                          MafiaColors.gold,
                        ),
                        MafiaRole.doctor => MafiaStyle.text(
                          66,
                          const Color(0xFF7DF0C0),
                        ),
                      },
                    ),
                    const SizedBox(height: 8),
                    _line(MafiaCopy.act(role, withMates: mates.isNotEmpty)),
                    _line(MafiaCopy.goal(role)),
                    if (mates.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      _line(MafiaCopy.mates(mates), weight: FontWeight.w900),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: SizedBox(width: double.infinity, child: footer),
              ),
            ],
          ),
        ),
      ),
    ],
  );

  Widget _picture() => switch (role) {
    MafiaRole.mafia => _mafia(),
    MafiaRole.police => Stack(clipBehavior: Clip.none, children: [_police()]),
    MafiaRole.doctor => _doctor(),
    MafiaRole.citizen => _citizen(),
  };

  Widget _line(String text, {FontWeight weight = FontWeight.w500}) => FittedBox(
    fit: BoxFit.scaleDown,
    child: MosiText(
      text,
      style: MafiaStyle.text(
        17,
        switch (role) {
          MafiaRole.mafia => MafiaColors.mafiaText,
          MafiaRole.citizen => MafiaColors.citizenText,
          MafiaRole.police => Colors.white,
          MafiaRole.doctor => const Color(0xFFE6FEFF),
        },
        weight: weight,
        height: 1.6,
      ),
    ),
  );

  Widget _mafia() => Stack(
    clipBehavior: Clip.none,
    children: [
      Positioned(
        left: 55,
        top: 110,
        child: MafiaSwing(
          child: MafiaBloodPhoto(
            characterId: characterId,
            name: nickname,
            size: const Size(280, 356),
          ),
        ),
      ),
    ],
  );

  Widget _police() => Positioned(
    left: 60,
    top: 116,
    child: Transform.rotate(
      angle: -3 * math.pi / 180,
      child: Container(
        width: 270,
        height: 404,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF24407A), MafiaColors.policeDeep],
          ),
          border: Border.all(
            color: Colors.white.withValues(alpha: .22),
            width: 2,
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x8C000000),
              offset: Offset(0, 24),
              blurRadius: 44,
            ),
          ],
        ),
        child: Column(
          children: [
            const SizedBox(height: 14),
            Container(
              width: 64,
              height: 10,
              decoration: BoxDecoration(
                color: const Color(0xFF0A1326),
                borderRadius: BorderRadius.circular(5),
              ),
            ),
            const SizedBox(height: 16),
            Container(
              width: 212,
              height: 232,
              color: MafiaColors.photo,
              padding: const EdgeInsets.all(6),
              child: ClipRect(
                child: CustomPaint(
                  painter: const MafiaHeightLines(),
                  child: OverflowBox(
                    maxWidth: 220,
                    maxHeight: 220,
                    child: CharacterMoodView(
                      characterId: characterId,
                      size: 212,
                      mood: CharacterMood.focus,
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(28, 0, 20, 0),
                child: Row(
                  children: [
                    const CustomPaint(
                      size: Size(58, 66),
                      painter: MafiaBadgePainter(),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: MosiText(
                              nickname,
                              style: MafiaStyle.text(30, Colors.white),
                            ),
                          ),
                          MosiText(
                            MafiaCopy.team,
                            style: MafiaStyle.text(
                              16,
                              const Color(0xFFC7D5F2),
                              weight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _doctor() => Stack(
    clipBehavior: Clip.none,
    children: [
      Positioned(
        left: 50,
        top: 108,
        width: 290,
        height: 420,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            gradient: const RadialGradient(
              center: Alignment(0, -.16),
              radius: .9,
              colors: [Color(0xFFF4FFFF), Color(0xFFA9E8EA), Color(0xFF3FA3AB)],
              stops: [0, .52, 1],
            ),
            boxShadow: const [
              BoxShadow(color: Color(0x8096F0F4), blurRadius: 70),
            ],
          ),
          child: Stack(
            children: [
              Positioned(
                left: 15,
                top: 46,
                child: CharacterMoodView(characterId: characterId, size: 260),
              ),
              const Positioned(
                left: 0,
                right: 0,
                top: 310,
                height: 87,
                child: MafiaHeartbeat(),
              ),
            ],
          ),
        ),
      ),
      const Positioned(left: 155, top: 98, child: MafiaClip(width: 80)),
    ],
  );

  Widget _citizen() => Stack(
    clipBehavior: Clip.none,
    children: [
      const Positioned(
        left: -15,
        top: 82,
        width: 420,
        height: 420,
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              colors: [Color(0xF2FFECBA), Color(0xB3FFE29A), Color(0x00FFDF94)],
              stops: [0, .5, .7],
            ),
          ),
        ),
      ),
      Positioned(
        left: 40,
        top: 124,
        child: CharacterMoodView(
          characterId: characterId,
          size: 310,
          mood: CharacterMood.wow,
        ),
      ),
    ],
  );
}
