import 'dart:async';

import 'package:game_kit/sound/sound_effects.dart';
import 'package:game_kit/sound/app_sounds.dart';
import 'package:game_kit/mosi_ui/mosi_alert.dart';
import 'package:flutter/material.dart';
import 'package:project00/platform/home/collection/firebase_lobby_collection_gateway.dart';
import 'package:project00/platform/home/collection/lobby_collection_gateway.dart';
import 'package:project00/platform/home/collection/lobby_progress.dart';
import 'package:project00/platform/home/collection/lobby_settlement.dart';
import 'package:project00/platform/home/collection/play_settlement_watcher.dart';
import 'package:project00/platform/home/newgui/common/lobby_collection_strings.dart';
import 'package:project00/platform/home/newgui/phone/phone_settle_view.dart';

/// 정산 화면을 닫기와 도전과제 해금에 연결합니다.
class PhoneSettleScreen extends StatefulWidget {
  const PhoneSettleScreen({
    super.key,
    required this.play,
    required this.characterId,
    this.result,
    this.gateway = const FirebaseLobbyCollectionGateway(),
  });

  /// 처음 보여 줄 기록입니다. [result]가 있으면 이번 판이 반영되기 전 값입니다.
  final PlaySettlement play;
  final String? characterId;

  /// 서버가 이번 판을 기록하면 알려 줍니다. null을 받으면 늦어진다고 알립니다.
  final Future<PlaySettlement?>? result;
  final LobbyCollectionGateway gateway;

  @override
  State<PhoneSettleScreen> createState() => _PhoneSettleScreenState();
}

class _PhoneSettleScreenState extends State<PhoneSettleScreen> {
  late LobbySettlement _settlement = widget.play.settlement;
  late LobbyCollection _collection = widget.play.collection;

  /// 서버 답을 기다리지 않고 먼저 푼 캐릭터입니다.
  final Set<String> _unlocked = <String>{};

  @override
  void initState() {
    super.initState();
    unawaited(_wait());
  }

  Future<void> _wait() async {
    final result = widget.result;
    if (result == null) return;
    final play = await result;
    if (!mounted) return;
    setState(() {
      if (play == null) {
        _settlement = _settlement.withOutcome(LobbyGameOutcome.late);
      } else {
        _settlement = play.settlement;
        _collection = play.collection;
      }
    });
  }

  Future<void> _unlock(LobbyChallenge challenge) async {
    if (_unlocked.contains(challenge.characterId)) return;
    SoundEffects.play(context, AppSounds.unlock);
    setState(() => _unlocked.add(challenge.characterId));
    _say(
      LobbyChallengeText.opened(challenge.character.localizedLabel),
      MosiAlertKind.done,
    );
    final result = await widget.gateway.claim(challenge);
    if (!mounted || result == LobbyCollectionResult.done) return;
    setState(() => _unlocked.remove(challenge.characterId));
    _say(LobbyChallengeText.claimFailed, MosiAlertKind.failed);
  }

  void _say(String message, MosiAlertKind kind) {
    MosiAlert.show(context, message, kind: kind);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: PhoneSettleView(
      settlement: _settlement,
      characterId: widget.characterId,
      collection: _collection.copyWith(
        unlocked: {..._collection.unlocked, ..._unlocked},
      ),
      onDone: () => Navigator.of(context).maybePop(),
      onUnlock: _unlock,
    ),
  );
}
