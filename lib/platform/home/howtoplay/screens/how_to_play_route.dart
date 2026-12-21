import 'package:flutter/material.dart';
import 'package:game_kit/mosi_ui/mosi_transitions.dart';
import 'package:project00/platform/home/howtoplay/screens/how_to_play_screen.dart';

//=======================게임 방법 화면 열기==============================
// 앱 기본 화면 이동(대각 와이프)으로 엽니다.

Future<void> openHowToPlay(BuildContext context) => Navigator.of(
  context,
).push<void>(MosiPageRoute<void>(builder: (_) => const HowToPlayScreen()));
