import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:game_kit/core/constants/room_character.dart';
import 'package:game_kit/mosi_ui/mosi_motion.dart';
import 'package:game_kit/mosi_ui/mosi_pressable.dart';
import 'package:game_kit/mosi_ui/mosi_text.dart';
import 'package:game_kit/sound/app_sounds.dart';
import 'package:game_kit/sound/sound_effects.dart';
import 'package:project00/platform/auth/models/nickname_policy.dart';
import 'package:project00/platform/home/collection/lobby_progress.dart';
import 'package:project00/platform/home/newgui/common/lobby_canvas.dart';
import 'package:project00/platform/home/newgui/common/lobby_collection_strings.dart';
import 'package:project00/platform/home/newgui/common/lobby_strings.dart';
import 'package:project00/platform/home/newgui/common/phone_home_strings.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_stage_parts.dart';
import 'package:project00/platform/theme/lobby_collection_tokens.dart';
import 'package:project00/platform/theme/lobby_phone_tokens.dart';
import 'package:project00/platform/theme/lobby_prototype_style.dart';

/// 캐릭터를 한 줄로 소개합니다. 도전과제로 얻은 캐릭터는 그 도전과제 이름입니다.
String phoneCharacterTrait(String characterId) {
  for (final (i, character) in storeCharacters.indexed) {
    if (character.id == characterId) return PhoneStoreText.traits[i];
  }
  for (final challenge in LobbyChallenge.values) {
    if (challenge.characterId == characterId) return challenge.title;
  }
  return PhoneHomeText.trait(characterId) ?? '';
}

/// 캐릭터와 내 이름을 바꾸는 화면의 요소들입니다. 큰 캐릭터는 로비가 그립니다.
class PhoneCharacterPane extends StatefulWidget {
  const PhoneCharacterPane({
    super.key,
    required this.nickname,
    required this.characterId,
    required this.characters,
    required this.onCharacter,
    required this.onDone,
  });

  final String nickname;

  /// 지금 골라 둔 캐릭터입니다.
  final String characterId;
  final List<RoomCharacter> characters;
  final ValueChanged<RoomCharacter> onCharacter;

  /// 저장합니다. 저장하지 못했으면 이름 칸 위에 보여 줄 까닭을 돌려줍니다.
  final Future<String?> Function(String nickname) onDone;

  @override
  State<PhoneCharacterPane> createState() => _PhoneCharacterPaneState();
}

