import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:game_kit/core/constants/room_character.dart';
import 'package:game_kit/mosi_ui/mosi_motion.dart';
import 'package:game_kit/mosi_ui/mosi_pressable.dart';
import 'package:game_kit/mosi_ui/mosi_text.dart';
import 'package:project00/platform/home/collection/lobby_progress.dart';
import 'package:project00/platform/home/newgui/common/lobby_collection_strings.dart';
import 'package:project00/platform/home/newgui/common/lobby_models.dart';
import 'package:project00/platform/home/newgui/common/lobby_strings.dart';
import 'package:project00/platform/home/newgui/common/phone_home_strings.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_challenge_pane.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_character_pane.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_code_pane.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_enter_button.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_games_pane.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_scanner_view.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_stage_parts.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_store_pane.dart';
import 'package:project00/platform/theme/lobby_phone_tokens.dart';
import 'package:project00/platform/theme/lobby_prototype_style.dart';

/// 휴대폰 로비가 지금 보여 주는 것입니다. 화면은 하나이고, 이 값에 따라 같은
/// 요소들이 자리를 옮깁니다.
enum PhoneHomeView {
  /// 맨 위 글자들, 큰 캐릭터, 아래 입장 칸이 있는 첫 모습입니다.
  home,
  store,
  challenges,
  games,
  settings,

  /// 캐릭터와 내 이름을 바꿉니다.
  character,

  /// 입장 칸이 카메라로 커집니다.
  scan,

  /// 방 코드를 직접 넣습니다.
  code;

  /// 위에 제목 줄이 있고 아래에 작은 입장 칸이 남는 모습인지입니다.
  bool get isList =>
      this == store || this == challenges || this == games || this == settings;

  /// 로비의 세 글자(상점·도전과제·게임) 가운데 몇 번째인지입니다.
  int get word => switch (this) {
    store => 0,
    challenges => 1,
    games => 2,
    _ => -1,
  };
}

/// 상점·도전과제에서 하는 일입니다.
@immutable
class PhoneHomeActions {
  const PhoneHomeActions({
    this.onBuyCharacter,
    this.onBuyGame,
    this.onClaim,
    this.onUseCharacter,
  });

  final Future<LobbyCollectionResult> Function(String characterId)?
  onBuyCharacter;
  final Future<LobbyCollectionResult> Function(LobbyGameView game)? onBuyGame;
  final Future<LobbyCollectionResult> Function(LobbyChallenge challenge)?
  onClaim;
  final ValueChanged<String>? onUseCharacter;
}

/// 한 화면 안에서 요소가 자리를 옮기며 바뀌는 휴대폰 로비입니다.
class PhoneHomeStage extends StatefulWidget {
  const PhoneHomeStage({
    super.key,
    required this.view,
    required this.onView,
    required this.nickname,
    required this.characterId,
    required this.characters,
    required this.collection,
    required this.games,
    this.actions = const PhoneHomeActions(),
    this.characterPrices = const <String, String>{},
    this.scanner,
    this.settings,
    this.codeLength = 5,
    this.enterStatus = PhoneEnterStatus.idle,
    this.enterError,
    this.enterCheckCode = false,
    this.onSubmitCode,
    this.onCodeChanged,
    this.onSaveCharacter,
  });

  final PhoneHomeView view;
  final ValueChanged<PhoneHomeView> onView;
  final String nickname;
  final String characterId;
  final List<RoomCharacter> characters;
  final LobbyCollection collection;

  /// 내 것이 먼저이고 아직 없는 것이 뒤입니다.
  final List<LobbyGameView> games;
  final PhoneHomeActions actions;
  final Map<String, String> characterPrices;

  /// 입장 칸이 커졌을 때의 카메라입니다. 없으면 그림을 보여 줍니다.
  final Widget? scanner;

  /// 설정의 내용입니다. 계정에 연결되는 것이라 바깥이 만들어 넘깁니다.
  final Widget? settings;
  final int codeLength;
  final PhoneEnterStatus enterStatus;
  final String? enterError;
  final bool enterCheckCode;
  final ValueChanged<String>? onSubmitCode;
  final VoidCallback? onCodeChanged;

