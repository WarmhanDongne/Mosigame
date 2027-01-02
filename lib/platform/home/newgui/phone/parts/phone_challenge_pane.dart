import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:game_kit/mosi_ui/mosi_alert.dart';
import 'package:game_kit/mosi_ui/mosi_text.dart';
import 'package:game_kit/sound/app_sounds.dart';
import 'package:game_kit/sound/sound_effects.dart';
import 'package:project00/platform/home/collection/lobby_progress.dart';
import 'package:project00/platform/home/newgui/common/lobby_canvas.dart';
import 'package:project00/platform/home/newgui/common/lobby_collection_parts.dart';
import 'package:project00/platform/home/newgui/common/lobby_collection_strings.dart';
import 'package:project00/platform/home/newgui/common/phone_home_strings.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_stage_parts.dart';
import 'package:project00/platform/theme/lobby_collection_tokens.dart';
import 'package:project00/platform/theme/lobby_phone_tokens.dart';
import 'package:project00/platform/theme/lobby_prototype_style.dart';

/// 도전과제 여덟 줄입니다. 이루면 캐릭터를 받고, 받은 캐릭터는 로비에서 내
/// 캐릭터를 눌러 고릅니다.
class PhoneChallengePane extends StatefulWidget {
  const PhoneChallengePane({
    super.key,
    required this.collection,
    required this.onClaim,
  });

  final LobbyCollection collection;
  final Future<LobbyCollectionResult> Function(LobbyChallenge challenge)?
  onClaim;

  @override
  State<PhoneChallengePane> createState() => _PhoneChallengePaneState();
}

class _PhoneChallengePaneState extends State<PhoneChallengePane> {
  final Set<LobbyChallenge> _claiming = <LobbyChallenge>{};
  LobbyChallenge? _fresh;

  /// 받을 수 있는 것, 하는 중인 것, 받은 것 순서입니다. 열어 둔 동안에는 자리를
  /// 바꾸지 않아 누른 줄이 달아나지 않습니다.
  late final List<LobbyChallenge> _order =
      <LobbyChallenge>[...LobbyChallenge.values]..sort(
        (a, b) =>
            _rank(a) != _rank(b) ? _rank(a) - _rank(b) : a.index - b.index,
      );

  int _rank(LobbyChallenge challenge) => widget.collection.isReady(challenge)
      ? 0
      : widget.collection.isUnlocked(challenge)
      ? 2
      : 1;

  void _say(String message, MosiAlertKind kind) =>
      MosiAlert.show(context, message, kind: kind);

