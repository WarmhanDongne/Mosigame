import 'package:flutter/material.dart';
import 'package:game_heavy_thirteen/game_copy.dart';
import 'package:game_heavy_thirteen/game_theme.dart';
import 'package:game_heavy_thirteen/phone/widgets/action_button.dart';
import 'package:game_heavy_thirteen/shared/models/game_state.dart';
import 'package:game_heavy_thirteen/shared/widgets/piece_view.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:game_kit/mosi_ui/mosi_text.dart';
import 'package:game_kit/phone/widgets/show_canvas.dart';

/// 내 차례에 돌을 놓거나 패스하는 화면입니다.
class HeavyPlaceView extends StatelessWidget {
  const HeavyPlaceView({
    super.key,
    required this.view,
    required this.pick,
    required this.spot,
    required this.busy,
    required this.onPlace,
    this.onPass,
  });

  final HeavyView view;
  final HeavyPick pick;

  /// 돌을 놓을 짐꾼입니다. 무지개 칩은 고르기 전까지 null입니다.
  final Porter? spot;
  final bool busy;
  final VoidCallback onPlace;
  final VoidCallback? onPass;

  @override
  Widget build(BuildContext context) {
    final spot = this.spot;
    final sum = spot == null ? 0 : view.sumOf(spot) + pick.stone;
    final sinks = sum >= HeavyRules.limit;
    return ShowPhoneAppear(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Spacer(),
          MosiText(
            onPass == null && view.passedUids.isNotEmpty
                ? HeavyCopy.mustPlace
                : HeavyCopy.myTurn,
            textAlign: TextAlign.center,
            style: MosiFonts.sans(
              size: 34,
              weight: FontWeight.w900,
              color: HeavyColors.cream,
              height: 1.25,
            ),
          ),
          const SizedBox(height: 24),
          Center(
            child: HeavyChipView(
              pick.chip,
              size: 176,
              rim: 9,
              shadow: const [
                BoxShadow(
                  color: HeavyColors.shadeDeep,
                  offset: Offset(0, 12),
                  blurRadius: 26,
                ),
              ],
              child: HeavyStoneView(pick.stone, size: 148),
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            height: 28,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: MosiText(
                spot == null
                    ? HeavyCopy.whichPorter
                    : HeavyCopy.on(
                        spot,
                        HeavyCopy.after(sum, view.loads[spot.index].length),
                      ),
                style: MosiFonts.sans(
                  size: 19,
                  weight: FontWeight.w900,
                  color: sinks ? HeavyColors.danger : HeavyColors.cream,
                ),
              ),
            ),
          ),
          const Spacer(flex: 2),
          HeavyActionButton(
            label: HeavyCopy.place,
            color: sinks ? HeavyColors.red : HeavyColors.gold,
            textColor: sinks ? Colors.white : HeavyColors.ink,
            onPressed: spot == null || busy ? null : onPlace,
          ),
          if (onPass != null) ...[
            const SizedBox(height: 10),
            HeavyActionButton(
              label: HeavyCopy.pass,
              hint: HeavyCopy.placeLater,
              outlined: true,
              onPressed: busy ? null : onPass,
            ),
          ],
        ],
      ),
    );
  }
}