  /// 이름과 캐릭터를 저장합니다. 저장하지 못했으면 보여 줄 까닭을 돌려줍니다.
  final Future<String?> Function(String nickname, String characterId)?
  onSaveCharacter;

  @override
  State<PhoneHomeStage> createState() => _PhoneHomeStageState();
}

class _PhoneHomeStageState extends State<PhoneHomeStage> {
  /// 캐릭터 고르기에서 아직 저장하지 않은 캐릭터입니다.
  String? _draft;
  int _cheer = 0;

  /// 설명을 펼친 게임과, 목록에서 그 표지가 있던 자리입니다.
  String? _detailId;
  Rect _detailFrom = Rect.zero;

  /// 시안에서 글자 크기와 자리를 정한 값입니다.
  static const double _word = 30;
  static const double _wordLine = 60;
  static const double _titleScale = 1.4;
  static const double _smallScale = .72;
  static const double _joinSize = 72;
  static const double _joinLine = 86;
  static const double _joinHome = .53;

  /// 첫 화면 맨 위 글자들의 크기입니다.
  static const double _wordHome = .8;

  @override
  void didUpdateWidget(PhoneHomeStage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.view == widget.view) return;
    _draft = null;
    _detailId = null;
  }

  LobbyGameView? get _detail {
    final id = _detailId;
    if (widget.view != PhoneHomeView.games || id == null) return null;
    for (final game in widget.games) {
      if (game.id == id) return game;
    }
    return null;
  }

  /// 방에 들어갔습니다. 입장 칸이 화면을 가득 채우고 방 화면으로 이어집니다.
  bool get _entered => widget.enterStatus == PhoneEnterStatus.success;

  void _go(PhoneHomeView view) {
    if (_entered || view == widget.view) return;
    widget.onView(view);
  }

  void _openDetail(LobbyGameView game, Rect cover) {
    final origin = mosiOriginOf(context)?.topLeft ?? Offset.zero;
    setState(() {
      _detailId = game.id;
      _detailFrom = cover.shift(-origin);
    });
  }

  Future<String?> _saveCharacter(String nickname) async {
    final id = _draft ?? widget.characterId;
    final error = await widget.onSaveCharacter?.call(nickname, id);
    if (!mounted || error != null) return error;
    setState(() => _cheer++);
    if (widget.view == PhoneHomeView.character) _go(PhoneHomeView.home);
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final stage = PhoneStage.of(context);
    final view = widget.view;
    final detail = _detail;
    final home = view == PhoneHomeView.home;
    final list = view.isList;
    return PopScope(
      canPop: home,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop || _entered) return;
        if (detail != null) {
          setState(() => _detailId = null);
        } else {
          _go(PhoneHomeView.home);
        }
      },
      child: Stack(
        children: <Widget>[
          const Positioned.fill(child: PhonePiecePattern()),
          if (list || view == PhoneHomeView.code)
            _content(stage, view, covered: detail != null),
          if (detail != null)
            Positioned.fill(
              child: PhoneGameDetail(
                key: ValueKey<String>('phone-game-detail-${detail.id}'),
                game: detail,
                from: _detailFrom,
                onBack: () => setState(() => _detailId = null),
                onBuy: widget.actions.onBuyGame,
              ),
            ),
          _listFade(stage, list && detail == null),
          _hero(stage, view),
          _name(stage, home),
          _enterBlock(stage, view, detail != null),
          _joinWord(stage, view, detail != null),
          ..._scanHelp(stage, view == PhoneHomeView.scan),
          ..._words(stage, view),
          _titleWord(
            stage,
            PhoneHomeText.settings,
            shown: view == PhoneHomeView.settings,
          ),
          _titleWord(
            stage,
            PhoneHomeText.roomCode,
            alone: true,
            shown: view == PhoneHomeView.code,
          ),
          _gear(stage, home),
          if (view == PhoneHomeView.character)
            Positioned.fill(
              child: PhoneCharacterPane(
                nickname: widget.nickname,
                characterId: _draft ?? widget.characterId,
                characters: widget.characters,
                onCharacter: (character) => setState(() {
                  _draft = character.id;
                  _cheer++;
                }),
                onDone: _saveCharacter,
              ),
            ),
          _close(stage, view),
          // 방에 들어가는 동안 짙은 칸이 나머지를 모두 덮습니다.
          if (_entered) _fill(stage, view),
        ],
      ),
    );
  }

  /// 로비에서 캐릭터가 서는 자리입니다. 낮은 화면에서는 작아지고, 높은 화면에서는
  /// 남는 높이의 가운데로 올라갑니다.
  Rect _homeHero(PhoneStage stage) {
    final height = 362 + stage.extra.clamp(-170.0, 0.0);
    final lift = stage.extra > 0 ? stage.extra / 2 : 0;
    return Rect.fromLTWH(
      (stage.width - 245) / 2 - 7,
      stage.bottom(604) - lift - height,
      245,
      height,
    );
  }

  /// 내 이름입니다. 캐릭터 머리 위 가운데에 작은 스티커처럼 놓입니다.
  Widget _name(PhoneStage stage, bool home) {
    return PhoneFly(
      shown: home,
      rect: Rect.fromLTWH(
        24,
        _homeHero(stage).top - 70 - (home ? 0 : 24),
        stage.width - 48,
        56,
      ),
      child: Align(
        child: MosiPressable(
          key: const ValueKey('phone-home-name'),
          onPressed: () => _go(PhoneHomeView.character),
          semanticLabel: '${widget.nickname}, ${PhoneLobbyText.editProf}',
          builder: (context, pressed) => FittedBox(
            fit: BoxFit.scaleDown,
            child: Padding(
              // 글자 둘레의 흰 테두리가 잘리지 않을 만큼 비워 둡니다.
              padding: EdgeInsets.symmetric(horizontal: stage.px(8)),
              child: _NameSticker(
                name: widget.nickname,
                style: _style(
                  stage,
                  34,
                  spacing: -1,
                  line: 56,
                  weight: FontWeight.w700,
                  color: PhoneLobbySpec.night,
                ),
                edge: stage.px(9),
                drop: stage.px(3),
              ),
            ),
          ),
        ),
      ),
    );
  }

  TextStyle _style(
    PhoneStage stage,
    double size, {
    double spacing = 0,
    double? line,
    Color? color,
    FontWeight weight = FontWeight.w900,
  }) => LobbyProtoStyle.text(
    stage.px(size),
    weight: weight,
    height: line == null ? null : line / size,
    letterSpacing: stage.px(spacing),
    color: color,
    locale: Localizations.maybeLocaleOf(context),
    // 줄 높이를 위아래로 똑같이 나눠야 글자가 정한 자리의 가운데에 옵니다.
  ).copyWith(leadingDistribution: TextLeadingDistribution.even);

  Widget _circle(PhoneStage stage, IconData icon, double size, double glyph) =>
      Container(
        width: stage.px(size),
        height: stage.px(size),
        decoration: BoxDecoration(
          color: LobbyProtoStyle.primaryA(.1),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, size: stage.px(glyph), color: LobbyProtoStyle.ink),
      );

  /// 내 캐릭터입니다. 로비와 캐릭터·방 코드 화면에만 나오고, 목록과 카메라에서는
  /// 아래로 물러나며 사라집니다.
  Widget _hero(PhoneStage stage, PhoneHomeView view) {
    final spare = stage.extra;
    final shown =
        view == PhoneHomeView.home ||
        view == PhoneHomeView.character ||
        view == PhoneHomeView.code;
    final rect = switch (view) {
      PhoneHomeView.home => _homeHero(stage),
      PhoneHomeView.character => Rect.fromLTWH(
        14,
        stage.top(158) + (spare > 0 ? spare / 2 : 0),
        282,
        416 + spare.clamp(-120.0, 0.0),
      ),
      // 안내 글 아래에서 시작해 화면 아래에 섭니다.
      PhoneHomeView.code => Rect.fromLTRB(
        (stage.width - 214) / 2,
        math.max(stage.bottom(446), stage.top(468)),
        (stage.width + 214) / 2,
        stage.bottom(762),
      ),
      _ => _homeHero(stage).translate(0, 90),
    };
    final id = _draft ?? widget.characterId;
    return PhoneFly(
      shown: shown,
      rect: rect,
      child: PhoneLiveFigure(
        key: const ValueKey('phone-home-character'),
        characterId: id,
        label: view == PhoneHomeView.home
            ? PhoneHomeText.character
            : roomCharacterById(id).localizedLabel,
        sway: view == PhoneHomeView.home || view == PhoneHomeView.character,
        cheer: _cheer,
        onTap: view == PhoneHomeView.home
            ? () => _go(PhoneHomeView.character)
            : null,
      ),
    );
  }

  /// 목록 끝이 입장 칸 뒤로 자연스럽게 사라지게 합니다.
  Widget _listFade(PhoneStage stage, bool shown) => Positioned(
    left: 0,
    right: 0,
    bottom: 0,
    height: stage.px(stage.fromBottom(150)),
    child: IgnorePointer(
      child: AnimatedOpacity(
        opacity: shown ? 1 : 0,
        duration: MosiMotion.of(context, PhoneLobbySpec.fade),
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              stops: const <double>[0, .5],
              colors: <Color>[
                LobbyProtoStyle.surfaceA(0),
                LobbyProtoStyle.surface,
              ],
            ),
          ),
        ),
      ),
    ),
  );

  Rect _blockRect(PhoneStage stage, PhoneHomeView view, bool detail) {
    final width = stage.width - 32;
    if (detail) return Rect.fromLTWH(16, stage.height + 40, width, 64);
    return switch (view) {
      PhoneHomeView.home => Rect.fromLTWH(16, stage.bottom(728), width, 80),
      PhoneHomeView.scan => Rect.fromLTRB(
        16,
        stage.top(124),
        16 + width,
        stage.bottom(654),
      ),
      _ when view.isList => Rect.fromLTWH(16, stage.bottom(764), width, 64),
      _ => Rect.fromLTWH(16, stage.height + 40, width, 80),
    };
  }

  /// 보라색 입장 칸입니다. 누르면 위로 커지며 카메라가 됩니다.
  Widget _enterBlock(PhoneStage stage, PhoneHomeView view, bool detail) {
    final m = stage.m;
    final rect = _blockRect(stage, view, detail);
    final scan = view == PhoneHomeView.scan;
    final low = view.isList || detail;
    final full = _blockRect(stage, PhoneHomeView.scan, false);
    return AnimatedPositioned(
      key: const ValueKey('phone-home-enter'),
      duration: MosiMotion.of(context, PhoneLobbySpec.fly),
      curve: PhoneLobbySpec.curve,
      left: m.px(rect.left),
      top: m.px(rect.top),
      width: m.px(rect.width),
      height: m.px(rect.height),
      child: AnimatedContainer(
        duration: MosiMotion.of(context, PhoneLobbySpec.fly),
        curve: PhoneLobbySpec.curve,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: scan ? LobbyProtoStyle.darkSurface : LobbyProtoStyle.primary,
          borderRadius: BorderRadius.circular(
            m.px(
              scan
                  ? 40
                  : low
                  ? 32
                  : 30,
            ),
          ),
        ),
        child: scan
            ? OverflowBox(
                alignment: Alignment.bottomCenter,
                minWidth: m.px(full.width),
                maxWidth: m.px(full.width),
                minHeight: m.px(full.height),
                maxHeight: m.px(full.height),
                child: _camera(stage),
              )
            : MosiPressable(
                onPressed: () => _go(PhoneHomeView.scan),
                semanticLabel: PhoneHomeText.join,
                haptic: true,
                builder: (context, pressed) => Padding(
                  padding: EdgeInsets.only(right: m.px(low ? 34 : 30)),
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: AnimatedScale(
                      scale: low ? .5 : .56,
                      alignment: Alignment.centerRight,
                      duration: MosiMotion.of(context, PhoneLobbySpec.fly),
                      curve: PhoneLobbySpec.curve,
                      child: const PhoneScanMark(size: 62),
                    ),
                  ),
                ),
              ),
      ),
    );
  }

  Widget _camera(PhoneStage stage) => Semantics(
    container: true,
    // 안내와 버튼이 카메라 이름에 섞이지 않고 따로 읽히게 합니다.
    explicitChildNodes: true,
    label: PhoneLobbyText.aScan,
    child: Stack(
      fit: StackFit.expand,
      children: <Widget>[
        widget.scanner ?? const PhoneScannerArt(),
        Positioned(
          left: stage.px(20),
          right: stage.px(20),
          top: stage.px(38),
          child: IgnorePointer(
            child: MosiText(
              PhoneHomeText.scanHere,
              textAlign: TextAlign.center,
              style: _style(
                stage,
                23,
                spacing: -.6,
                line: 32,
                color: LobbyProtoStyle.surface,
              ),
            ),
          ),
        ),
      ],
    ),
  );

  /// '입장' 글자입니다. 칸과 따로 움직여 카메라에서는 위쪽 제목이 됩니다.
  Widget _joinWord(PhoneStage stage, PhoneHomeView view, bool detail) {
    final scan = view == PhoneHomeView.scan;
    final (Offset offset, double scale) = switch (view) {
      _ when detail => (Offset(46, stage.height + 60), .375),
      PhoneHomeView.home => (Offset(44, stage.bottom(745)), _joinHome),
      PhoneHomeView.scan => () {
        // 옆의 작은 글자들과 함께 한 줄에 들어오는 크기입니다.
        final size =
            _word /
            _joinSize *
            _titleScale *
            _headFit(
              stage,
              _width(stage, PhoneHomeText.join),
              _totalWidth(stage),
              0,
            );
        return (Offset(20, stage.top(88) - _joinLine / 2 * size), size);
      }(),
      _ when view.isList => (Offset(46, stage.bottom(780)), .375),
      _ => (Offset(44, stage.height + 60), _joinHome),
    };
    return PhoneFlyWord(
      offset: offset,
      scale: scale,
      child: IgnorePointer(
        child: ExcludeSemantics(
          excluding: !scan,
          child: AnimatedDefaultTextStyle(
            duration: MosiMotion.of(context, PhoneLobbySpec.fade),
            style: _style(
              stage,
              _joinSize,
              spacing: -3.6,
              line: _joinLine,
              color: scan ? LobbyProtoStyle.ink : LobbyProtoStyle.surface,
            ),
            child: MosiText(PhoneHomeText.join, maxLines: 1, softWrap: false),
          ),
        ),
      ),
    );
  }

  List<Widget> _scanHelp(PhoneStage stage, bool scan) {
    final m = stage.m;
    final error = scan ? widget.enterError : null;
    final away = scan ? 0 : 120;
    return <Widget>[
      PhoneFly(
        shown: scan,
        rect: Rect.fromLTWH(
          24,
          stage.bottom(672) + away,
          stage.width - 124,
          80,
        ),
        child: Align(
          alignment: Alignment.centerLeft,
          child: Semantics(
            liveRegion: error != null,
            child: MosiShake(
              trigger: error,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: SizedBox(
                  width: m.px(stage.width - 124),
                  child: MosiText(
                    error ?? PhoneHomeText.scanHelp,
                    style: LobbyProtoStyle.text(
                      m.px(17),
                      weight: error == null ? FontWeight.w500 : FontWeight.w700,
                      color: error == null
                          ? LobbyProtoStyle.ink
                          : LobbyProtoStyle.fresh,
                      height: 1.55,
                      locale: Localizations.maybeLocaleOf(context),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      PhoneFly(
        shown: scan,
        rect: Rect.fromLTWH(16, stage.bottom(764) + away, stage.width - 32, 64),
        child: PhonePill(
          key: const ValueKey('phone-home-code'),
          label: PhoneHomeText.byCode,
          icon: Icons.keyboard_alt_outlined,
          onPressed: () => _go(PhoneHomeView.code),
          height: 64,
          fontSize: PhoneLobbySpec.buttonTextLarge,
          background: PhoneLobbySpec.card,
          foreground: LobbyProtoStyle.ink,
        ),
      ),
    ];
  }

  /// 상점·도전과제·게임의 글자 모양입니다.
  TextStyle _wordStyle(PhoneStage stage) => _style(
    stage,
    _word,
    spacing: -1.2,
    line: _wordLine,
    weight: FontWeight.w700,
  );

  double _width(PhoneStage stage, String label) {
    final painter = TextPainter(
      text: TextSpan(text: label, style: _wordStyle(stage)),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();
    final width = painter.width / stage.m.scale;
    painter.dispose();
    return width;
  }

  List<String> get _labels => <String>[
    PhoneStoreText.title,
    LobbyChallengeText.title,
    PhoneHomeText.games,
  ];

  /// 상점·도전과제·게임 세 글자의 너비를 더한 값입니다.
  double _totalWidth(PhoneStage stage) =>
      _labels.fold<double>(0, (sum, label) => sum + _width(stage, label));

  /// 위쪽 줄(제목, 나머지 글자들, 닫기 단추)이 한 줄에 들어오게 줄이는 비율입니다.
  double _headFit(PhoneStage stage, double title, double total, double active) {
    final count = active > 0 ? 2 : 3;
    final need =
        title * _titleScale +
        20 +
        (total - active) * _smallScale +
        15 * (count - 1);
    return ((stage.width - 20 - 74) / need).clamp(.4, 1.0);
  }

  /// 상점·도전과제·게임입니다. 고른 것은 위로 올라가 제목이 되고, 나머지는 그
  /// 옆에 작고 옅게 남습니다.
  List<Widget> _words(PhoneStage stage, PhoneHomeView view) {
    final labels = _labels;
    final widths = <double>[for (final label in labels) _width(stage, label)];
    final total = _totalWidth(stage);
    final home = view == PhoneHomeView.home;
    final active = view.word;
    final top = view.isList || view == PhoneHomeView.scan;

    // 긴 언어에서는 첫 화면의 세 글자가 설정 단추 앞까지 들어오게 줄입니다.
    final room = stage.width - 24 - 84;
    final homeScale = (room / (total + 52)).clamp(.5, _wordHome);
    final gap = ((room - total * homeScale) / 2).clamp(0.0, 25.0);

    final title = switch (view) {
      PhoneHomeView.settings => _width(stage, PhoneHomeText.settings),
      PhoneHomeView.scan => _width(stage, PhoneHomeText.join),
      _ when active >= 0 => widths[active],
      _ => 0.0,
    };
    final fit = _headFit(stage, title, total, active >= 0 ? widths[active] : 0);

    // 첫 화면에서는 상점, 게임, 도전과제 순서로 놓입니다.
    final homeX = <double>[24, 0, 24 + widths[0] * homeScale + gap];
    homeX[1] = homeX[2] + widths[2] * homeScale + gap;
    var smallX = 20 + (title * _titleScale + 20) * fit;
    final words = <Widget>[];
    for (final i in const <int>[0, 2, 1]) {
      final Offset offset;
      final double scale, opacity;
      if (top && i == active) {
        scale = _titleScale * fit;
        offset = Offset(20, stage.top(88) - _wordLine / 2 * scale);
        opacity = 1;
      } else if (top) {
        scale = _smallScale * fit;
        offset = Offset(smallX, stage.top(91) - _wordLine / 2 * scale);
        opacity = .5;
        smallX += widths[i] * scale + 15 * fit;
      } else {
        scale = homeScale;
        offset = Offset(
          homeX[i],
          stage.head(52) - _wordLine / 2 * scale - (home ? 0 : 110),
        );
        opacity = home ? 1 : 0;
      }
      words.add(
        PhoneFlyWord(
          key: ValueKey<String>('phone-home-word-$i'),
          offset: offset,
          scale: scale,
          opacity: opacity,
          child: Semantics(
            selected: i == active,
            child: MosiPressable(
              onPressed: () => _go(
                const <PhoneHomeView>[
                  PhoneHomeView.store,
                  PhoneHomeView.challenges,
                  PhoneHomeView.games,
                ][i],
              ),
              semanticLabel: i == 1 && widget.collection.hasReady
                  ? '${labels[i]}, ${LobbyChallengeText.ready}'
                  : labels[i],
              haptic: true,
              builder: (context, pressed) => Stack(
                clipBehavior: Clip.none,
                children: <Widget>[
                  MosiText(
                    labels[i],
                    maxLines: 1,
                    softWrap: false,
                    style: _wordStyle(stage),
                  ),
                  // 도전과제를 보고 있을 때는 알릴 필요가 없습니다.
                  if (i == 1 && i != active && widget.collection.hasReady)
                    Positioned(
                      right: -stage.px(20),
                      top: stage.px(4),
                      child: Container(
                        key: const ValueKey('phone-home-challenge-dot'),
                        width: stage.px(20),
                        height: stage.px(20),
                        decoration: BoxDecoration(
                          color: LobbyProtoStyle.fresh,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: LobbyProtoStyle.surface,
                            width: stage.px(2.5),
                          ),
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
    return words;
  }

  /// 로비의 세 글자에 없는 제목입니다(설정·방 코드). 설정은 톱니에서, 방 코드는
  /// 오른쪽 아래에서 날아옵니다.
  Widget _titleWord(
    PhoneStage stage,
    String label, {
    required bool shown,
    bool alone = false,
  }) {
    // 설정은 옆에 나머지 글자들이 함께 놓이고, 방 코드는 혼자입니다.
    final total = alone ? 0.0 : _totalWidth(stage);
    final scale = _headFit(stage, _width(stage, label), total, 0);
    final size = _titleScale * (shown ? scale : .3);
    return PhoneFlyWord(
      offset: shown
          ? Offset(20, stage.top(88) - _wordLine / 2 * size)
          : Offset(
              stage.width - 60,
              alone ? stage.bottom(770) : stage.head(30),
            ),
      scale: size,
      opacity: shown ? 1 : 0,
      child: Semantics(
        header: true,
        child: MosiText(
          label,
          maxLines: 1,
          softWrap: false,
          style: _style(stage, _word, spacing: -1.2, line: _wordLine),
        ),
      ),
    );
  }

  Widget _gear(PhoneStage stage, bool home) => PhoneFly(
    shown: home,
    rect: Rect.fromLTWH(stage.width - 66, stage.head(26), 52, 52),
    child: MosiPressable(
      key: const ValueKey('phone-home-settings'),
      onPressed: () => _go(PhoneHomeView.settings),
      semanticLabel: PhoneHomeText.settings,
      haptic: true,
      builder: (context, pressed) =>
          _circle(stage, Icons.settings_outlined, 52, 26),
    ),
  );

  Widget _close(PhoneStage stage, PhoneHomeView view) => PhoneFly(
    shown: view != PhoneHomeView.home,
    rect: Rect.fromLTWH(stage.width - 62, stage.top(58), 48, 48),
    child: MosiPressable(
      key: const ValueKey('phone-home-close'),
      onPressed: () => _go(PhoneHomeView.home),
      semanticLabel: PhoneHomeText.back,
      haptic: true,
      builder: (context, pressed) =>
          _circle(stage, Icons.close_rounded, 48, 24),
    ),
  );

  Widget _content(
    PhoneStage stage,
    PhoneHomeView view, {
    required bool covered,
  }) {
    final m = stage.m;
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    final Widget body = switch (view) {
      PhoneHomeView.store => PhoneStorePane(
        collection: widget.collection,
        characterId: widget.characterId,
        prices: widget.characterPrices,
        onBuy: widget.actions.onBuyCharacter,
        onUse: widget.actions.onUseCharacter,
      ),
      PhoneHomeView.challenges => PhoneChallengePane(
        collection: widget.collection,
        onClaim: widget.actions.onClaim,
      ),
      PhoneHomeView.games => PhoneGamesPane(
        games: widget.games,
        onOpen: _openDetail,
      ),
      PhoneHomeView.settings => widget.settings ?? const SizedBox.shrink(),
      _ => PhoneCodePane(
        length: widget.codeLength,
        status: widget.enterStatus,
        errorMessage: widget.enterError,
        checkCode: widget.enterCheckCode,
        onSubmit: (code) => widget.onSubmitCode?.call(code),
        onChanged: () => widget.onCodeChanged?.call(),
      ),
    };
    return Positioned(
      left: 0,
      right: 0,
      top: m.px(stage.top(130)),
      // 키보드가 가린 곳에는 내용을 두지 않아 적는 칸이 늘 보입니다.
      bottom: keyboard,
      child: PhoneShown(
        shown: !covered,
        child: SingleChildScrollView(
          key: ValueKey<PhoneHomeView>(view),
          padding: EdgeInsets.fromLTRB(
            m.px(PhoneLobbySpec.side),
            m.px(12),
            m.px(PhoneLobbySpec.side),
            keyboard > 0 ? m.px(16) : m.px(stage.fromBottom(190)),
          ),
          child: body,
        ),
      ),
    );
  }

  /// 입장 칸이 지금 자리에서 화면 전체로 커집니다.
  Widget _fill(PhoneStage stage, PhoneHomeView view) {
    final m = stage.m;
    final from = _blockRect(stage, view, false);
    final begin = Rect.fromLTWH(
      m.px(from.left),
      m.px(from.top),
      m.px(from.width),
      m.px(from.height),
    );
    return TweenAnimationBuilder<double>(
      key: const ValueKey('phone-home-entered'),
      tween: Tween<double>(begin: 0, end: 1),
      duration: MosiMotion.of(context, PhoneLobbySpec.fly),
      curve: PhoneLobbySpec.curve,
      builder: (context, t, _) => Positioned.fromRect(
        rect: Rect.lerp(begin, Offset.zero & m.size, t)!,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: Color.lerp(
              view == PhoneHomeView.scan
                  ? LobbyProtoStyle.darkSurface
                  : LobbyProtoStyle.primary,
              PhoneLobbySpec.night,
              t,
            ),
            borderRadius: BorderRadius.circular(m.px(40 * (1 - t))),
          ),
        ),
      ),
    );
  }
}

/// 글자 둘레가 두껍게 희고 아래에 옅은 그림자가 지는 이름 스티커입니다.
class _NameSticker extends StatelessWidget {
  const _NameSticker({
    required this.name,
    required this.style,
    required this.edge,
    required this.drop,
  });

  final String name;
  final TextStyle style;

  /// 흰 테두리의 굵기와 그림자가 내려온 길이입니다.
  final double edge;
  final double drop;

  @override
  Widget build(BuildContext context) {
    Widget line(TextStyle style) =>
        MosiText(name, maxLines: 1, softWrap: false, style: style);
    Widget outline(Color color) => ExcludeSemantics(
      child: line(
        style.copyWith(
          foreground: Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = edge
            ..strokeJoin = StrokeJoin.round
            ..color = color,
        ),
      ),
    );
    return Stack(
      clipBehavior: Clip.none,
      children: <Widget>[
        Transform.translate(
          offset: Offset(0, drop),
          child: outline(
            Color.alphaBlend(
              LobbyProtoStyle.primaryA(.3),
              LobbyProtoStyle.surface,
            ),
          ),
        ),
        outline(LobbyProtoStyle.surface),
        line(style),
      ],
    );
  }
}
