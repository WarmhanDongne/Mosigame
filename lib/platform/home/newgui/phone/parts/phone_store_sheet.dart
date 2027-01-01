import 'dart:async';
import 'dart:math' as math;

import 'package:game_kit/sound/sound_effects.dart';
import 'package:game_kit/sound/app_sounds.dart';
import 'package:game_kit/mosi_ui/mosi_alert.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:game_kit/core/constants/room_character.dart';
import 'package:game_kit/mosi_ui/mosi_pressable.dart';
import 'package:game_kit/mosi_ui/mosi_text.dart';
import 'package:project00/platform/home/collection/lobby_progress.dart';
import 'package:project00/platform/home/newgui/common/lobby_canvas.dart';
import 'package:project00/platform/home/newgui/common/lobby_collection_parts.dart';
import 'package:project00/platform/home/newgui/common/lobby_collection_strings.dart';
import 'package:project00/platform/home/newgui/common/lobby_controls.dart';
import 'package:project00/platform/home/newgui/common/lobby_game_cover.dart';
import 'package:project00/platform/home/newgui/common/lobby_modal.dart';
import 'package:project00/platform/home/newgui/common/lobby_models.dart';
import 'package:project00/platform/theme/lobby_collection_tokens.dart';
import 'package:project00/platform/theme/lobby_prototype_style.dart';

/// 휴대폰 상점을 엽니다. 떠 있는 동안에도 모은 캐릭터와 게임 목록을 따라갑니다.
Future<void> showPhoneStoreSheet({
  required BuildContext context,
  required ValueListenable<LobbyCollection> collection,
  required ValueListenable<List<LobbyGameView>> games,
  required String characterId,
  required Future<LobbyCollectionResult> Function(String characterId)
  onBuyCharacter,
  required Future<LobbyCollectionResult> Function(LobbyGameView game) onBuyGame,
  required ValueChanged<String> onUse,
  Map<String, String> characterPrices = const <String, String>{},
  String? gameId,
}) => showLobbySheet<void>(
  context: context,
  builder: (_) => PhoneStoreSheet(
    collection: collection,
    games: games,
    characterId: characterId,
    onBuyCharacter: onBuyCharacter,
    onBuyGame: onBuyGame,
    onUse: onUse,
    characterPrices: characterPrices,
    gameId: gameId,
  ),
);

/// 캐릭터와 게임을 구 모양 진열대에서 고르는 휴대폰 상점입니다.
class PhoneStoreSheet extends StatefulWidget {
  const PhoneStoreSheet({
    super.key,
    required this.collection,
    required this.games,
    required this.characterId,
    required this.onBuyCharacter,
    required this.onBuyGame,
    required this.onUse,
    this.characterPrices = const <String, String>{},
    this.gameId,
  });

  /// 처음부터 게임 진열대의 이 게임을 보여 줍니다.
  final String? gameId;

  final ValueListenable<LobbyCollection> collection;
  final ValueListenable<List<LobbyGameView>> games;
  final String characterId;
  final Future<LobbyCollectionResult> Function(String characterId)
  onBuyCharacter;
  final Future<LobbyCollectionResult> Function(LobbyGameView game) onBuyGame;
  final ValueChanged<String> onUse;

  /// 스토어에서 읽은 캐릭터 가격 표기입니다. 없으면 '준비 중'으로 보입니다.
  final Map<String, String> characterPrices;

  @override
  State<PhoneStoreSheet> createState() => _PhoneStoreSheetState();
}

