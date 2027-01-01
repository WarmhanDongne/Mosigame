// [me_column.dart] 는 파이널콜 휴대폰 왼쪽의 내 얼굴·하트·짝꿍 칸을 그리는 파일이다.
//
// - [Package] : 파이널콜
// - [PhoneWidget] : 나와 짝꿍의 하트, 카드를 나누는 동안의 소개 화면
import 'package:flutter/material.dart';
import 'package:game_final_call/game_copy.dart';
import 'package:game_final_call/game_theme.dart';
import 'package:game_final_call/shared/models/game_models.dart';
import 'package:game_final_call/shared/providers/game_controller.dart';
import 'package:game_final_call/shared/widgets/party_pop.dart';
import 'package:game_kit/localization/game_locale.dart';
import 'package:game_kit/mosi_ui/mosi_text.dart';
import 'package:game_kit/phone/widgets/show_header.dart';

/// 나와 같은 팀인 짝꿍입니다.
FinalCallPlayer? finalCallMate(FinalCallController game) {
  for (final p in game.players.values) {
    if (p.uid != game.uid && p.team == game.myTeam) {
      return game.displayedPlayer(p.uid) ?? p;
    }
  }
  return null;
}

class FinalCallMeColumn extends StatelessWidget {
  const FinalCallMeColumn({super.key, required this.controller});

  final FinalCallController controller;

  @override
  Widget build(BuildContext context) {
    // 태블릿 공개 전에는 이번 라운드에 잃은 하트를 아직 보여 주지 않습니다.
    final me = controller.displayedPlayer(controller.uid);
    final mate = finalCallMate(controller);
    if (me == null) return const SizedBox.shrink();
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: SizedBox(
        width: 104,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ShowPhoneFace(
              characterId: me.characterId,
              size: 92,
              ring: finalCallTeamColor(me.team),
              me: true,
            ),
            const SizedBox(height: 6),
            _name(me.nickname, 20),
            const SizedBox(height: 4),
            _Hearts(player: me, size: 27),
            if (mate != null) ...[
              const SizedBox(height: 22),
              _name('${FinalCallCopy.partner} ${mate.nickname}', 14),
              const SizedBox(height: 5),
              ShowPhoneFace(
                characterId: mate.characterId,
                size: 60,
                ringWidth: 4,
                ring: finalCallTeamColor(mate.team),
              ),
              const SizedBox(height: 5),
              _Hearts(player: mate, size: 18),
            ],
          ],
        ),
      ),
    );
  }

  Widget _name(String text, double size) => FittedBox(
    fit: BoxFit.scaleDown,
    child: MosiText(
      text,
      maxLines: 1,
      style: finalCallPopText(size, color: Colors.white, height: 1.3),
    ),
  );
}

class _Hearts extends StatelessWidget {
  const _Hearts({required this.player, required this.size});
  final FinalCallPlayer player;
  final double size;

  @override
  Widget build(BuildContext context) {
    final lives = player.status == 'eliminated' ? 0 : player.lives;
    return Semantics(
      label: '♥ $lives',
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var i = 0; i < 3; i++)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 1.5),
              child: AnimatedScale(
                duration: const Duration(milliseconds: 300),
                scale: i < lives ? 1 : .8,
                child: AnimatedOpacity(
                  duration: const Duration(milliseconds: 300),
                  opacity: i < lives ? 1 : .22,
                  child: FinalCallPopHeart(
                    key: i < lives
                        ? ValueKey('final-call-${player.team.name}-heart-$i')
                        : null,
                    color: finalCallTeamColor(player.team),
                    size: size,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// 태블릿이 모두를 소개하고 카드를 나누는 동안의 휴대폰 화면입니다.
class FinalCallPhoneDealing extends StatelessWidget {
  const FinalCallPhoneDealing({
    super.key,
    required this.controller,
    required this.visible,
  });

  final FinalCallController controller;
  final bool visible;

  @override
  Widget build(BuildContext context) {
    final me = controller.players[controller.uid];
    final mate = finalCallMate(controller);
    return IgnorePointer(
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 320),
        child: !visible || me == null
            ? const SizedBox.shrink()
            : SafeArea(
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: controller.round == 1 && mate != null
                        ? _team(me, mate)
                        : _round(me),
                  ),
                ),
              ),
      ),
    );
  }

  /// 첫 라운드에는 같은 팀 두 사람을 나란히 보여 줍니다.
  Widget _team(FinalCallPlayer me, FinalCallPlayer mate) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 34,
        children: [
          for (final player in [me, mate])
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ShowPhoneFace(
                  characterId: player.characterId,
                  size: 158,
                  ringWidth: 9,
                  ring: finalCallTeamColor(player.team),
                ),
                const SizedBox(height: 12),
                Container(
                  constraints: const BoxConstraints(maxWidth: 190),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 4,
                  ),
                  decoration: ShapeDecoration(
                    shape: const StadiumBorder(),
                    color: player == me ? FinalCallColors.yellow : Colors.white,
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: MosiText(
                      player.nickname,
                      maxLines: 1,
                      style: finalCallPopText(20, color: FinalCallColors.ink),
                    ),
                  ),
                ),
              ],
            ),
        ],
      ),
      const SizedBox(height: 14),
      Opacity(
        opacity: .6,
        child: MosiText(
          GameLocale.select(
            ko: '우리 팀',
            en: 'Our team',
            zhHans: '我们队',
            zhHant: '我們隊',
          ),
          style: finalCallPopText(18, color: Colors.white),
        ),
      ),
    ],
  );

  Widget _round(FinalCallPlayer me) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: 30,
    children: [
      ShowPhoneFace(
        characterId: me.characterId,
        size: 170,
        ringWidth: 9,
        ring: finalCallTeamColor(me.team),
      ),
      Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          MosiText(
            FinalCallCopy.roundCaption(controller.round),
            style: finalCallPopText(40, color: Colors.white, height: 1.2),
          ),
          const SizedBox(height: 8),
          MosiText(
            GameLocale.select(
              ko: '카드를 나누고 있어요',
              en: 'Dealing cards',
              zhHans: '正在发牌',
              zhHant: '正在發牌',
            ),
            style: finalCallPopText(17, color: FinalCallColors.lilac),
          ),
        ],
      ),
    ],
  );
}