  Future<void> _claim(LobbyChallenge challenge) async {
    final claim = widget.onClaim;
    if (claim == null || !_claiming.add(challenge)) return;
    // 서버 답을 기다리지 않고 바로 축하합니다. 저장하지 못했을 때만 되돌립니다.
    SoundEffects.play(context, AppSounds.unlock);
    setState(() => _fresh = challenge);
    _say(
      LobbyChallengeText.opened(challenge.character.localizedLabel),
      MosiAlertKind.done,
    );
    final result = await claim(challenge);
    if (!mounted) return;
    setState(() {
      _claiming.remove(challenge);
      if (result != LobbyCollectionResult.done && _fresh == challenge) {
        _fresh = null;
      }
    });
    switch (result) {
      case LobbyCollectionResult.done || LobbyCollectionResult.canceled:
        break;
      case LobbyCollectionResult.unavailable:
        _say(LobbyChallengeText.claimLater, MosiAlertKind.news);
      case LobbyCollectionResult.failed:
        _say(LobbyChallengeText.claimFailed, MosiAlertKind.failed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    return Column(
      children: <Widget>[
        for (final (i, challenge) in _order.indexed)
          Padding(
            padding: EdgeInsets.only(bottom: m.px(12)),
            child: PhoneRise(index: i, child: _row(m, challenge)),
          ),
      ],
    );
  }

  Widget _row(LobbyMetrics m, LobbyChallenge challenge) {
    final locale = Localizations.maybeLocaleOf(context);
    final collection = widget.collection;
    final has = collection.isUnlocked(challenge);
    final ready = collection.isReady(challenge);
    final now = challenge.progress(collection.record);
    final percent = challenge == LobbyChallenge.quietMaster ? '%' : '';
    final Widget state;
    if (ready) {
      state = PhonePill(
        key: ValueKey<String>('phone-challenge-claim-${challenge.name}'),
        label: PhoneHomeText.claim,
        onPressed: _claiming.contains(challenge)
            ? null
            : () => unawaited(_claim(challenge)),
        height: 44,
        fontSize: PhoneLobbySpec.buttonTextSmall,
        padding: 8,
      );
    } else if (has) {
      state = Container(
        height: m.px(44),
        padding: EdgeInsets.symmetric(horizontal: m.px(8)),
        decoration: BoxDecoration(
          color: PhoneLobbySpec.night,
          borderRadius: BorderRadius.circular(m.px(22)),
        ),
        child: MosiFitText(
          PhoneHomeText.claimed,
          style: LobbyProtoStyle.text(
            m.px(16),
            weight: FontWeight.w700,
            color: LobbyProtoStyle.surface,
            locale: locale,
          ),
        ),
      );
    } else {
      state = MosiFitText(
        '$now$percent/${challenge.goal}$percent',
        style: LobbyProtoStyle.text(
          m.px(16),
          weight: FontWeight.w700,
          color: LobbyProtoStyle.textBody,
        ),
      );
    }
    return Semantics(
      container: true,
      child: Container(
        key: ValueKey<String>('phone-challenge-${challenge.name}'),
        padding: m.insets(left: 12, top: 12, right: 14, bottom: 12),
        decoration: BoxDecoration(
          color: PhoneLobbySpec.card,
          borderRadius: BorderRadius.circular(m.px(26)),
        ),
        child: Row(
          children: <Widget>[
            Container(
              width: m.px(76),
              height: m.px(76),
              decoration: BoxDecoration(
                color: has
                    ? LobbyCollectionSpec.tint(challenge.characterId)
                    : LobbyCollectionSpec.lockedTint,
                borderRadius: BorderRadius.circular(m.px(20)),
              ),
              child: Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.center,
                children: <Widget>[
                  LobbyCharacterFace(
                    character: challenge.character,
                    diameter: 72,
                    gray: !has,
                    opacity: has
                        ? 1
                        : ready
                        ? LobbyCollectionSpec.readyOpacity
                        : LobbyCollectionSpec.lockedOpacity,
                  ),
                  if (_fresh == challenge)
                    const OverflowBox(
                      maxWidth: double.infinity,
                      maxHeight: double.infinity,
                      child: _Burst(),
                    ),
                ],
              ),
            ),
            SizedBox(width: m.px(14)),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  MosiText(
                    challenge.title,
                    style: LobbyProtoStyle.text(
                      m.px(17),
                      weight: FontWeight.w700,
                      locale: locale,
                    ),
                  ),
                  MosiText(
                    challenge.goalText,
                    style: LobbyProtoStyle.text(
                      m.px(14),
                      color: LobbyProtoStyle.textBody,
                      height: 1.4,
                      locale: locale,
                    ),
                  ),
                  SizedBox(height: m.px(8)),
                  ExcludeSemantics(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(m.px(4)),
                      child: Container(
                        width: double.infinity,
                        color: LobbyProtoStyle.primaryA(.12),
                        child: FractionallySizedBox(
                          alignment: Alignment.centerLeft,
                          widthFactor: has ? 1 : now / challenge.goal,
                          child: SizedBox(
                            height: m.px(8),
                            child: ColoredBox(color: LobbyProtoStyle.primary),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(width: m.px(12)),
            SizedBox(width: m.px(66), child: state),
          ],
        ),
      ),
    );
  }
}

/// 캐릭터를 받을 때 한 번 터지는 색종이입니다.
class _Burst extends StatelessWidget {
  const _Burst();

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return const SizedBox.shrink();
    final m = LobbyMetrics.of(context);
    return IgnorePointer(
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 0, end: 1),
        duration: LobbyCollectionSpec.reveal,
        curve: Curves.easeOutCubic,
        builder: (context, t, _) => Stack(
          alignment: Alignment.center,
          children: <Widget>[
            for (var i = 0; i < LobbyCollectionSpec.burstCount; i++)
              Transform.translate(
                offset: Offset.fromDirection(
                  i / LobbyCollectionSpec.burstCount * math.pi * 2,
                  m.px(LobbyCollectionSpec.burstReach) * t,
                ),
                child: Opacity(
                  opacity: 1 - t,
                  child: Container(
                    width: m.px(LobbyCollectionSpec.burstDot),
                    height: m.px(LobbyCollectionSpec.burstDot),
                    decoration: BoxDecoration(
                      color:
                          LobbyCollectionSpec.burstColors[i %
                              LobbyCollectionSpec.burstColors.length],
                      borderRadius: BorderRadius.circular(
                        m.px(i.isEven ? 3 : 5),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