class _PhoneStoreSheetState extends State<PhoneStoreSheet>
    with SingleTickerProviderStateMixin {
  /// 정면에 온 칸 번호입니다. 소수는 굴러가는 중간입니다.
  late final AnimationController _roll = AnimationController.unbounded(
    vsync: this,
  );
  late String _using = widget.characterId;
  bool _showGames = false;
  int _character = 0;
  int _game = 0;
  bool _buying = false;

  @override
  void initState() {
    super.initState();
    final gameId = widget.gameId;
    if (gameId == null) return;
    final index = _games.indexWhere((game) => game.id == gameId);
    _showGames = true;
    _game = math.max(0, index);
    _roll.value = (LobbyCollectionSpec.gameSlot + _game).toDouble();
  }

  @override
  void dispose() {
    _roll.dispose();
    super.dispose();
  }

  List<LobbyGameView> get _games => widget.games.value
      .take(LobbyCollectionSpec.gameSlots)
      .toList(growable: false);

  int get _count => _showGames ? _games.length : storeCharacters.length;
  int get _base => _showGames ? LobbyCollectionSpec.gameSlot : 0;

  void _rollTo(int slot, {bool turn = false}) {
    if (MediaQuery.disableAnimationsOf(context)) {
      _roll.value = slot.toDouble();
      return;
    }
    unawaited(
      _roll.animateTo(
        slot.toDouble(),
        duration: turn
            ? LobbyCollectionSpec.shelfTurn
            : LobbyCollectionSpec.shelfStep,
        curve: LobbyCollectionSpec.shelfCurve,
      ),
    );
  }

  void _pick(int index) {
    if (_count == 0) return;
    final next = index.clamp(0, _count - 1);
    if (next != (_showGames ? _game : _character)) {
      SoundEffects.play(context, AppSounds.page);
    }
    setState(() => _showGames ? _game = next : _character = next);
    _rollTo(_base + next);
  }

  void _selectTab(bool games) {
    if (games == _showGames) return;
    SoundEffects.play(context, AppSounds.page);
    setState(() => _showGames = games);
    final int index = games
        ? math.min(_game, math.max(0, _games.length - 1))
        : _character;
    _rollTo(_base + index, turn: true);
  }

  void _drag(DragUpdateDetails details, LobbyMetrics m) {
    if (_count == 0) return;
    _roll.stop();
    final moved =
        _roll.value -
        (details.primaryDelta ?? 0) / m.px(LobbyCollectionSpec.dragPerSlot);
    _roll.value = moved.clamp(_base - .4, _base + _count - .6);
  }

  void _dragEnd(DragEndDetails details) {
    final speed = details.primaryVelocity ?? 0;
    final now = _roll.value - _base;
    final target = speed < -300
        ? now.ceil()
        : speed > 300
        ? now.floor()
        : now.round();
    _pick(target);
  }

  void _say(String message, MosiAlertKind kind) =>
      MosiAlert.show(context, message, kind: kind);

  Future<void> _buy(Future<LobbyCollectionResult> Function() request) async {
    if (_buying) return;
    setState(() => _buying = true);
    final result = await request();
    if (!mounted) return;
    setState(() => _buying = false);
    switch (result) {
      case LobbyCollectionResult.done:
        SoundEffects.play(context, AppSounds.buy);
        _say(PhoneStoreText.bought, MosiAlertKind.done);
      case LobbyCollectionResult.unavailable:
        _say(PhoneStoreText.buyLater, MosiAlertKind.news);
      case LobbyCollectionResult.failed:
        _say(PhoneStoreText.buyFailed, MosiAlertKind.failed);
      case LobbyCollectionResult.canceled:
        break;
    }
  }

  void _use(String characterId) {
    widget.onUse(characterId);
    setState(() => _using = characterId);
    _say(PhoneStoreText.profileChanged, MosiAlertKind.done);
  }

  @override
  Widget build(BuildContext context) {
    return LobbyModalScope(
      builder: (context, m, _) {
        final media = MediaQuery.of(context);
        return Material(
          type: MaterialType.transparency,
          child: Container(
            key: const ValueKey('phone-store-sheet'),
            width: double.infinity,
            height: media.size.height,
            decoration: BoxDecoration(gradient: LobbyProtoStyle.canvas),
            child: ListenableBuilder(
              listenable: Listenable.merge(<Listenable>[
                widget.collection,
                widget.games,
              ]),
              builder: (context, _) => Stack(
                children: <Widget>[
                  Positioned.fill(
                    child: Padding(
                      padding: EdgeInsets.only(
                        top: math.max(media.padding.top, m.px(44)) + m.px(10),
                        bottom: math.max(media.padding.bottom, m.px(24)),
                      ),
                      child: _content(m),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _content(LobbyMetrics m) {
    final side = EdgeInsets.symmetric(horizontal: m.px(20));
    final locale = Localizations.maybeLocaleOf(context);
    return Column(
      children: <Widget>[
        Padding(
          padding: side,
          child: Row(
            children: <Widget>[
              Expanded(
                child: MosiText(
                  PhoneStoreText.title,
                  style: LobbyProtoStyle.text(
                    m.px(26),
                    weight: FontWeight.w900,
                    letterSpacing: m.px(-.6),
                    locale: locale,
                  ),
                ),
              ),
              LobbySheetCloseButton(
                key: const ValueKey('phone-store-close'),
                label: PhoneStoreText.close,
                onPressed: () => Navigator.of(context).maybePop(),
              ),
            ],
          ),
        ),
        SizedBox(height: m.px(12)),
        Padding(padding: side, child: _tabs(m)),
        SizedBox(height: m.px(6)),
        _shelf(m),
        SizedBox(height: m.px(8)),
        Padding(padding: side, child: _caption(m)),
        SizedBox(height: m.px(18)),
        Expanded(
          child: SingleChildScrollView(
            padding: EdgeInsets.symmetric(
              horizontal: m.px(34),
              vertical: m.px(6),
            ),
            child: _showGames && _games.isEmpty
                ? const LobbyLoadingNote()
                : _thumbs(m),
          ),
        ),
        Padding(padding: side, child: _actions(m)),
      ],
    );
  }

  Widget _tabs(LobbyMetrics m) {
    final locale = Localizations.maybeLocaleOf(context);
    Widget tab(String label, bool games) {
      final on = games == _showGames;
      return Expanded(
        child: MosiPressable(
          key: ValueKey<String>('phone-store-tab-${games ? 'game' : 'char'}'),
          onPressed: () => _selectTab(games),
          haptic: true,
          builder: (context, pressed) => Semantics(
            selected: on,
            child: AnimatedContainer(
              duration: MosiPressable.releaseDuration,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: on
                    ? LobbyProtoStyle.primary
                    : LobbyProtoStyle.primaryA(0),
                borderRadius: BorderRadius.circular(m.px(14)),
              ),
              child: MosiText(
                label,
                style: LobbyProtoStyle.text(
                  m.px(16),
                  weight: FontWeight.w700,
                  color: on
                      ? LobbyProtoStyle.surface
                      : LobbyProtoStyle.textBody,
                  locale: locale,
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Semantics(
      container: true,
      label: PhoneStoreText.tabs,
      child: LobbyGlassPanel(
        radius: 18,
        opacity: .92,
        height: 52,
        padding: EdgeInsets.all(m.px(4)),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            tab(PhoneStoreText.characters, false),
            SizedBox(width: m.px(4)),
            tab(PhoneStoreText.games, true),
          ],
        ),
      ),
    );
  }

  /// 스무 칸짜리 둥근 진열대입니다. 멀리 돌아간 칸부터 그려 겹침을 맞춥니다.
  Widget _shelf(LobbyMetrics m) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onHorizontalDragUpdate: (details) => _drag(details, m),
      onHorizontalDragEnd: _dragEnd,
      child: SizedBox(
        width: double.infinity,
        height: m.px(LobbyCollectionSpec.shelfHeight),
        child: ClipRect(
          child: AnimatedBuilder(
            animation: _roll,
            builder: (context, _) {
              final middle = _roll.value.round();
              final reach =
                  LobbyCollectionSpec.shelfVisibleDegrees ~/
                  LobbyCollectionSpec.slotDegrees;
              final slots =
                  <int>[
                    for (var i = middle - reach; i <= middle + reach; i++) i,
                  ]..sort(
                    (a, b) => (b - _roll.value).abs().compareTo(
                      (a - _roll.value).abs(),
                    ),
                  );
              return Stack(
                alignment: Alignment.center,
                children: <Widget>[
                  for (final slot in slots)
                    for (final row in const <int>[-1, 1])
                      _seat(m, slot, row, const LobbyBlankTile(radius: 26)),
                  for (final slot in slots) _seat(m, slot, 0, _tile(m, slot)),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _seat(LobbyMetrics m, int slot, int row, Widget child) {
    const step = LobbyCollectionSpec.slotDegrees * math.pi / 180;
    final radius = m.px(LobbyCollectionSpec.shelfRadius);
    final transform = Matrix4.identity()
      ..setEntry(3, 2, -1 / m.px(LobbyCollectionSpec.shelfPerspective))
      ..multiply(Matrix4.translationValues(0, 0, -radius))
      ..multiply(Matrix4.rotationY((slot - _roll.value) * step))
      ..multiply(Matrix4.rotationX(row * step))
      ..multiply(Matrix4.translationValues(0, 0, radius));
    return Transform(
      transform: transform,
      alignment: Alignment.center,
      child: SizedBox.square(
        dimension: m.px(LobbyCollectionSpec.shelfTile),
        child: child,
      ),
    );
  }

  Widget _tile(LobbyMetrics m, int slot) {
    final games = _games;
    final gameIndex = slot - LobbyCollectionSpec.gameSlot;
    final radius = BorderRadius.circular(
      m.px(LobbyCollectionSpec.shelfTileRadius),
    );
    final selected =
        slot == _base + (_showGames ? _game : _character) && _count > 0;
    Widget? face;
    String label = '';
    int index = 0;
    if (slot >= 0 && slot < storeCharacters.length) {
      final character = storeCharacters[slot];
      index = slot;
      label = character.localizedLabel;
      face = DecoratedBox(
        decoration: BoxDecoration(
          color: LobbyCollectionSpec.tint(character.id),
          borderRadius: radius,
        ),
        child: Center(
          child: LobbyCharacterFace(
            character: character,
            diameter: LobbyCollectionSpec.shelfTile,
          ),
        ),
      );
    } else if (gameIndex >= 0 && gameIndex < games.length) {
      index = gameIndex;
      label = games[gameIndex].name;
      face = LobbyGameCover(
        game: games[gameIndex],
        size: LobbyCollectionSpec.shelfTile,
        radius: LobbyCollectionSpec.shelfTileRadius,
        titleSize: 34,
      );
    }
    if (face == null) return const LobbyBlankTile(radius: 26);
    return MosiPressable(
      onPressed: () => _pick(index),
      semanticLabel: label,
      builder: (context, pressed) => DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: radius,
          boxShadow: selected
              ? <BoxShadow>[
                  BoxShadow(
                    color: LobbyProtoStyle.primaryA(.34),
                    blurRadius: m.px(34),
                    offset: Offset(0, m.px(16)),
                  ),
                  BoxShadow(
                    color: LobbyProtoStyle.primary,
                    spreadRadius: m.px(8),
                  ),
                  BoxShadow(
                    color: LobbyProtoStyle.surface,
                    spreadRadius: m.px(4),
                  ),
                ]
              : LobbyProtoStyle.glassShadow(m.scale),
        ),
        child: face,
      ),
    );
  }

  LobbyGameView? get _selectedGame {
    final games = _games;
    if (games.isEmpty) return null;
    return games[_game.clamp(0, games.length - 1)];
  }

  Widget _caption(LobbyMetrics m) {
    final locale = Localizations.maybeLocaleOf(context);
    final game = _selectedGame;
    final name = !_showGames
        ? storeCharacters[_character].localizedLabel
        : game?.name ?? PhoneStoreText.noGames;
    final description = !_showGames
        ? PhoneStoreText.traits[_character]
        : game?.description ?? '';
    return Column(
      children: <Widget>[
        FittedBox(
          fit: BoxFit.scaleDown,
          child: MosiText(
            name,
            style: LobbyProtoStyle.title(m.px(34), locale: locale),
          ),
        ),
        SizedBox(height: m.px(6)),
        SizedBox(
          height: m.px(44),
          child: MosiText(
            description,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: LobbyProtoStyle.text(
              m.px(15),
              height: 1.4,
              color: LobbyProtoStyle.textBody,
              locale: locale,
            ),
          ),
        ),
      ],
    );
  }

  /// 아래쪽 작은 목록입니다. 가진 것은 초록 체크가 붙습니다.
  Widget _thumbs(LobbyMetrics m) {
    final games = _games;
    final owned = widget.collection.value.owned;
    return GridView.count(
      crossAxisCount: 4,
      shrinkWrap: true,
      padding: EdgeInsets.zero,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: m.px(12),
      crossAxisSpacing: m.px(20),
      children: <Widget>[
        for (var i = 0; i < _count; i++)
          _Thumb(
            label: _showGames
                ? games[i].name
                : storeCharacters[i].localizedLabel,
            selected: i == (_showGames ? _game : _character),
            owned: _showGames
                ? games[i].owned
                : owned.contains(storeCharacters[i].id),
            round: !_showGames,
            onPressed: () => _pick(i),
            child: _showGames
                ? LobbyGameCover(
                    game: games[i],
                    size: LobbyCollectionSpec.thumb,
                    radius: 18,
                    showTitle: false,
                    shadow: const <BoxShadow>[],
                  )
                : LobbyCharacterFace(
                    character: storeCharacters[i],
                    diameter: LobbyCollectionSpec.thumb,
                  ),
          ),
      ],
    );
  }

  Widget _actions(LobbyMetrics m) {
    final locale = Localizations.maybeLocaleOf(context);
    final game = _selectedGame;
    if (_showGames && game == null) return const SizedBox.shrink();
    final character = storeCharacters[_character];
    final owned = _showGames
        ? game!.owned
        : widget.collection.value.owned.contains(character.id);
    final price = _showGames
        ? game!.price
        : widget.characterPrices[character.id];
    final Widget trailing;
    if (owned && _showGames) {
      trailing = Flexible(
        child: MosiText(
          PhoneStoreText.gameReady,
          textAlign: TextAlign.end,
          style: LobbyProtoStyle.text(
            m.px(14),
            height: 1.4,
            color: LobbyProtoStyle.textBody,
            locale: locale,
          ),
        ),
      );
    } else if (owned && character.id == _using) {
      trailing = MosiText(
        PhoneStoreText.using,
        style: LobbyProtoStyle.text(
          m.px(16),
          weight: FontWeight.w700,
          color: LobbyProtoStyle.primaryDeep,
          locale: locale,
        ),
      );
    } else if (owned) {
      trailing = LobbyPrimaryButton(
        key: const ValueKey('phone-store-use'),
        label: PhoneStoreText.use,
        onPressed: () => _use(character.id),
        height: 58,
        radius: 18,
        fontSize: 17,
        horizontalPadding: 22,
      );
    } else {
      trailing = LobbyPrimaryButton(
        key: const ValueKey('phone-store-buy'),
        label: PhoneStoreText.buy,
        onPressed: price == null || _buying
            ? null
            : () => unawaited(
                _buy(
                  () => _showGames
                      ? widget.onBuyGame(game!)
                      : widget.onBuyCharacter(character.id),
                ),
              ),
        height: 58,
        radius: 18,
        fontSize: 18,
        horizontalPadding: 22,
        icon: Icon(
          Icons.shopping_bag_outlined,
          size: m.px(21),
          color: LobbyProtoStyle.surface,
        ),
      );
    }
    final status = owned
        ? PhoneStoreText.owned
        : price ?? PhoneStoreText.comingSoon;
    return LobbyGlassPanel(
      radius: 26,
      opacity: .94,
      padding: EdgeInsets.fromLTRB(m.px(20), m.px(12), m.px(12), m.px(12)),
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: m.px(58)),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            MosiText(
              status,
              style: LobbyProtoStyle.text(
                m.px(owned || price == null ? 19 : 26),
                weight: FontWeight.w900,
                color: owned
                    ? LobbyProtoStyle.successText
                    : LobbyProtoStyle.primary,
                locale: locale,
              ),
            ),
            SizedBox(width: m.px(12)),
            trailing,
          ],
        ),
      ),
    );
  }
}

class _Thumb extends StatelessWidget {
  const _Thumb({
    required this.label,
    required this.selected,
    required this.owned,
    required this.round,
    required this.onPressed,
    required this.child,
  });

  final String label;
  final bool selected;
  final bool owned;
  final bool round;
  final VoidCallback onPressed;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    return Center(
      child: MosiPressable(
        onPressed: onPressed,
        semanticLabel: owned ? '$label, ${PhoneStoreText.owned}' : label,
        builder: (context, pressed) => Stack(
          clipBehavior: Clip.none,
          children: <Widget>[
            DecoratedBox(
              decoration: BoxDecoration(
                shape: round ? BoxShape.circle : BoxShape.rectangle,
                borderRadius: round ? null : BorderRadius.circular(m.px(18)),
                boxShadow: <BoxShadow>[
                  if (selected)
                    BoxShadow(
                      color: LobbyProtoStyle.primary,
                      spreadRadius: m.px(5),
                    ),
                  BoxShadow(
                    color: LobbyProtoStyle.surface,
                    spreadRadius: m.px(selected ? 2.5 : 2),
                  ),
                ],
              ),
              child: child,
            ),
            if (owned)
              Positioned(
                right: -m.px(4),
                bottom: -m.px(4),
                child: Container(
                  width: m.px(22),
                  height: m.px(22),
                  decoration: BoxDecoration(
                    color: LobbyProtoStyle.success,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: LobbyProtoStyle.surface,
                      width: m.px(2),
                    ),
                  ),
                  child: Icon(
                    Icons.check_rounded,
                    size: m.px(13),
                    color: LobbyProtoStyle.surface,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
