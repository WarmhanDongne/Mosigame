import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:game_kit/mosi_ui/mosi_pressable.dart';
import 'package:project00/platform/home/collection/lobby_progress.dart';
import 'package:project00/platform/home/newgui/common/lobby_canvas.dart';
import 'package:project00/platform/home/newgui/common/lobby_collection_parts.dart';
import 'package:project00/platform/home/newgui/common/lobby_collection_strings.dart';
import 'package:project00/platform/home/newgui/common/lobby_controls.dart';
import 'package:project00/platform/home/newgui/common/lobby_modal.dart';
import 'package:project00/platform/theme/lobby_collection_tokens.dart';
import 'package:project00/platform/theme/lobby_modal_tokens.dart';
import 'package:project00/platform/theme/lobby_prototype_style.dart';

/// 휴대폰 홈 아래의 도전과제 카드입니다. 다음에 풀릴 캐릭터를 보여 줍니다.
class PhoneChallengeCard extends StatelessWidget {
  const PhoneChallengeCard({
    super.key,
    required this.collection,
    required this.onPressed,
  });

  final LobbyCollection collection;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    final locale = Localizations.maybeLocaleOf(context);
    final next = collection.next;
    final ready = collection.hasReady;
    final colored = ready || collection.isUnlocked(next);
    final teaser = ready
        ? LobbyChallengeText.ready
        : collection.isUnlocked(next)
        ? next.title
        : '${LobbyChallengeText.nextGoal} · ${next.goalText}';
    final count =
        '${collection.unlockedCount} / ${LobbyChallenge.values.length}';
    return MosiPressable(
      onPressed: onPressed,
      semanticLabel: '${LobbyChallengeText.title}, $count, $teaser',
      haptic: true,
      builder: (context, pressed) => AnimatedScale(
        scale: pressed ? .98 : 1,
        duration: MosiPressable.pressDuration,
        child: Container(
          height: m.px(LobbyCollectionSpec.cardHeight),
          padding: EdgeInsets.only(left: m.px(12), right: m.px(14)),
          decoration: LobbyProtoStyle.glass(
            m.scale,
            radius: LobbyCollectionSpec.cardRadius,
            opacity: .94,
          ),
          child: Row(
            children: <Widget>[
              Container(
                width: m.px(LobbyCollectionSpec.cardFace),
                height: m.px(LobbyCollectionSpec.cardFace),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: colored
                      ? LobbyCollectionSpec.tint(next.characterId)
                      : LobbyCollectionSpec.lockedTint,
                ),
                child: LobbyCharacterFace(
                  character: next.character,
                  diameter: LobbyCollectionSpec.cardFace,
                  gray: !colored,
                  opacity: colored ? 1 : LobbyCollectionSpec.lockedOpacity,
                ),
              ),
              SizedBox(width: m.px(12)),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Flexible(
                          child: Text(
                            LobbyChallengeText.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: LobbyProtoStyle.text(
                              m.px(17),
                              weight: FontWeight.w900,
                              locale: locale,
                            ),
                          ),
                        ),
                        if (ready) ...<Widget>[
                          SizedBox(width: m.px(6)),
                          Container(
                            width: m.px(8),
                            height: m.px(8),
                            decoration: const BoxDecoration(
                              color: LobbyProtoStyle.fresh,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ],
                      ],
                    ),
                    SizedBox(height: m.px(3)),
                    Text(
                      teaser,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: LobbyProtoStyle.text(
                        m.px(13),
                        height: 1.3,
                        color: LobbyProtoStyle.textMuted,
                        locale: locale,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(width: m.px(8)),
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: m.px(11),
                  vertical: m.px(5),
                ),
                decoration: BoxDecoration(
                  color: LobbyProtoStyle.primarySoft,
                  borderRadius: BorderRadius.circular(m.px(999)),
                ),
                child: Text(
                  count,
                  style: LobbyProtoStyle.text(
                    m.px(14),
                    weight: FontWeight.w700,
                    color: LobbyProtoStyle.primaryDeep,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 도전과제 시트를 엽니다. 시트가 떠 있는 동안에도 [collection]을 따라갑니다.
Future<void> showPhoneChallengeSheet({
  required BuildContext context,
  required ValueListenable<LobbyCollection> collection,
  required String characterId,
  required Future<LobbyCollectionResult> Function(LobbyChallenge) onClaim,
  required ValueChanged<String> onUse,
}) => showLobbySheet<void>(
  context: context,
  builder: (_) => PhoneChallengeSheet(
    collection: collection,
    characterId: characterId,
    onClaim: onClaim,
    onUse: onUse,
  ),
);

/// 기록과 도전과제 여덟 가지를 보여 주는 시트입니다.
class PhoneChallengeSheet extends StatefulWidget {
  const PhoneChallengeSheet({
    super.key,
    required this.collection,
    required this.characterId,
    required this.onClaim,
    required this.onUse,
  });

  final ValueListenable<LobbyCollection> collection;

  /// 지금 프로필로 쓰는 캐릭터입니다.
  final String characterId;
  final Future<LobbyCollectionResult> Function(LobbyChallenge) onClaim;
  final ValueChanged<String> onUse;

  @override
  State<PhoneChallengeSheet> createState() => _PhoneChallengeSheetState();
}

class _PhoneChallengeSheetState extends State<PhoneChallengeSheet> {
  late String _using = widget.characterId;
  LobbyChallenge? _claiming;
  LobbyChallenge? _fresh;
  String _toast = '';
  Timer? _toastTimer;

  @override
  void dispose() {
    _toastTimer?.cancel();
    super.dispose();
  }

  void _say(String message) {
    _toastTimer?.cancel();
    setState(() => _toast = message);
    _toastTimer = Timer(LobbyCollectionSpec.toast, () {
      if (mounted) setState(() => _toast = '');
    });
  }

  Future<void> _claim(LobbyChallenge challenge) async {
    if (_claiming != null) return;
    setState(() => _claiming = challenge);
    final result = await widget.onClaim(challenge);
    if (!mounted) return;
    setState(() {
      _claiming = null;
      if (result == LobbyCollectionResult.done) _fresh = challenge;
    });
    switch (result) {
      case LobbyCollectionResult.done:
        _say(LobbyChallengeText.opened(challenge.character.localizedLabel));
      case LobbyCollectionResult.unavailable:
        _say(LobbyChallengeText.claimLater);
      case LobbyCollectionResult.failed:
        _say(LobbyChallengeText.claimFailed);
      case LobbyCollectionResult.canceled:
        break;
    }
  }

  void _use(LobbyChallenge challenge) {
    widget.onUse(challenge.characterId);
    setState(() => _using = challenge.characterId);
    _say(LobbyChallengeText.profileChanged);
  }

  @override
  Widget build(BuildContext context) {
    return LobbyModalScope(
      builder: (context, m, _) {
        final media = MediaQuery.of(context);
        return Material(
          type: MaterialType.transparency,
          child: Container(
            key: const ValueKey('phone-challenge-sheet'),
            height:
                media.size.height -
                media.padding.top -
                m.px(LobbySheetSpec.top),
            decoration: BoxDecoration(
              color: LobbyProtoStyle.canvasTint,
              borderRadius: BorderRadius.vertical(
                top: Radius.circular(m.px(LobbySheetSpec.radius)),
              ),
              boxShadow: LobbyProtoStyle.floatShadow(m.scale),
            ),
            child: ValueListenableBuilder<LobbyCollection>(
              valueListenable: widget.collection,
              builder: (context, collection, _) => Stack(
                children: <Widget>[
                  Column(
                    children: <Widget>[
                      _header(m),
                      Expanded(child: _body(m, collection)),
                    ],
                  ),
                  Positioned(
                    left: m.px(20),
                    right: m.px(20),
                    bottom: m.px(30) + media.padding.bottom,
                    child: Center(child: LobbyToast(message: _toast)),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _header(LobbyMetrics m) {
    final locale = Localizations.maybeLocaleOf(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(m.px(20), m.px(12), m.px(20), m.px(12)),
      child: Column(
        children: <Widget>[
          Container(
            width: m.px(LobbySheetSpec.handleWidth),
            height: m.px(LobbySheetSpec.handleHeight),
            decoration: BoxDecoration(
              color: LobbyProtoStyle.inkA(.18),
              borderRadius: BorderRadius.circular(m.px(3)),
            ),
          ),
          SizedBox(height: m.px(8)),
          Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      LobbyChallengeText.title,
                      style: LobbyProtoStyle.text(
                        m.px(24),
                        weight: FontWeight.w900,
                        letterSpacing: m.px(-.5),
                        locale: locale,
                      ),
                    ),
                    Text(
                      LobbyChallengeText.subtitle,
                      style: LobbyProtoStyle.text(
                        m.px(14),
                        color: LobbyProtoStyle.textMuted,
                        locale: locale,
                      ),
                    ),
                  ],
                ),
              ),
              LobbySheetCloseButton(
                key: const ValueKey('phone-challenge-close'),
                label: LobbyChallengeText.close,
                onPressed: () => Navigator.of(context).maybePop(),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _body(LobbyMetrics m, LobbyCollection collection) {
    return CustomScrollView(
      slivers: <Widget>[
        SliverPadding(
          padding: EdgeInsets.symmetric(horizontal: m.px(16)),
          sliver: SliverToBoxAdapter(child: _Summary(collection: collection)),
        ),
        SliverPadding(
          padding: EdgeInsets.fromLTRB(m.px(16), m.px(14), m.px(16), m.px(36)),
          sliver: SliverGrid.builder(
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: m.px(LobbyCollectionSpec.itemGap),
              crossAxisSpacing: m.px(LobbyCollectionSpec.itemGap),
              mainAxisExtent: m.px(LobbyCollectionSpec.itemHeight),
            ),
            itemCount: LobbyChallenge.values.length,
            itemBuilder: (context, index) {
              final challenge = LobbyChallenge.values[index];
              return _ChallengeTile(
                challenge: challenge,
                collection: collection,
                using: challenge.characterId == _using,
                fresh: challenge == _fresh,
                busy: _claiming == challenge,
                onClaim: () => unawaited(_claim(challenge)),
                onUse: () => _use(challenge),
              );
            },
          ),
        ),
      ],
    );
  }
}

/// 플레이·승률·연승과 모은 캐릭터 수를 담은 보라 판입니다.
class _Summary extends StatelessWidget {
  const _Summary({required this.collection});

  final LobbyCollection collection;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    final locale = Localizations.maybeLocaleOf(context);
    final record = collection.record;
    final strong = LobbyProtoStyle.text(
      m.px(14),
      weight: FontWeight.w700,
      color: LobbyProtoStyle.surface,
      locale: locale,
    );
    final stats = <(String, String)>[
      (LobbyChallengeText.playCount(record.plays), LobbyChallengeText.played),
      ('${record.winRate}%', LobbyChallengeText.winRate),
      (
        LobbyChallengeText.streakCount(record.bestStreak),
        LobbyChallengeText.bestStreak,
      ),
    ];
    return Container(
      padding: EdgeInsets.fromLTRB(m.px(14), m.px(18), m.px(14), m.px(16)),
      decoration: BoxDecoration(
        color: LobbyProtoStyle.primary,
        borderRadius: BorderRadius.circular(m.px(24)),
        boxShadow: LobbyProtoStyle.primaryShadow(m.scale),
      ),
      child: Column(
        children: <Widget>[
          Row(
            children: <Widget>[
              for (var i = 0; i < stats.length; i++) ...<Widget>[
                if (i > 0)
                  Container(
                    width: 1,
                    height: m.px(LobbyCollectionSpec.statHeight),
                    color: LobbyProtoStyle.surfaceA(.25),
                  ),
                Expanded(
                  child: Column(
                    children: <Widget>[
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          stats[i].$1,
                          style: LobbyProtoStyle.text(
                            m.px(24),
                            weight: FontWeight.w900,
                            letterSpacing: m.px(-.4),
                            color: LobbyProtoStyle.surface,
                            locale: locale,
                          ),
                        ),
                      ),
                      SizedBox(height: m.px(2)),
                      Text(
                        stats[i].$2,
                        style: LobbyProtoStyle.text(
                          m.px(13),
                          color: LobbyProtoStyle.surfaceA(.86),
                          locale: locale,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
          SizedBox(height: m.px(16)),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Text(LobbyChallengeText.unlocked, style: strong),
              Text(
                '${collection.unlockedCount} / ${LobbyChallenge.values.length}',
                style: strong,
              ),
            ],
          ),
          SizedBox(height: m.px(8)),
          Row(
            children: <Widget>[
              for (
                var i = 0;
                i < LobbyChallenge.values.length;
                i++
              ) ...<Widget>[
                if (i > 0) SizedBox(width: m.px(4)),
                Expanded(
                  child: Container(
                    height: m.px(LobbyCollectionSpec.pipHeight),
                    decoration: BoxDecoration(
                      color: i < collection.unlockedCount
                          ? LobbyProtoStyle.surface
                          : LobbyProtoStyle.surfaceA(.28),
                      borderRadius: BorderRadius.circular(m.px(4)),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _ChallengeTile extends StatelessWidget {
  const _ChallengeTile({
    required this.challenge,
    required this.collection,
    required this.using,
    required this.fresh,
    required this.busy,
    required this.onClaim,
    required this.onUse,
  });

  final LobbyChallenge challenge;
  final LobbyCollection collection;
  final bool using;

  /// 방금 풀렸는지입니다. 색종이가 한 번 터집니다.
  final bool fresh;
  final bool busy;
  final VoidCallback onClaim;
  final VoidCallback onUse;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    final locale = Localizations.maybeLocaleOf(context);
    final has = collection.isUnlocked(challenge);
    final ready = collection.isReady(challenge);
    final character = challenge.character;
    return Semantics(
      container: true,
      label: !has && !ready
          ? '${challenge.title}, ${LobbyChallengeText.locked}'
          : challenge.title,
      child: Container(
        key: ValueKey<String>('phone-challenge-${challenge.name}'),
        padding: EdgeInsets.all(m.px(9)),
        decoration: BoxDecoration(
          color: LobbyProtoStyle.surface,
          borderRadius: BorderRadius.circular(
            m.px(LobbyCollectionSpec.itemRadius),
          ),
          border: Border.all(
            color: ready ? LobbyProtoStyle.primary : LobbyProtoStyle.border,
            width: m.px(ready ? 2 : 1),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Container(
              height: m.px(LobbyCollectionSpec.itemStage),
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: has
                    ? LobbyCollectionSpec.tint(challenge.characterId)
                    : LobbyCollectionSpec.lockedTint,
                borderRadius: BorderRadius.circular(
                  m.px(LobbyCollectionSpec.itemStageRadius),
                ),
              ),
              child: Stack(
                alignment: Alignment.center,
                children: <Widget>[
                  LobbyCharacterFace(
                    character: character,
                    diameter: LobbyCollectionSpec.itemFace,
                    gray: !has,
                    opacity: has
                        ? 1
                        : ready
                        ? LobbyCollectionSpec.readyOpacity
                        : LobbyCollectionSpec.lockedOpacity,
                  ),
                  if (fresh) const _Burst(),
                  Positioned(
                    left: m.px(8),
                    top: m.px(8),
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: m.px(10),
                        vertical: m.px(4),
                      ),
                      decoration: BoxDecoration(
                        color: LobbyProtoStyle.surfaceA(.92),
                        borderRadius: BorderRadius.circular(m.px(999)),
                      ),
                      child: Text(
                        character.localizedLabel,
                        style: LobbyProtoStyle.text(
                          m.px(13),
                          weight: FontWeight.w700,
                          locale: locale,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    right: m.px(8),
                    top: m.px(8),
                    child: _StateMark(unlocked: has, ready: ready),
                  ),
                ],
              ),
            ),
            SizedBox(height: m.px(10)),
            Text(
              challenge.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: LobbyProtoStyle.text(
                m.px(16),
                weight: FontWeight.w900,
                locale: locale,
              ),
            ),
            SizedBox(height: m.px(2)),
            Text(
              challenge.goalText,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: LobbyProtoStyle.text(
                m.px(13),
                height: 1.35,
                color: LobbyProtoStyle.textMuted,
                locale: locale,
              ),
            ),
            const Spacer(),
            if (ready)
              LobbyPrimaryButton(
                key: ValueKey<String>(
                  'phone-challenge-claim-${challenge.name}',
                ),
                label: LobbyChallengeText.claim,
                onPressed: busy ? null : onClaim,
                height: LobbyCollectionSpec.actionHeight,
                radius: LobbyCollectionSpec.actionRadius,
                fontSize: 15,
                horizontalPadding: 8,
              )
            else if (has && using)
              _UsingLabel(text: LobbyChallengeText.using)
            else if (has)
              LobbyGhostButton(
                key: ValueKey<String>('phone-challenge-use-${challenge.name}'),
                label: LobbyChallengeText.use,
                onPressed: onUse,
                height: LobbyCollectionSpec.actionHeight,
                radius: LobbyCollectionSpec.actionRadius,
                horizontalPadding: 8,
                foreground: LobbyProtoStyle.primaryDeep,
                expand: true,
              )
            else
              _Progress(challenge: challenge, record: collection.record),
          ],
        ),
      ),
    );
  }
}

/// 풀린 캐릭터는 초록 체크, 잠긴 캐릭터는 자물쇠입니다.
class _StateMark extends StatelessWidget {
  const _StateMark({required this.unlocked, required this.ready});

  final bool unlocked;
  final bool ready;

  @override
  Widget build(BuildContext context) {
    if (ready) return const SizedBox.shrink();
    final m = LobbyMetrics.of(context);
    return Container(
      width: m.px(26),
      height: m.px(26),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: unlocked ? LobbyProtoStyle.success : LobbyProtoStyle.surface,
      ),
      child: Icon(
        unlocked ? Icons.check_rounded : Icons.lock_outline_rounded,
        size: m.px(16),
        color: unlocked ? LobbyProtoStyle.surface : LobbyProtoStyle.textBody,
      ),
    );
  }
}

class _UsingLabel extends StatelessWidget {
  const _UsingLabel({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    return Container(
      height: m.px(LobbyCollectionSpec.actionHeight),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: LobbyProtoStyle.successSoft,
        borderRadius: BorderRadius.circular(
          m.px(LobbyCollectionSpec.actionRadius),
        ),
      ),
      child: Text(
        text,
        style: LobbyProtoStyle.text(
          m.px(15),
          weight: FontWeight.w700,
          color: LobbyProtoStyle.successText,
          locale: Localizations.maybeLocaleOf(context),
        ),
      ),
    );
  }
}

class _Progress extends StatelessWidget {
  const _Progress({required this.challenge, required this.record});

  final LobbyChallenge challenge;
  final LobbyPlayRecord record;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    final locale = Localizations.maybeLocaleOf(context);
    final now = challenge.progress(record);
    final percent = challenge == LobbyChallenge.quietMaster ? '%' : '';
    return SizedBox(
      height: m.px(LobbyCollectionSpec.actionHeight),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: <Widget>[
          Text.rich(
            TextSpan(
              children: <InlineSpan>[
                TextSpan(
                  text: '$now$percent',
                  style: LobbyProtoStyle.text(
                    m.px(16),
                    weight: FontWeight.w900,
                    color: LobbyProtoStyle.primary,
                    locale: locale,
                  ),
                ),
                TextSpan(text: ' / ${challenge.goal}${challenge.unit}'),
              ],
            ),
            style: LobbyProtoStyle.text(
              m.px(13),
              color: LobbyProtoStyle.textMuted,
              locale: locale,
            ),
          ),
          SizedBox(height: m.px(5)),
          ClipRRect(
            borderRadius: BorderRadius.circular(m.px(4)),
            child: LinearProgressIndicator(
              value: now / challenge.goal,
              minHeight: m.px(8),
              color: LobbyProtoStyle.primary,
              backgroundColor: LobbyProtoStyle.primaryA(.12),
            ),
          ),
        ],
      ),
    );
  }
}

/// 해금한 순간 한 번 터지는 색종이입니다.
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
