// [exit_modal.dart] 휴대폰 게임 공용 나가기 확인 창입니다.
//
// - 세로: 아래에서 올라오는 흰 판, 가로: 가운데 흰 판
// - 서버 퇴장과 화면 이동은 부른 게임이 맡고, 이 파일은 답만 돌려줍니다.
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:game_kit/characters/character_mood.dart';
import 'package:game_kit/characters/character_mood_view.dart';
import 'package:game_kit/localization/game_locale.dart';
import 'package:game_kit/mosi_ui/game_menu_style.dart';
import 'package:game_kit/mosi_ui/mosi_balanced_text.dart';
import 'package:game_kit/mosi_ui/mosi_motion.dart';
import 'package:game_kit/mosi_ui/mosi_text.dart';
import 'package:game_kit/tablet/widgets/game_menu.dart' show GameMenuCopy;

/// 게임에서 나갈지 묻습니다. '나가기'를 누르면 true를 돌려줍니다.
class SharedPhoneExitModal extends StatelessWidget {
  const SharedPhoneExitModal({super.key, this.characterId, this.roomCode});

  final String? characterId;

  /// 그룹에 다시 들어올 때 쓰는 코드입니다. 없으면 그 줄을 뺍니다.
  final String? roomCode;

  static Future<bool?> show(
    BuildContext context, {
    String? characterId,
    String? roomCode,
  }) => showGeneralDialog<bool>(
    context: context,
    barrierDismissible: true,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: GameMenuStyle.ink.withValues(alpha: .5),
    transitionDuration: MosiMotion.of(
      context,
      const Duration(milliseconds: 340),
    ),
    transitionBuilder: (context, animation, _, child) {
      final size = MediaQuery.sizeOf(context);
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );
      if (size.width > size.height) {
        return FadeTransition(
          opacity: animation,
          child: ScaleTransition(
            scale: curved.drive(Tween(begin: .94, end: 1)),
            child: child,
          ),
        );
      }
      return SlideTransition(
        position: curved.drive(
          Tween(begin: const Offset(0, 1), end: Offset.zero),
        ),
        child: child,
      );
    },
    pageBuilder: (_, _, _) =>
        SharedPhoneExitModal(characterId: characterId, roomCode: roomCode),
  );

  static String get _title => GameLocale.select(
    ko: '게임에서 나갈까요?',
    en: 'Leave this game?',
    zhHans: '要退出游戏吗？',
    zhHant: '要離開遊戲嗎？',
  );

  static String get _body => GameLocale.select(
    ko: '이 게임에는 다시 들어올 수 없고, 그룹에서도 함께 나가요',
    en: "You can't rejoin this game, and you'll leave the group too",
    zhHans: '无法再回到本局游戏，也会一并退出房间',
    zhHant: '無法再回到本局遊戲，也會一併離開房間',
  );

  static String get _again => GameLocale.select(
    ko: '그룹에 다시 올 때 방 코드',
    en: 'Room code to rejoin the group',
    zhHans: '再次加入房间的房间码',
    zhHant: '再次加入房間的房間碼',
  );

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final safe = MediaQuery.viewPaddingOf(context);
    final landscape = size.width > size.height;
    return Material(
      type: MaterialType.transparency,
      child: landscape
          ? Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(12),
                child: Container(
                  width: math.min(600, size.width - 24),
                  padding: const EdgeInsets.fromLTRB(24, 24, 28, 24),
                  decoration: _surface(BorderRadius.circular(32)),
                  child: Row(
                    children: [
                      _character(132),
                      const SizedBox(width: 24),
                      Expanded(child: _content(context, compact: true)),
                    ],
                  ),
                ),
              ),
            )
          : Align(
              alignment: Alignment.bottomCenter,
              child: SingleChildScrollView(
                child: Stack(
                  alignment: Alignment.topCenter,
                  children: [
                    Container(
                      margin: const EdgeInsets.only(top: 78),
                      width: double.infinity,
                      padding: EdgeInsets.fromLTRB(
                        24,
                        92,
                        24,
                        math.max(26, safe.bottom + 12),
                      ),
                      decoration: _surface(
                        const BorderRadius.vertical(top: Radius.circular(32)),
                      ),
                      child: _content(context),
                    ),
                    _character(160),
                  ],
                ),
              ),
            ),
    );
  }

  BoxDecoration _surface(BorderRadius radius) => BoxDecoration(
    color: GameMenuStyle.surface,
    borderRadius: radius,
    boxShadow: GameMenuStyle.raised(),
  );

  Widget _character(double size) => ExcludeSemantics(
    child: CharacterMoodView(
      characterId: characterId,
      size: size,
      mood: CharacterMood.sad,
    ),
  );

  Widget _content(BuildContext context, {bool compact = false}) {
    final code = roomCode ?? '';
    final align = compact ? TextAlign.start : TextAlign.center;
    final gap = compact ? 14.0 : 20.0;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: MosiBalancedText(
            _title,
            textAlign: align,
            style: GameMenuStyle.text(
              compact ? 24 : 27,
              weight: FontWeight.w900,
              height: 1.36,
              letterSpacing: -.7,
            ),
          ),
        ),
        SizedBox(height: compact ? 6 : 10),
        MosiBalancedText(
          // 세로에서는 두 가지 사실을 한 줄씩 나눠 적습니다.
          compact ? _body : _body.replaceFirst(RegExp('(?<=,|，) ?'), '\n'),
          textAlign: align,
          style: GameMenuStyle.text(
            compact ? 15 : 16,
            color: GameMenuStyle.muted,
            height: 1.55,
          ),
        ),
        if (code.isNotEmpty) ...[
          SizedBox(height: compact ? 12 : 18),
          Container(
            height: compact ? 46 : 52,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: GameMenuStyle.panel,
              borderRadius: BorderRadius.circular(16),
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  MosiText(
                    _again,
                    style: GameMenuStyle.text(15, color: GameMenuStyle.muted),
                  ),
                  const SizedBox(width: 10),
                  MosiText(
                    code,
                    style: GameMenuStyle.text(
                      19,
                      weight: FontWeight.w900,
                      letterSpacing: 2.5,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
        SizedBox(height: gap),
        Row(
          children: [
            Expanded(
              flex: 10,
              child: GameMenuButton(
                label: GameMenuCopy.leave,
                background: GameMenuStyle.dangerSoft,
                foreground: GameMenuStyle.dangerText,
                height: compact ? 54 : 60,
                onPressed: () => Navigator.of(context).pop(true),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 17,
              child: GameMenuButton(
                label: GameMenuCopy.resume,
                shadow: true,
                height: compact ? 54 : 60,
                onPressed: () => Navigator.of(context).pop(false),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
