import 'package:flutter/material.dart';
import 'package:project00/platform/home/collection/firebase_lobby_collection_gateway.dart';
import 'package:project00/platform/home/collection/lobby_collection_gateway.dart';
import 'package:project00/platform/home/collection/lobby_progress.dart';
import 'package:project00/platform/home/collection/play_settlement_watcher.dart';
import 'package:project00/platform/home/newgui/common/lobby_collection_strings.dart';
import 'package:project00/platform/home/newgui/phone/phone_settle_view.dart';

/// 정산 화면을 닫기와 도전과제 해금에 연결합니다.
class PhoneSettleScreen extends StatefulWidget {
  const PhoneSettleScreen({
    super.key,
    required this.play,
    required this.characterId,
    this.gateway = const FirebaseLobbyCollectionGateway(),
  });

  final PlaySettlement play;
  final String? characterId;
  final LobbyCollectionGateway gateway;

  @override
  State<PhoneSettleScreen> createState() => _PhoneSettleScreenState();
}

class _PhoneSettleScreenState extends State<PhoneSettleScreen> {
  late LobbyCollection _collection = widget.play.collection;
  bool _claiming = false;

  Future<void> _unlock(LobbyChallenge challenge) async {
    if (_claiming) return;
    _claiming = true;
    final result = await widget.gateway.claim(challenge);
    _claiming = false;
    if (!mounted) return;
    final done = result == LobbyCollectionResult.done;
    if (done) {
      setState(
        () => _collection = _collection.copyWith(
          unlocked: {..._collection.unlocked, challenge.characterId},
        ),
      );
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            done
                ? LobbyChallengeText.opened(challenge.character.localizedLabel)
                : LobbyChallengeText.claimFailed,
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: PhoneSettleView(
      settlement: widget.play.settlement,
      characterId: widget.characterId,
      collection: _collection,
      onDone: () => Navigator.of(context).maybePop(),
      onUnlock: _unlock,
    ),
  );
}