class _PhoneCharacterPaneState extends State<PhoneCharacterPane> {
  late final TextEditingController _name = TextEditingController(
    text: widget.nickname,
  );
  final FocusNode _focus = FocusNode();
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _focus.addListener(_refresh);
  }

  void _refresh() => setState(() {});

  @override
  void didUpdateWidget(PhoneCharacterPane oldWidget) {
    super.didUpdateWidget(oldWidget);
    // 열어 둔 사이 저장된 이름이 늦게 왔고 아직 고치지 않았으면 따라갑니다.
    if (oldWidget.nickname != widget.nickname &&
        _name.text == oldWidget.nickname) {
      _name.text = widget.nickname;
    }
  }

  @override
  void dispose() {
    _focus
      ..removeListener(_refresh)
      ..dispose();
    _name.dispose();
    super.dispose();
  }

  Future<void> _done() async {
    if (_saving) return;
    final name = _name.text.trim();
    if (name.runes.length < nicknameMinLength) {
      SoundEffects.play(context, AppSounds.deny);
      setState(() => _error = PhoneLobbyText.pShort);
      _focus.requestFocus();
      return;
    }
    _focus.unfocus();
    setState(() {
      _saving = true;
      _error = null;
    });
    final error = await widget.onDone(name);
    if (!mounted) return;
    setState(() {
      _saving = false;
      _error = error;
    });
    SoundEffects.play(
      context,
      error == null ? AppSounds.select : AppSounds.deny,
    );
  }

  @override
  Widget build(BuildContext context) {
    final stage = PhoneStage.of(context);
    final m = stage.m;
    final locale = Localizations.maybeLocaleOf(context);
    final keyboard = MediaQuery.viewInsetsOf(context).bottom / m.scale;
    // 키보드가 올라오면 이름 칸이 바로 위로 따라 올라갑니다.
    final fieldTop = keyboard > 0
        ? stage.height - keyboard - 84
        : stage.bottom(668);
    final character = roomCharacterById(widget.characterId);
    return Stack(
      children: <Widget>[
        Positioned(
          left: m.px(20),
          right: m.px(78),
          top: m.px(stage.top(64)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              MosiFitText(
                character.localizedLabel,
                alignment: Alignment.centerLeft,
                style: LobbyProtoStyle.text(
                  m.px(42),
                  weight: FontWeight.w900,
                  height: 1.4,
                  letterSpacing: m.px(-1.7),
                  locale: locale,
                ),
              ),
              MosiText(
                phoneCharacterTrait(character.id),
                style: LobbyProtoStyle.text(
                  m.px(16),
                  color: LobbyProtoStyle.textBody,
                  locale: locale,
                ),
              ),
            ],
          ),
        ),
        Positioned(
          right: m.px(12),
          top: m.px(stage.top(128)),
          width: m.px(66),
          child: _rail(stage),
        ),
        AnimatedPositioned(
          duration: MosiMotion.of(context, MosiMotion.state),
          left: m.px(20),
          right: m.px(20),
          top: m.px(fieldTop - 32),
          child: PhoneRise(child: _field(m, locale)),
        ),
        Positioned(
          left: m.px(20),
          right: m.px(20),
          bottom: m.px(stage.fromBottom(20)),
          child: PhoneRise(
            index: 1,
            child: PhonePill(
              key: const ValueKey('phone-pick-done'),
              label: _saving
                  ? PhoneLobbyText.enterPreparing
                  : PhoneHomeText.useThis,
              onPressed: _saving ? null : () => unawaited(_done()),
              height: 54,
            ),
          ),
        ),
      ],
    );
  }

  /// 캐릭터 동그라미의 크기와 한 명이 차지하는 높이, 줄의 위아래 여백입니다.
  static const double _faceSize = 46;
  static const double _faceStep = 54;
  static const double _railEdge = 4;

  /// 어느 기기에서나 한 번에 보이는 캐릭터 수입니다.
  static const int _railCount = 8;

  /// 오른쪽에 세로로 놓인 캐릭터들입니다. 모은 캐릭터가 많으면 위아래로 밀고,
  /// 멈출 때는 한 명 단위로 서서 아무도 잘리지 않습니다.
  Widget _rail(PhoneStage stage) {
    final m = stage.m;
    // 줄이 이름 칸에 닿지 않는 높이입니다. 모자라면 한 명씩 덜 보여 줍니다.
    final space = stage.bottom(624) - stage.top(128) - _railEdge * 2;
    final count = math.min(
      math.min(widget.characters.length, _railCount),
      math.max(1, space ~/ _faceStep),
    );
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: PhoneHomeText.pickCharacter,
      child: Container(
        clipBehavior: Clip.antiAlias,
        padding: EdgeInsets.symmetric(vertical: m.px(_railEdge)),
        decoration: BoxDecoration(
          color: LobbyProtoStyle.primaryA(.1),
          borderRadius: BorderRadius.circular(m.px(33)),
        ),
        child: SizedBox(
          height: m.px(_faceStep * count),
          child: SingleChildScrollView(
            key: const ValueKey('phone-pick-rail'),
            physics: _WholeFaceScroll(m.px(_faceStep)),
            child: Column(
              children: <Widget>[
                for (final (i, character) in widget.characters.indexed)
                  SizedBox(
                    height: m.px(_faceStep),
                    child: Center(
                      child: PhoneRise(
                        index: math.min(i, 6),
                        child: _choice(m, character),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _choice(LobbyMetrics m, RoomCharacter character) {
    final selected = character.id == roomCharacterById(widget.characterId).id;
    return MosiPressable(
      key: ValueKey<String>('phone-pick-${character.id}'),
      onPressed: () {
        if (selected) return;
        SoundEffects.play(context, AppSounds.pick);
        widget.onCharacter(character);
      },
      haptic: true,
      semanticLabel: character.localizedLabel,
      builder: (context, pressed) => Semantics(
        selected: selected,
        child: AnimatedContainer(
          duration: MosiMotion.of(context, MosiMotion.state),
          width: m.px(_faceSize),
          height: m.px(_faceSize),
          padding: EdgeInsets.all(m.px(5)),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: LobbyCollectionSpec.tint(character.id),
            border: Border.all(
              color: selected
                  ? LobbyProtoStyle.primary
                  : LobbyProtoStyle.primaryA(0),
              width: m.px(4),
              strokeAlign: BorderSide.strokeAlignOutside,
            ),
          ),
          child: PhoneFigure(characterId: character.id),
        ),
      ),
    );
  }

  Widget _field(LobbyMetrics m, Locale? locale) {
    final focused = _focus.hasFocus, error = _error;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Semantics(
          liveRegion: error != null,
          child: SizedBox(
            height: m.px(32),
            child: Padding(
              padding: EdgeInsets.only(left: m.px(8)),
              child: MosiFitText(
                error ?? PhoneHomeText.myName,
                alignment: Alignment.centerLeft,
                style: LobbyProtoStyle.text(
                  m.px(16),
                  weight: FontWeight.w700,
                  color: error == null
                      ? LobbyProtoStyle.ink
                      : LobbyProtoStyle.fresh,
                  locale: locale,
                ),
              ),
            ),
          ),
        ),
        MosiShake(
          trigger: error,
          child: AnimatedContainer(
            duration: MosiMotion.of(context, MosiMotion.state),
            height: m.px(72),
            padding: m.insets(left: 26, right: 12),
            decoration: BoxDecoration(
              color: PhoneLobbySpec.card,
              borderRadius: BorderRadius.circular(m.px(36)),
              border: Border.all(
                color: error != null
                    ? LobbyProtoStyle.fresh
                    : focused
                    ? LobbyProtoStyle.primary
                    : LobbyProtoStyle.primaryA(.3),
                width: m.px(focused ? 3 : 2),
              ),
            ),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: TextField(
                    key: const ValueKey('phone-pick-nickname'),
                    controller: _name,
                    focusNode: _focus,
                    readOnly: _saving,
                    maxLength: nicknameMaxLength,
                    textInputAction: TextInputAction.done,
                    cursorColor: LobbyProtoStyle.primary,
                    onChanged: (_) => setState(() => _error = null),
                    decoration: InputDecoration(
                      filled: false,
                      contentPadding: EdgeInsets.zero,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      disabledBorder: InputBorder.none,
                      errorBorder: InputBorder.none,
                      focusedErrorBorder: InputBorder.none,
                      counterText: '',
                      isCollapsed: true,
                      semanticCounterText: '',
                      hintText: PhoneHomeText.myName,
                    ),
                    style: LobbyProtoStyle.text(
                      m.px(28),
                      weight: FontWeight.w900,
                      letterSpacing: m.px(-1),
                      locale: locale,
                    ),
                  ),
                ),
                SizedBox(width: m.px(8)),
                if (focused)
                  Padding(
                    padding: EdgeInsets.only(right: m.px(14)),
                    child: MosiText(
                      '${_name.text.runes.length}/$nicknameMaxLength',
                      style: LobbyProtoStyle.text(
                        m.px(16),
                        weight: FontWeight.w700,
                        color: LobbyProtoStyle.textBody,
                      ),
                    ),
                  )
                else
                  MosiPressable(
                    onPressed: _focus.requestFocus,
                    semanticLabel: PhoneLobbyText.editProf,
                    builder: (context, pressed) => Container(
                      width: m.px(44),
                      height: m.px(44),
                      decoration: BoxDecoration(
                        color: LobbyProtoStyle.primary,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.edit_rounded,
                        size: m.px(20),
                        color: LobbyProtoStyle.surface,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// 밀다가 놓으면 캐릭터 한 명([step])의 경계에 맞춰 멈춥니다.
class _WholeFaceScroll extends ScrollPhysics {
  const _WholeFaceScroll(this.step, {super.parent});

  final double step;

  @override
  _WholeFaceScroll applyTo(ScrollPhysics? ancestor) =>
      _WholeFaceScroll(step, parent: buildParent(ancestor));

  @override
  Simulation? createBallisticSimulation(
    ScrollMetrics position,
    double velocity,
  ) {
    final fling = super.createBallisticSimulation(position, velocity);
    // 끝을 넘겼으면 기기의 기본 움직임이 끝으로 돌려놓습니다.
    if (position.outOfRange) return fling;
    final rest = fling?.x(double.infinity) ?? position.pixels;
    final target = ((rest / step).round() * step).clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );
    final tolerance = toleranceFor(position);
    if ((target - position.pixels).abs() < tolerance.distance) return null;
    return ScrollSpringSimulation(
      spring,
      position.pixels,
      target,
      velocity,
      tolerance: tolerance,
    );
  }
}
