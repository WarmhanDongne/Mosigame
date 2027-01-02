// [show_stage.dart] 는 파이널콜 태블릿의 새 무대를 그리는 파일이다.
//
// - [Package] : 파이널콜
// - [Widget] : 무대 바닥, 전구 회전판, 자리마다 캐릭터·카드·하트 풍선, 차례 화살표,
//              CALL!, 카드 공개, 시작 연출, 승리 장면
//
// 규칙과 서버 명령은 모르고 [FinalCallShowModel]만 그립니다. 언제 무엇을 보여줄지는
// tablet_board.dart의 단계가 정합니다.
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:game_final_call/game_theme.dart';
import 'package:game_final_call/shared/models/game_models.dart';
import 'package:game_final_call/tablet/show/show_tokens.dart';
import 'package:game_kit/mosi_ui/mosi_focusable.dart';
import 'package:game_kit/characters/character_mood.dart';
import 'package:game_kit/characters/character_top_art.dart';
import 'package:game_kit/localization/game_locale.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:game_kit/mosi_ui/mosi_text.dart';
import 'package:game_kit/phone/widgets/show_header.dart';
import 'package:game_kit/player_layouts/models/player_layout.dart';
import 'package:game_kit/tablet/settled_picture.dart';

/// 자리 하나에 보여 줄 내용입니다.
@immutable
class FinalCallShowSeat {
  const FinalCallShowSeat({
    required this.player,
    this.cards = const [],
    this.flips = const [],
    this.open = 0,
    this.score,
    this.shine = false,
    this.lost = false,
    this.lives,
    this.popping = 0,
    this.called = false,
  });

  final FinalCallPlayer player;

  /// 공개 중인 카드입니다. 비어 있으면 뒷면 네 장을 놓습니다.
  final List<FinalCallCard> cards;

  /// 카드마다 뒤집힌 정도(0 뒷면~1 앞면)입니다.
  final List<double> flips;

  /// 손패가 가운데 쪽으로 커지며 펼쳐진 정도입니다.
  final double open;
  final int? score;

  /// 점수 없이도 점수가 된 카드를 빛낼지입니다(포카드).
  final bool shine;
  final bool lost;

  /// 남은 하트입니다. null이면 [player]의 값입니다.
  final int? lives;

  /// 하트가 터지는 진행도입니다. 0이면 터지지 않습니다.
  final double popping;
  final bool called;

  bool get out => player.status != 'alive';
}

@immutable
class FinalCallShowModel {
  const FinalCallShowModel({
    required this.seats,
    required this.round,
    this.seatCount,
    this.mode = SeatLayoutMode.sides,
    this.turnUid,
    this.callerUid,
    this.deckCount = 0,
    this.publicCard,
    this.pendingUid,
    this.pendingSource,
    this.discard,
    this.dealing,
    this.introMs,
    this.banner = '',
    this.bannerTone = FinalCallBannerTone.plain,
    this.shout,
    this.winners,
    this.winText = '',
  });

  final List<FinalCallShowSeat> seats;
  final int round;
  final int? seatCount;
  final SeatLayoutMode mode;
  final String? turnUid;
  final String? callerUid;
  final int deckCount;
  final FinalCallCard? publicCard;
  final String? pendingUid;
  final String? pendingSource;

  /// 방금 버린 카드입니다. 새 [FinalCallDiscardEvent.version]이 오면 날아갑니다.
  final FinalCallDiscardEvent? discard;

  /// 카드 나누는 진행도입니다. null이면 이미 나눴습니다.
  final double? dealing;

  /// 시작 연출의 지난 시간입니다.
  final int? introMs;
  final String banner;
  final FinalCallBannerTone bannerTone;

  /// CALL! 같은 큰 글자입니다. 값이 바뀌는 순간 한 번 튀어나옵니다.
  final String? shout;

  /// 승리 팀입니다. null이면 게임 중이고, 비어 있으면 무승부입니다.
  final List<FinalCallPlayer>? winners;
  final String winText;

  int get count => seatCount ?? seats.length;
}

enum FinalCallBannerTone { plain, last, alarm }

/// 자리의 위치와 방향입니다. [out]은 가운데에서 바깥을 향합니다.
@immutable
class FinalCallShowPlace {
  const FinalCallShowPlace(this.at, this.out, {this.even = false});
  final Offset at;
  final Offset out;

  /// 가운데 원 둘레에 같은 간격으로 앉은 자리입니다(다섯 명부터). 모든 자리가 같은
  /// 크기이고, 풍선은 앉은 사람의 오른쪽, 점수는 왼쪽에 뜹니다.
  final bool even;

  /// 앉은 사람이 보는 오른쪽입니다.
  Offset get right => Offset(out.dy, -out.dx);

  /// 앉은 사람이 똑바로 읽는 각도입니다.
  double get turn => math.atan2(-out.dx, out.dy);

  /// 맞은편 사람들이 똑바로 읽는 각도입니다. 이름·점수·풍선에 씁니다.
  double get facing => turn + math.pi;

  /// 위아래에 앉은 자리, 왼쪽·오른쪽 자리, 모서리 자리입니다. 화면 높이가 좁은
  /// 쪽일수록 캐릭터와 풍선을 작게, 가깝게 둡니다.
  bool get sideways => even || out.dy.abs() > .9;
  bool get _flank => !even && out.dx.abs() > .9;
  double get bodyScale =>
      (even
          ? .8
          : sideways
          ? .72
          : _flank
          ? .82
          : .84) /
      .94;

  /// 크게 펼친 카드의 배율입니다. 이웃한 자리의 카드와 닿는 곳에서는 줄입니다.
  double get openShrink =>
      even || !sideways && !_flank ? FinalCallShowSpec.openTight : 1;
  double get balloonReach => sideways
      ? 1.95
      : _flank
      ? 2.1
      : 2.42;
  double get balloonScale => sideways ? .66 : .8;

  /// 풍선이 떠 있는 방향입니다. 위아래 자리는 머리 옆, 모서리 자리는 화면 옆쪽으로
  /// 기울인 바깥, 양옆 자리는 바깥입니다.
  Offset get _lift {
    if (_flank) return out;
    final by = sideways
        ? FinalCallShowSpec.balloonSide
        : FinalCallShowSpec.balloonCorner * (out.dx * out.dy).sign;
    return out * math.cos(by) + right * math.sin(by);
  }

  /// 풍선 방향으로 [far], 그 옆으로 [side]만큼 떨어진 곳입니다.
  Offset balloon(double far, double side) {
    final lift = _lift;
    return at +
        (lift * far + Offset(lift.dy, -lift.dx) * side) *
            FinalCallShowSpec.unit;
  }

  Offset plus(double toOut, double toRight) =>
      at + (out * toOut + right * toRight) * FinalCallShowSpec.unit;
}

class FinalCallShowLayout {
  FinalCallShowLayout(Size size, this.count, this.mode)
    : width = math.max(
        size.width / size.height * FinalCallShowSpec.height,
        FinalCallShowSpec.minWidth,
      ),
      height = math.max(
        FinalCallShowSpec.height,
        FinalCallShowSpec.minWidth * size.height / size.width,
      );

  final double width;
  final double height;
  final int count;
  final SeatLayoutMode mode;

  static const _u = FinalCallShowSpec.unit;
  Offset get center => Offset(width / 2, height / 2);
  double get _wide => (width / FinalCallShowSpec.width).clamp(.8, 1.25);

  /// 여섯 명이면 자리끼리 겹치지 않게 줄입니다.
  double get seatScale => count > 4 ? .8 : 1;

  FinalCallShowPlace place(Offset normalized) {
    final v = (normalized - const Offset(.5, .5)) / .34;
    if (count > 4) {
      // 여섯 명은 60°씩 정확히 나눕니다. 자리 배치 화면의 좌표는 순서와 방향만 씁니다.
      const step = math.pi / 6;
      final angle = count == 6
          ? (v.direction / step).round() * step
          : v.direction;
      final out = Offset.fromDirection(angle);
      return FinalCallShowPlace(
        center + out * (FinalCallShowSpec.ringEven * _u),
        out,
        even: true,
      );
    }
    final corner = v.dx.abs() > .6 && v.dy.abs() > .6;
    if (corner) {
      return FinalCallShowPlace(
        center +
            Offset(
              v.dx.sign * FinalCallShowSpec.cornerX * _wide * _u,
              v.dy.sign * FinalCallShowSpec.cornerY * _u,
            ),
        Offset(v.dx.sign, v.dy.sign) * math.sqrt1_2,
      );
    }
    if (v.dx.abs() > v.dy.abs() + 1e-6) {
      return FinalCallShowPlace(
        center +
            Offset(
              v.dx.sign * FinalCallShowSpec.ringX * _wide * _u,
              v.dy * 3.0 * _u,
            ),
        Offset(v.dx.sign, 0),
      );
    }
    return FinalCallShowPlace(
      center +
          Offset(
            v.dx * 6.4 * _wide * _u,
            v.dy.sign * FinalCallShowSpec.ringY * _u,
          ),
      Offset(0, v.dy.sign),
    );
  }
}

class FinalCallShowStage extends StatefulWidget {
  const FinalCallShowStage({
    super.key,
    required this.model,
    required this.seatCenters,
    this.onHome,
    this.onRestart,
  });

  final FinalCallShowModel model;

  /// 좌석 번호별 정규화 좌표입니다(자리 배치 화면과 같은 값).
  final List<Offset> seatCenters;
  final VoidCallback? onHome;
  final VoidCallback? onRestart;

  @override
  State<FinalCallShowStage> createState() => _FinalCallShowStageState();
}

/// 값이 바뀐 순간과 바뀌기 전 값을 기억합니다. 전환 애니메이션에 씁니다.
class _Change<T> {
  _Change(this.value);
  T value;
  T? before;
  double at = -99;
}

class _FinalCallShowStageState extends State<FinalCallShowStage>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(
    (elapsed) => _clock.value = elapsed.inMicroseconds / 1e6,
  );
  final _clock = ValueNotifier<double>(0);
  late final _repaint = Listenable.merge([_clock, CharacterTopArt.instance]);

  /// 바닥과 회전판, 자리마다 놓인 카드는 가만히 있는 동안 그림으로 남깁니다.
  final _boardPicture = SettledPicture();
  final _hands = <String, SettledPicture>{};

  /// 앱을 나갔다 오면 화면에 남겨 둔 그림이 사라질 수 있어 새로 만듭니다.
  late final AppLifecycleListener _lifecycle;
  late final _turn = _Change<String?>(null);
  late final _shout = _Change<String?>(null);
  late final _pending = _Change<String?>(null);
  late final _discard = _Change<int?>(widget.model.discard?.version);
  final _moods = CharacterMoods();

  /// 자리마다 탈락한 시각(초)입니다. 그때부터 옆으로 쓰러집니다.
  final _outAt = <String, double>{};
  final _hurt = <String>{};
  double _winAt = -99;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _forgetPictures);
    CharacterTopArt.instance.preload([
      for (final s in widget.model.seats) s.player.characterId,
    ]);
    _ticker.start();
    _sync(first: true);
  }

  @override
  void didUpdateWidget(FinalCallShowStage oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  void _put<T>(_Change<T> slot, T next) {
    if (slot.value == next) return;
    slot
      ..before = slot.value
      ..value = next
      ..at = _clock.value;
  }

  void _sync({bool first = false}) {
    final m = widget.model;
    _put(_turn, m.turnUid);
    _put(_shout, m.shout);
    _put(_pending, m.pendingUid);
    _put(_discard, m.discard?.version);
    if (m.winners != null && _winAt < 0) _winAt = _clock.value;
    if (m.winners == null) _winAt = -99;
    _feel(first: first);
  }

  /// 차례·CALL·하트를 잃은 순간에 맞춰 표정을 정합니다.
  void _feel({required bool first}) {
    final m = widget.model;
    final now = _clock.value;
    final keys = [for (final s in m.seats) s.player.uid];
    for (final s in m.seats) {
      final uid = s.player.uid;
      if (s.out) {
        _outAt.putIfAbsent(uid, () => first ? -99 : now);
      } else {
        _outAt.remove(uid);
      }
      if (s.popping <= 0) {
        _hurt.remove(uid);
      } else if (_hurt.add(uid)) {
        _moods.react(uid, CharacterMood.cry, now, seconds: 2.8);
        for (final other in m.seats) {
          if (other.player.team == s.player.team) continue;
          _moods.react(
            other.player.uid,
            CharacterMood.tease,
            now,
            seconds: 2.4,
          );
        }
      }
    }
    if (first) return;
    final turn = _turn.value;
    if (_turn.at == now && turn != null) {
      _moods.react(turn, CharacterMood.think, now, seconds: 2.6);
    }
    final caller = m.callerUid;
    if (_shout.at == now && _shout.value != null) {
      _moods.reactAll(keys, CharacterMood.wow, now, seconds: 2.2);
      if (caller != null) {
        _moods.react(caller, CharacterMood.star, now, seconds: 2.4);
      }
    }
    final thrower = m.discard?.playerUid;
    if (_discard.at == now && thrower != null) {
      _moods.react(
        thrower,
        (m.discard!.version).isEven ? CharacterMood.smug : CharacterMood.happy,
        now,
        seconds: 1.8,
      );
    }
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _ticker.dispose();
    _clock.dispose();
    _forgetPictures();
    super.dispose();
  }

  void _forgetPictures() {
    _boardPicture.clear();
    for (final hand in _hands.values) {
      hand.clear();
    }
  }

  Offset _center(FinalCallPlayer player) {
    final list = widget.seatCenters;
    return list.isEmpty
        ? const Offset(.5, .84)
        : list[player.seatIndex.clamp(0, list.length - 1)];
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final m = widget.model;
      final layout = FinalCallShowLayout(constraints.biggest, m.count, m.mode);
      final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
      final density = MediaQuery.maybeDevicePixelRatioOf(context) ?? 1;
      final places = {
        for (final s in m.seats) s.player.uid: layout.place(_center(s.player)),
      };
      final playing = m.introMs == null && m.winners == null;
      return ClipRect(
        child: FittedBox(
          child: SizedBox(
            width: layout.width,
            height: layout.height,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                // 매 프레임 바뀌는 무대와 가만히 있는 이름표·글자를 나눕니다.
                Positioned.fill(
                  child: RepaintBoundary(
                    child: CustomPaint(
                      painter: _ShowPainter(
                        m,
                        layout,
                        places,
                        this,
                        _repaint,
                        still,
                        constraints.maxHeight / layout.height * density,
                      ),
                    ),
                  ),
                ),
                if (playing) ...[
                  for (final s in m.seats)
                    _SeatTag(
                      key: ValueKey('tag-${s.player.uid}'),
                      seat: s,
                      place: places[s.player.uid]!,
                      scale: layout.seatScale,
                      turn: m.turnUid == s.player.uid,
                    ),
                  ..._hud(m, places),
                  _turnFace(m, layout, places),
                  _shoutText(m),
                ],
                if (m.winners != null) ..._win(m),
              ],
            ),
          ),
        ),
      );
    },
  );

  List<Widget> _hud(
    FinalCallShowModel m,
    Map<String, FinalCallShowPlace> places,
  ) {
    // 위쪽 가운데에 자리가 있으면 왼쪽 위 빈 곳에 모읍니다. 오른쪽 위는 버튼 자리입니다.
    final free = places.values.every(
      (p) => !p.even && (p.at.dx - _midX(places)).abs() > 120 || p.out.dy >= 0,
    );
    final (Color back, Color fore) = switch (m.bannerTone) {
      FinalCallBannerTone.plain => (Colors.white, FinalCallColors.ink),
      FinalCallBannerTone.last => (FinalCallColors.yellow, FinalCallColors.ink),
      FinalCallBannerTone.alarm => (FinalCallShowColors.buzzer, Colors.white),
    };
    return [
      Positioned(
        left: free ? 0 : 26,
        right: free ? 0 : null,
        top: free ? 18 : 22,
        child: Center(
          child: FinalCallShowTag(
            text: GameLocale.select(
              ko: '${m.round}라운드',
              en: 'Round ${m.round}',
              zhHans: '第${m.round}轮',
              zhHant: '第${m.round}輪',
            ),
            size: 24,
          ),
        ),
      ),
      if (m.banner.isNotEmpty)
        Positioned(
          left: free ? 0 : 26,
          right: free ? 0 : null,
          top: free ? 78 : 84,
          width: free ? null : FinalCallShowSpec.bannerSide,
          child: Align(
            alignment: free ? Alignment.center : Alignment.topLeft,
            child: FinalCallShowTag(
              text: m.banner,
              size: free ? 27 : 22,
              back: back,
              fore: fore,
              maxLines: free ? 1 : 4,
            ),
          ),
        ),
    ];
  }

  double _midX(Map<String, FinalCallShowPlace> places) {
    if (places.isEmpty) return 0;
    final xs = [for (final p in places.values) p.at.dx];
    return (xs.reduce(math.min) + xs.reduce(math.max)) / 2;
  }

  /// 차례가 넘어가면 얼굴이 가운데에 떴다가 그 자리로 날아갑니다.
  Widget _turnFace(
    FinalCallShowModel m,
    FinalCallShowLayout layout,
    Map<String, FinalCallShowPlace> places,
  ) => ValueListenableBuilder<double>(
    valueListenable: _clock,
    builder: (_, now, _) {
      final p = (now - _turn.at) * 1000 / FinalCallShowTiming.faceMs;
      final place = places[_turn.value];
      if (place == null || p < 0 || p >= 1) return const SizedBox.shrink();
      final player = m.seats
          .firstWhere((s) => s.player.uid == _turn.value)
          .player;
      final pop = Curves.easeOutBack.transform((p / .28).clamp(0.0, 1.0));
      final go = Curves.easeInCubic.transform(((p - .6) / .4).clamp(0.0, 1.0));
      final at = Offset.lerp(layout.center, place.at, go)!;
      return Positioned(
        left: at.dx - 100,
        top: at.dy - 100,
        child: IgnorePointer(
          child: Opacity(
            opacity: (1 - go).clamp(0.0, 1.0),
            child: Transform.scale(
              scale: pop * (1 - .7 * go),
              child: Transform.rotate(
                angle: place.turn,
                child: DecoratedBox(
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(color: FinalCallColors.ink, spreadRadius: 5),
                    ],
                  ),
                  child: ShowPhoneFace(
                    characterId: player.characterId,
                    size: 200,
                    ringWidth: 10,
                    ring: FinalCallShowColors.team(player.team),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    },
  );

  Widget _shoutText(FinalCallShowModel m) => ValueListenableBuilder<double>(
    valueListenable: _clock,
    builder: (_, now, _) {
      final text = _shout.value;
      final p = (now - _shout.at) * 1000 / FinalCallShowTiming.callMs;
      if (text == null || p < 0 || p >= 1) return const SizedBox.shrink();
      final slam = Curves.easeOutBack.transform((p / .2).clamp(0.0, 1.0));
      final gone = ((p - .82) / .18).clamp(0.0, 1.0);
      return Positioned.fill(
        child: IgnorePointer(
          child: Center(
            child: Opacity(
              opacity: math.min(1, p * 12) * (1 - gone),
              child: Transform.rotate(
                angle: -.1 + math.sin(p * 40) * .02 * (1 - p),
                child: Transform.scale(
                  scale: (2.4 - 1.4 * slam) * (1 + gone * .3),
                  child: FinalCallShowOutlined(
                    text: text,
                    size: text.length > 6 ? 150 : 280,
                    stroke: 20,
                    drop: 16,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    },
  );

  List<Widget> _win(FinalCallShowModel m) => [
    Positioned(
      left: 0,
      right: 0,
      bottom: 128,
      child: ValueListenableBuilder<double>(
        valueListenable: _clock,
        builder: (_, now, child) {
          final p = ((now - _winAt - .8) / .42).clamp(0.0, 1.0);
          return Opacity(
            opacity: math.min(1, p * 3),
            child: Transform.scale(
              scale: 1.6 - .6 * Curves.easeOutBack.transform(p),
              child: child,
            ),
          );
        },
        child: Center(
          child: FinalCallShowOutlined(
            text: m.winText,
            size: 112,
            stroke: 16,
            drop: 10,
          ),
        ),
      ),
    ),
    Positioned(
      left: 0,
      right: 0,
      bottom: 34,
      child: ValueListenableBuilder<double>(
        valueListenable: _clock,
        builder: (_, now, child) {
          final p = ((now - _winAt - 1.3) / .4).clamp(0.0, 1.0);
          // 다 나타나기 전에는 손으로도 리모컨으로도 누르지 못합니다.
          return ExcludeFocus(
            excluding: p < .5,
            child: IgnorePointer(
              ignoring: p < .5,
              child: Opacity(opacity: p, child: child),
            ),
          );
        },
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            FinalCallShowButton(
              text: GameLocale.select(
                ko: '로비로 나가기',
                en: 'Back to lobby',
                zhHans: '返回大厅',
                zhHant: '返回大廳',
              ),
              width: 240,
              back: Colors.white,
              fore: FinalCallColors.ink,
              onTap: widget.onHome,
            ),
            const SizedBox(width: 14),
            FinalCallShowButton(
              text: GameLocale.select(
                ko: '다시 하기',
                en: 'Play again',
                zhHans: '再来一局',
                zhHant: '再來一局',
              ),
              width: 280,
              back: FinalCallColors.yellow,
              fore: FinalCallColors.ink,
              onTap: widget.onRestart,
            ),
          ],
        ),
      ),
    ),
  ];
}

//=======================공통 조각==============================
/// 두꺼운 남색 테두리의 게임쇼 꼬리표입니다.
class FinalCallShowTag extends StatelessWidget {
  const FinalCallShowTag({
    super.key,
    required this.text,
    required this.size,
    this.back = Colors.white,
    this.fore = FinalCallColors.ink,
    this.drop = 5,
    this.maxLines = 1,
  });

  final String text;
  final double size;
  final Color back;
  final Color fore;
  final double drop;
  final int maxLines;

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.fromLTRB(size * .85, size * .26, size * .85, size * .3),
    decoration: BoxDecoration(
      color: back,
      borderRadius: BorderRadius.circular(size * .62),
      border: Border.all(color: FinalCallColors.ink, width: 3),
      boxShadow: [
        if (drop > 0)
          BoxShadow(color: FinalCallColors.ink, offset: Offset(0, drop)),
      ],
    ),
    child: MosiText(
      text,
      maxLines: maxLines,
      style: MosiFonts.sans(
        size: size,
        weight: FontWeight.w900,
        color: fore,
        height: 1.2,
      ),
    ),
  );
}

/// 남색 외곽선과 아래 그림자를 가진 큰 글자입니다.
class FinalCallShowOutlined extends StatelessWidget {
  const FinalCallShowOutlined({
    super.key,
    required this.text,
    required this.size,
    required this.stroke,
    this.drop = 0,
    this.color = FinalCallColors.yellow,
  });

  final String text;
  final double size;
  final double stroke;
  final double drop;
  final Color color;

  @override
  Widget build(BuildContext context) {
    TextStyle style(Paint? paint) => TextStyle(
      fontFamily: MosiFonts.sans().fontFamily,
      fontFamilyFallback: MosiFonts.sans().fontFamilyFallback,
      fontSize: size,
      height: 1.1,
      fontWeight: FontWeight.w900,
      color: paint == null ? color : null,
      foreground: paint,
    );
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = stroke
      ..color = FinalCallColors.ink;
    return Stack(
      alignment: Alignment.center,
      children: [
        if (drop > 0)
          ExcludeSemantics(
            child: Transform.translate(
              offset: Offset(0, drop),
              child: MosiText(text, maxLines: 1, style: style(line)),
            ),
          ),
        ExcludeSemantics(
          child: MosiText(text, maxLines: 1, style: style(line)),
        ),
        MosiText(text, maxLines: 1, style: style(null)),
      ],
    );
  }
}

class FinalCallShowButton extends StatefulWidget {
  const FinalCallShowButton({
    super.key,
    required this.text,
    required this.width,
    required this.back,
    required this.fore,
    required this.onTap,
  });

  final String text;
  final double width;
  final Color back;
  final Color fore;
  final VoidCallback? onTap;

  @override
  State<FinalCallShowButton> createState() => _FinalCallShowButtonState();
}

class _FinalCallShowButtonState extends State<FinalCallShowButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: MosiFocusable(
      onPressed: widget.onTap,
      child: GestureDetector(
        onTapDown: (_) => setState(() => _down = true),
        onTapCancel: () => setState(() => _down = false),
        onTapUp: (_) => setState(() => _down = false),
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 80),
          width: widget.width,
          height: 68,
          alignment: Alignment.center,
          transform: Matrix4.translationValues(0, _down ? 5 : 0, 0),
          decoration: BoxDecoration(
            color: widget.back,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: FinalCallColors.ink, width: 3),
            boxShadow: [
              BoxShadow(
                color: FinalCallColors.ink,
                offset: Offset(0, _down ? 0 : 5),
              ),
            ],
          ),
          child: MosiText(
            widget.text,
            style: MosiFonts.sans(
              size: 21,
              weight: FontWeight.w900,
              color: widget.fore,
            ),
          ),
        ),
      ),
    ),
  );
}

/// 발밑의 이름표와, 옆에 뜨는 CALL!·점수입니다. 모두 맞은편을 향합니다.
class _SeatTag extends StatelessWidget {
  const _SeatTag({
    super.key,
    required this.seat,
    required this.place,
    required this.scale,
    required this.turn,
  });

  final FinalCallShowSeat seat;
  final FinalCallShowPlace place;
  final double scale;
  final bool turn;

  @override
  Widget build(BuildContext context) {
    final score = seat.score;
    return Positioned.fill(
      child: IgnorePointer(
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            _at(
              place.plus(-FinalCallShowSpec.nameIn * scale, 0),
              AnimatedScale(
                duration: const Duration(milliseconds: 260),
                curve: Curves.easeOut,
                scale: (turn ? 1.15 : 1) * scale,
                child: Opacity(
                  opacity: seat.out ? .55 : 1,
                  child: FinalCallShowTag(
                    text: seat.player.nickname,
                    size: 18,
                    drop: 0,
                    back: turn ? FinalCallShowColors.turn : Colors.white,
                  ),
                ),
              ),
            ),
            if (score != null || seat.called)
              _at(
                place.plus(.2 * scale, -FinalCallShowSpec.tagSide * scale),
                TweenAnimationBuilder<double>(
                  key: ValueKey(score == null),
                  tween: Tween(begin: 0, end: 1),
                  duration: const Duration(milliseconds: 320),
                  curve: Curves.easeOutBack,
                  builder: (_, v, child) =>
                      Transform.scale(scale: v * scale, child: child),
                  child: FinalCallShowTag(
                    text: score == null
                        ? 'CALL!'
                        : GameLocale.select(
                            ko: '$score점',
                            en: '$score',
                            zhHans: '$score分',
                            zhHant: '$score分',
                          ),
                    size: score == null ? 28 : 36,
                    back: seat.lost
                        ? FinalCallShowColors.buzzer
                        : score == null
                        ? FinalCallColors.yellow
                        : Colors.white,
                    fore: seat.lost ? Colors.white : FinalCallColors.ink,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _at(Offset at, Widget child) => Positioned(
    left: at.dx - 150,
    top: at.dy - 60,
    width: 300,
    height: 120,
    child: Transform.rotate(
      angle: place.facing,
      child: Center(child: child),
    ),
  );
}

//=======================그리기==============================
class _ShowPainter extends CustomPainter {
  _ShowPainter(
    this.m,
    this.layout,
    this.places,
    this.state,
    Listenable repaint,
    this.still,
    this.pixelRatio,
  ) : super(repaint: repaint);

  final FinalCallShowModel m;
  final FinalCallShowLayout layout;
  final Map<String, FinalCallShowPlace> places;
  final _FinalCallShowStageState state;
  final bool still;
  final double pixelRatio;

  static const _u = FinalCallShowSpec.unit;
  double get now => state._clock.value;
  double get t => still ? 0 : now;

  double _since(double at, int ms) =>
      still ? 1 : ((now - at) * 1000 / ms).clamp(0.0, 1.0);

  /// CALL!을 외친 직후 화면이 흔들리는 동안입니다.
  bool get _shaking =>
      !still && state._shout.value != null && now - state._shout.at < .45;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..clipRect(Offset.zero & size);
    if (_shaking) {
      final shoutAge = now - state._shout.at;
      final k = (1 - shoutAge / .45) * 10;
      canvas.translate(
        math.sin(shoutAge * 90) * k,
        math.cos(shoutAge * 71) * k,
      );
    }
    if (m.winners != null) {
      state._forgetPictures();
      _floor(canvas, size);
      _win(canvas, size);
      canvas.restore();
      return;
    }
    // 흔들리는 동안에는 남긴 그림의 화소가 어긋나고 바깥쪽도 드러나므로 직접
    // 그립니다. 손패([_hand])도 같습니다.
    if (_shaking) {
      _board(canvas, size);
    } else {
      state._boardPicture.paint(
        canvas,
        bounds: Offset.zero & size,
        pixelRatio: pixelRatio,
        look: const [],
        draw: (canvas) => _board(canvas, size),
      );
    }
    _bulbs(canvas);
    _arrow(canvas);
    for (final s in m.seats) {
      _pad(canvas, s);
    }
    _center(canvas);
    for (final s in m.seats) {
      _balloons(canvas, s);
      // 펼친 카드는 캐릭터 위에, 바닥에 놓인 카드는 캐릭터 아래에 그립니다.
      if (s.open <= 0) _hand(canvas, s);
      _character(canvas, s);
      if (s.open > 0) _hand(canvas, s);
    }
    if (m.dealing != null) _deal(canvas, m.dealing!);
    _flying(canvas);
    _shoutBurst(canvas);
    canvas.restore();
    if (m.introMs != null) _veil(canvas, size);
  }

  /// 게임 내내 그대로인 바닥과 회전판입니다. 화면 크기 말고 다른 값에 따라 바뀌는
  /// 것을 여기에 넣으면 그 값을 [SettledPicture.paint]의 `look`에도 넣어야 합니다.
  void _board(Canvas canvas, Size size) {
    _floor(canvas, size);
    _table(canvas);
  }

  void _floor(Canvas canvas, Size size) {
    final c = layout.center;
    canvas.drawColor(FinalCallShowColors.floor, BlendMode.src);
    final ray = Paint()..color = FinalCallShowColors.floorRay;
    final rect = Rect.fromCircle(center: c, radius: size.longestSide);
    final path = Path();
    for (var i = 0; i < 16; i++) {
      path
        ..moveTo(c.dx, c.dy)
        ..arcTo(rect, (i - .25) / 16 * math.pi * 2, math.pi / 16, false)
        ..close();
    }
    canvas.drawPath(path, ray);
  }

  void _table(Canvas canvas) {
    final c = layout.center;
    canvas
      ..drawCircle(
        c + const Offset(12, 12),
        FinalCallShowSpec.tableOuter * _u,
        Paint()
          ..color = FinalCallShowColors.shade
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
      )
      ..drawCircle(
        c,
        FinalCallShowSpec.tableOuter * _u,
        Paint()..color = FinalCallShowColors.tableEdge,
      )
      ..drawCircle(
        c,
        FinalCallShowSpec.tableInner * _u,
        Paint()..color = FinalCallShowColors.table,
      );
  }

  /// 회전판 둘레에서 깜박이는 전구입니다.
  void _bulbs(Canvas canvas) {
    final c = layout.center;
    final hot = m.callerUid != null || m.shout != null;
    for (var i = 0; i < FinalCallShowSpec.bulbs; i++) {
      final lit = hot
          ? ((t * 9).floor() + i).isEven
          : (i + (t * 3).floor()) % 4 != 0;
      final at =
          c +
          Offset.fromDirection(
            i / FinalCallShowSpec.bulbs * math.pi * 2,
            FinalCallShowSpec.bulbRing * _u,
          );
      if (lit) {
        canvas.drawCircle(
          at,
          9,
          Paint()
            ..color =
                (hot ? FinalCallShowColors.bulbHot : FinalCallShowColors.bulbOn)
                    .withValues(alpha: .28),
        );
      }
      canvas.drawCircle(
        at,
        5.6,
        Paint()
          ..color = !lit
              ? FinalCallShowColors.bulbOff
              : hot
              ? FinalCallShowColors.bulbHot
              : FinalCallShowColors.bulbOn,
      );
    }
  }

  double _angle(String? uid) {
    final place = places[uid];
    return place == null ? 0 : (place.at - layout.center).direction;
  }

  /// 앞 사람에서 지금 차례로 이어지는 금색 화살표입니다.
  void _arrow(Canvas canvas) {
    final uid = state._turn.value;
    if (places[uid] == null || m.dealing != null) return;
    final to = _angle(uid);
    var from = _angle(state._turn.before ?? uid);
    if (state._turn.before == null || places[state._turn.before] == null) {
      from = to - math.pi / 2;
    }
    while (from > to) {
      from -= math.pi * 2;
    }
    // 화살표는 항상 시계 방향이고, 너무 길면 끝의 90°만 남깁니다.
    final sweep = math.min(to - from, math.pi / 2) * .8;
    final head = to - .06;
    final grow = Curves.easeOutCubic.transform(
      _since(state._turn.at, FinalCallShowTiming.arrowMs),
    );
    if (grow <= 0) return;
    final c = layout.center;
    const r = FinalCallShowSpec.tableInner * _u + 14;
    final rect = Rect.fromCircle(center: c, radius: r);
    final start = head - sweep;
    final end = start + sweep * grow;
    void arc(double width, Color color) => canvas.drawArc(
      rect,
      start,
      math.max(.01, end - start - .16),
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = width
        ..color = color,
    );
    Path tip(double k) {
      final at = c + Offset.fromDirection(end - .17, r);
      final f = Offset.fromDirection(end - .17 + math.pi / 2);
      final n = Offset.fromDirection(end - .17);
      return Path()..addPolygon([
        at + f * (30 + k),
        at - f * (8 + k) + n * (26 + k),
        at - f * (8 + k) - n * (26 + k),
      ], true);
    }

    final line = Paint()
      ..color = FinalCallColors.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10
      ..strokeJoin = StrokeJoin.round;
    arc(26, FinalCallColors.ink);
    canvas
      ..drawPath(tip(0), line)
      ..drawPath(tip(0), Paint()..color = FinalCallColors.ink);
    arc(16, FinalCallShowColors.turn);
    canvas.drawPath(tip(0), Paint()..color = FinalCallShowColors.turn);
  }

  //=======================가운데==============================
  /// CALL 버튼과 양옆 카드는 한 덩어리로, 지금 차례인 사람 쪽에서 읽히게 돕니다.
  double get _middle {
    final target = places[state._turn.value]?.turn ?? 0;
    final before = places[state._turn.before]?.turn ?? target;
    var gap = (target - before) % (math.pi * 2);
    if (gap > math.pi) gap -= math.pi * 2;
    return before +
        gap *
            Curves.easeInOut.transform(
              _since(state._turn.at, FinalCallShowSpec.centerTurnMs),
            );
  }

  Offset get _deck =>
      layout.center +
      Offset.fromDirection(_middle, FinalCallShowSpec.deckX * _u);
  Offset get _public =>
      layout.center +
      Offset.fromDirection(_middle, FinalCallShowSpec.publicX * _u);

  void _center(Canvas canvas) {
    final c = layout.center;
    final turn = _middle;
    if (m.deckCount > 0 || m.dealing != null) {
      final layers = (m.deckCount / 9).ceil().clamp(1, 4);
      for (var i = layers - 1; i >= 0; i--) {
        _card(canvas, _deck + Offset(-i * 1.5, i * 3.0), turn, .98, null);
      }
    }
    final event = m.discard;
    final landing =
        event != null &&
        _since(state._discard.at, FinalCallShowTiming.cardMs) < 1;
    final top = landing ? event.previousCard : m.publicCard;
    final taken = m.pendingUid != null && m.pendingSource == 'discard';
    final under = landing && event.drawSource == 'discard';
    if (top != null && !taken && !under && m.dealing == null) {
      _card(canvas, _public, turn, .98, top);
    }
    final age = now - state._shout.at;
    final press = state._shout.value == null || age < 0
        ? 0.0
        : math.exp(-age * 5);
    canvas
      ..drawCircle(
        c + const Offset(6, 8),
        .95 * _u,
        Paint()..color = FinalCallShowColors.shade,
      )
      ..drawCircle(c, .92 * _u, Paint()..color = FinalCallColors.ink)
      ..drawCircle(c, .82 * _u, Paint()..color = FinalCallColors.yellow);
    final r = .7 * _u * (1 - press * .08);
    canvas
      ..drawCircle(
        c,
        r,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-.35, -.4),
            radius: 1.1,
            colors: [
              Color.lerp(
                FinalCallShowColors.buzzerLight,
                Colors.white,
                press * .5,
              )!,
              FinalCallShowColors.buzzer,
            ],
            stops: const [0, .7],
          ).createShader(Rect.fromCircle(center: c, radius: r)),
      )
      ..save()
      ..translate(c.dx, c.dy)
      ..rotate(turn);
    _text(canvas, 'CALL', 27, Offset.zero, FinalCallShowColors.buzzerText, 5);
    canvas.restore();
  }

  //=======================카드==============================
  static final _painters = <String, TextPainter>{};

  static void _text(
    Canvas canvas,
    String text,
    double size,
    Offset at,
    Color line,
    double stroke,
  ) {
    TextPainter make(bool outline) =>
        _painters.putIfAbsent('$text|$size|$outline|${line.toARGB32()}', () {
          final base = MosiFonts.sans(size: size, weight: FontWeight.w900);
          return TextPainter(
            textDirection: TextDirection.ltr,
            text: TextSpan(
              text: text,
              style: TextStyle(
                fontFamily: base.fontFamily,
                fontFamilyFallback: base.fontFamilyFallback,
                fontWeight: FontWeight.w900,
                fontSize: size,
                height: 1,
                color: outline ? null : Colors.white,
                foreground: outline
                    ? (Paint()
                        ..style = PaintingStyle.stroke
                        ..strokeWidth = stroke
                        ..strokeJoin = StrokeJoin.round
                        ..color = line)
                    : null,
              ),
            ),
          )..layout();
        });
    for (final outline in const [true, false]) {
      final p = make(outline);
      p.paint(canvas, at - Offset(p.width / 2, p.height / 2));
    }
  }

  static const _cardShadow = Offset(8, 9);

  /// 빛나는 테두리가 카드 밖으로 나가는 폭입니다.
  static const _cardEdge = 8.0;

  /// [flip]은 0이면 뒷면, 1이면 앞면입니다. 그 사이에는 옆으로 좁아집니다.
  void _card(
    Canvas canvas,
    Offset at,
    double turn,
    double scale,
    FinalCallCard? card, {
    double flip = 1,
    double glow = 0,
    double lift = 0,
    double opacity = 1,
  }) {
    if (scale <= .01 || opacity <= 0) return;
    const w = FinalCallShowSpec.cardW * _u, h = FinalCallShowSpec.cardH * _u;
    final squash = math.max(.04, math.cos(flip * math.pi).abs());
    final front = card != null && flip >= .5;
    canvas
      ..save()
      ..translate(
        at.dx + _cardShadow.dx + lift * 16,
        at.dy + _cardShadow.dy + lift * 18,
      )
      ..rotate(turn)
      ..scale(scale * squash, scale)
      ..drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: w + 6, height: h + 6),
          const Radius.circular(11),
        ),
        Paint()..color = FinalCallShowColors.shade,
      )
      ..restore()
      ..save()
      ..translate(at.dx, at.dy)
      ..rotate(turn)
      ..scale(scale * squash * (1 + lift * .12), scale * (1 + lift * .12));
    final box = Rect.fromCenter(center: Offset.zero, width: w, height: h);
    if (glow > 0) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          box.inflate(_cardEdge),
          const Radius.circular(16),
        ),
        Paint()..color = FinalCallShowColors.turn.withValues(alpha: glow),
      );
    }
    canvas.drawRRect(
      RRect.fromRectAndRadius(box.inflate(3.4), const Radius.circular(12)),
      Paint()..color = FinalCallColors.ink,
    );
    final face = RRect.fromRectAndRadius(box, const Radius.circular(9.5));
    if (front) {
      canvas
        ..drawRRect(face, Paint()..color = FinalCallShowColors.card(card.color))
        ..save()
        ..rotate(.5)
        ..drawOval(
          Rect.fromCenter(center: Offset.zero, width: w * .84, height: h * .72),
          Paint()..color = const Color(0x29FFFFFF),
        )
        ..restore();
      _text(
        canvas,
        '${card.value}',
        card.value > 9 ? 42 : 52,
        const Offset(0, 1),
        FinalCallColors.ink,
        9,
      );
    } else {
      final inner = RRect.fromRectAndRadius(
        box.deflate(6.4),
        const Radius.circular(5.5),
      );
      canvas
        ..drawRRect(face, Paint()..color = FinalCallColors.violet)
        ..drawRRect(inner, Paint()..color = FinalCallColors.violetDeep)
        ..save()
        ..clipRRect(inner);
      final stripe = Paint()
        ..strokeWidth = 4.6
        ..color = const Color(0x47F4EFFF);
      for (var i = -5; i < 7; i++) {
        final x = i * 17.0;
        canvas.drawLine(
          Offset(x - h / 2, h / 2),
          Offset(x + h / 2, -h / 2),
          stripe,
        );
      }
      canvas
        ..restore()
        ..drawRRect(
          inner,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.8
            ..color = FinalCallColors.lilac,
        );
    }
    canvas.restore();
  }

  Offset _slot(FinalCallShowPlace p, int k, int n, double open) {
    final s = layout.seatScale;
    final gap = .56 + (.93 * p.openShrink - .56) * open;
    final reach =
        FinalCallShowSpec.handIn +
        (FinalCallShowSpec.openIn - FinalCallShowSpec.handIn) * open;
    return p.plus(-reach * s, -((k - (n - 1) / 2) * gap) * s * -1);
  }

  double get _handScale => FinalCallShowSpec.handScale * layout.seatScale;

  void _hand(Canvas canvas, FinalCallShowSeat s) {
    final picture = state._hands.putIfAbsent(s.player.uid, SettledPicture.new);
    if (s.out || m.dealing != null || m.introMs != null) {
      picture.clear();
      return;
    }
    final p = places[s.player.uid]!;
    final n = s.cards.isEmpty ? 4 : s.cards.length;
    final winning = s.cards.isEmpty
        ? const <String>{}
        : finalCallBestCombination(s.cards).cardIds;
    final scale =
        _handScale +
        (FinalCallShowSpec.openScale * p.openShrink * layout.seatScale -
                _handScale) *
            s.open;
    if (_shaking) {
      _handCards(canvas, s, p, n, scale, winning);
      return;
    }
    // 카드가 어느 쪽으로 돌아가 있어도 그림자와 테두리까지 들어가는 크기입니다.
    final reach =
        Offset(
              FinalCallShowSpec.cardW * _u / 2 + _cardEdge,
              FinalCallShowSpec.cardH * _u / 2 + _cardEdge,
            ).distance *
            scale +
        _cardShadow.distance;
    var bounds = Rect.fromCircle(center: _slot(p, 0, n, s.open), radius: reach);
    for (var k = 1; k < n; k++) {
      bounds = bounds.expandToInclude(
        Rect.fromCircle(center: _slot(p, k, n, s.open), radius: reach),
      );
    }
    picture.paint(
      canvas,
      bounds: bounds,
      pixelRatio: pixelRatio,
      look: [
        p.at,
        p.out,
        scale,
        s.open,
        s.score != null || s.shine,
        n,
        for (final card in s.cards) ...[card.id, card.color, card.value],
        ...s.flips,
      ],
      draw: (canvas) => _handCards(canvas, s, p, n, scale, winning),
    );
  }

  /// 손에 든 카드입니다. 여기서 쓰는 값은 모두 [_hand]의 `look`에 있어야 합니다.
  void _handCards(
    Canvas canvas,
    FinalCallShowSeat s,
    FinalCallShowPlace p,
    int n,
    double scale,
    Set<String> winning,
  ) {
    for (var k = 0; k < n; k++) {
      final card = k < s.cards.length ? s.cards[k] : null;
      final flip = k < s.flips.length ? s.flips[k] : 0.0;
      _card(
        canvas,
        _slot(p, k, n, s.open),
        p.turn,
        scale,
        card,
        flip: flip,
        glow:
            (s.score != null || s.shine) &&
                card != null &&
                winning.contains(card.id)
            ? 1
            : 0,
      );
    }
  }

  /// 두 각도 사이를 가까운 쪽으로 돕니다.
  static double _between(double from, double to, double t) {
    var gap = (to - from) % (math.pi * 2);
    if (gap > math.pi) gap -= math.pi * 2;
    return from + gap * t;
  }

  void _deal(Canvas canvas, double progress) {
    final alive = [
      for (final s in m.seats)
        if (!s.out) s,
    ];
    if (alive.isEmpty) return;
    final total = alive.length * 4;
    for (var i = 0; i < total; i++) {
      final start = i / total * .86;
      final q = ((progress - start) / .14).clamp(0.0, 1.0);
      if (q <= 0) continue;
      final p = places[alive[i % alive.length].player.uid]!;
      final e = Curves.easeInOut.transform(q);
      _card(
        canvas,
        Offset.lerp(_deck, _slot(p, i ~/ alive.length, 4, 0), e)!,
        _between(_middle, p.turn, e),
        .98 + (_handScale - .98) * e,
        null,
        lift: 4 * e * (1 - e),
      );
    }
  }

  /// 뽑은 카드가 손으로 가고, 버린 카드가 가운데로 돌아오는 움직임입니다.
  void _flying(Canvas canvas) {
    final uid = m.pendingUid;
    final p = places[uid];
    if (uid != null && p != null) {
      final e = Curves.easeInOut.transform(
        _since(state._pending.at, FinalCallShowTiming.cardMs),
      );
      final fromPublic = m.pendingSource == 'discard';
      final to = p.plus(-FinalCallShowSpec.handIn * layout.seatScale - 1.0, 0);
      _card(
        canvas,
        Offset.lerp(fromPublic ? _public : _deck, to, e)!,
        _between(_middle, p.turn, e),
        .98 + (.72 * layout.seatScale - .98) * e,
        fromPublic ? m.publicCard : null,
        lift: 4 * e * (1 - e),
      );
    }
    final event = m.discard;
    if (event == null) return;
    final q = _since(state._discard.at, FinalCallShowTiming.cardMs);
    final who = places[event.playerUid];
    if (q >= 1 || who == null) return;
    final e = Curves.easeInOut.transform(q);
    _card(
      canvas,
      Offset.lerp(
        who.plus(-FinalCallShowSpec.handIn * layout.seatScale, 0),
        _public,
        e,
      )!,
      _between(who.turn, _middle, e),
      _handScale + (.98 - _handScale) * e,
      event.card,
      flip: e,
      lift: 4 * e * (1 - e),
    );
  }

  //=======================자리==============================
  double _phase(String key) => (key.hashCode % 1000) / 1000 * math.pi * 2;

  double _lit(FinalCallShowSeat s) {
    final ms = m.introMs;
    if (ms == null) return 1;
    final order = m.seats.indexOf(s);
    return ((ms -
                FinalCallShowTiming.introLightAt -
                order * FinalCallShowTiming.introLightStep) /
            320)
        .clamp(0.0, 1.0);
  }

  void _pad(Canvas canvas, FinalCallShowSeat s) {
    final p = places[s.player.uid]!;
    final k = layout.seatScale * _u;
    final turn = m.turnUid == s.player.uid || s.called;
    canvas
      ..drawCircle(
        p.at + const Offset(7, 9),
        FinalCallShowSpec.pad * k,
        Paint()..color = FinalCallShowColors.shade,
      )
      ..drawCircle(
        p.at,
        FinalCallShowSpec.pad * k,
        Paint()..color = FinalCallColors.ink,
      )
      ..drawCircle(
        p.at,
        FinalCallShowSpec.padInner * k,
        Paint()
          ..color = s.out
              ? FinalCallShowColors.hole
              : FinalCallShowColors.team(s.player.team),
      );
    if (turn) {
      canvas.drawCircle(
        p.at,
        1.14 * k,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 7
          ..color = FinalCallShowColors.turn,
      );
    }
  }

  void _character(Canvas canvas, FinalCallShowSeat s) {
    final p = places[s.player.uid]!;
    final lit = _lit(s);
    if (lit <= 0) return;
    final k = layout.seatScale * _u * p.bodyScale;
    final seed = _phase(s.player.uid);
    final dir = p.out.direction;
    final turn = m.turnUid == s.player.uid;
    final caller =
        s.called &&
        state._shout.value != null &&
        now - state._shout.at < FinalCallShowTiming.callMs / 1000;
    final fallen = s.out ? _fallen(s) : 0.0;
    final hop = s.out
        ? 0.0
        : turn || caller
        ? math.max(0.0, math.sin(t * 5.2)).toDouble()
        : lit < 1
        ? math.sin(lit * math.pi)
        : _introHop(s);
    final sad = s.popping > 0
        ? math.sin(math.min(1, s.popping * 1.2) * math.pi)
        : 0.0;
    var foot = p.plus(
      -FinalCallShowSpec.footIn * layout.seatScale + hop * .16,
      0,
    );
    // CALL을 외친 사람은 가운데 버저로 뛰어가 누르고 돌아옵니다.
    if (caller) {
      final q = (now - state._shout.at) / (FinalCallShowTiming.callMs / 1000);
      final go = math.sin(math.min(1, q * 1.15) * math.pi).clamp(0.0, 1.0);
      foot = Offset.lerp(foot, layout.center + p.out * (1.4 * _u), go * .85)!;
    }
    canvas
      ..save()
      ..translate(foot.dx + p.out.dx * k + 20, foot.dy + p.out.dy * k + 16)
      ..rotate(dir)
      ..drawOval(
        Rect.fromCenter(center: Offset.zero, width: 2.3 * k, height: 1.6 * k),
        Paint()
          ..color = FinalCallShowColors.shade
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9),
      )
      ..restore();
    final cycle = 2.6 + seed % 1.7;
    final mood = s.out
        ? CharacterMood.dizzy
        : still
        ? null
        : state._moods.moodOf(s.player.uid, now);
    CharacterTopArt.instance.paint(
      canvas,
      characterId: s.player.characterId,
      foot: foot,
      unit: k,
      up: dir,
      lean: s.out
          ? fallen * 1.45 * (m.seats.indexOf(s).isEven ? -1 : 1)
          : math.sin(t * 1.7 + seed) * (turn ? .07 : .035) +
                math.sin(t * 46) * (mood?.shake ?? 0),
      stretch: hop * .06 - sad * .2 + math.sin(t * 2.4 + seed) * .012,
      scale: Curves.easeOutBack.transform(lit),
      blink: sad > .2 || (t + seed) % cycle < .13,
      mood: mood,
    );
  }

  /// 옆으로 쓰러지는 정도입니다. 바닥에 닿은 뒤 두 번 작게 튑니다.
  double _fallen(FinalCallShowSeat s) {
    final p = _since(
      state._outAt[s.player.uid] ?? -99,
      FinalCallShowTiming.fallMs,
    );
    if (p < .5) return 4 * p * p;
    if (p < .75) return 1 - .14 * math.sin((p - .5) * 4 * math.pi);
    return 1 - .05 * math.sin((p - .75) * 4 * math.pi);
  }

  /// 시작 장면에서 조명이 다 켜질 때와 풍선이 떠오를 때 한 번씩 뜁니다.
  double _introHop(FinalCallShowSeat s) {
    final ms = m.introMs;
    if (ms == null || still) return 0;
    final order = m.seats.indexOf(s) * 45;
    for (final at in const [
      FinalCallShowTiming.blazeAt,
      FinalCallShowTiming.liftAt,
    ]) {
      final q = (ms - at - order) / 420;
      if (q > 0 && q < 1) return math.sin(q * math.pi);
    }
    return 0;
  }

  static final Path _heart = Path()
    ..moveTo(0, .95)
    ..cubicTo(-.45, .55, -1, .15, -1, -.35)
    ..cubicTo(-1, -.8, -.65, -1, -.4, -1)
    ..cubicTo(-.18, -1, 0, -.85, 0, -.62)
    ..cubicTo(0, -.85, .18, -1, .4, -1)
    ..cubicTo(.65, -1, 1, -.8, 1, -.35)
    ..cubicTo(1, .15, .45, .55, 0, .95)
    ..close();

  void _balloons(Canvas canvas, FinalCallShowSeat s) {
    if (s.out && s.popping <= 0) return;
    final p = places[s.player.uid]!;
    final lit = _lit(s);
    if (lit <= 0) return;
    final k = layout.seatScale;
    final lives = s.lives ?? s.player.lives;
    final seed = _phase(s.player.uid);
    final color = FinalCallShowColors.heart(s.player.team);
    final gap = p.sideways ? .62 : .7;
    final reach = p.balloonReach;
    final knot = p.balloon((reach - .9) * k, 0);
    final intro = m.introMs;
    if (intro != null && intro < FinalCallShowTiming.blazeAt) return;
    for (var i = 0; i < 3; i++) {
      final last = i == lives - 1;
      final popped = s.popping > 0 && i >= lives - _popCount(s) && i < lives;
      if (i >= lives) continue;
      final (:fat, :wobble, :rise) = _inflated(s, i);
      final side = i - 1;
      final sway = math.sin(t * 1.6 + seed + i * 1.3) * .08 * rise;
      // 바람이 빠졌을 때는 발밑 바닥에, 다 부풀면 머리 위에 나란히 뜹니다.
      final settle = Curves.easeInOut.transform(rise.clamp(0.0, 1.0));
      final at = Offset.lerp(
        p.balloon((reach - .15) * k, side * gap * 1.5 * k),
        p.balloon((reach + (i == 1 ? .1 : 0) + sway * .5) * k, side * gap * k),
        settle,
      )!;
      final pop = popped ? ((s.popping - .22) / .5).clamp(0.0, 1.0) : 0.0;
      final swell = popped && s.popping < .22
          ? 1 + s.popping * 1.3 + math.sin(t * 40) * .04
          : 1.0;
      if (pop <= 0) {
        if (rise > .9) {
          canvas.drawPath(
            Path()
              ..moveTo(knot.dx, knot.dy)
              ..quadraticBezierTo(
                (knot.dx + at.dx) / 2 + 6,
                (knot.dy + at.dy) / 2 + 9,
                at.dx,
                at.dy,
              ),
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2.4
              ..color = FinalCallShowColors.string,
          );
        }
        final r = .36 * _u * k * p.balloonScale * swell * lit;
        final wide = .42 + .58 * fat + wobble * .12;
        final long = .95 + .05 * fat + wobble * .08;
        final lay =
            (side * 1.25 + (m.seats.indexOf(s).isOdd ? .6 : -.7)) *
            (1 - settle);
        void heart(Offset c, double q, Color fill) => canvas
          ..save()
          ..translate(c.dx, c.dy)
          ..rotate(p.facing + sway + lay)
          ..scale(r * q * wide, r * q * long)
          ..drawPath(_heart, Paint()..color = fill)
          ..restore();
        heart(
          at + const Offset(12, 14) * (.2 + .8 * rise.clamp(0.0, 1.2)),
          1,
          FinalCallShowColors.shade,
        );
        heart(at, 1.1, Color.lerp(color, FinalCallColors.ink, .35)!);
        heart(at, 1, color);
        canvas
          ..save()
          ..translate(at.dx, at.dy)
          ..rotate(p.facing + lay)
          ..scale(wide, long)
          ..drawOval(
            Rect.fromCenter(
              center: Offset(-r * .42, -r * .5),
              width: r * .5,
              height: r * .36,
            ),
            Paint()..color = FinalCallShowColors.heartShine,
          )
          ..restore();
      } else {
        _shards(canvas, at, color, pop, i + (last ? 7 : 0));
      }
    }
  }

  /// 시작 장면에서 풍선이 부푼 정도입니다. 세 번에 나눠 바람이 들어가고(fat),
  /// 넣을 때마다 출렁이며(wobble), 절반쯤 찼을 때부터 떠오릅니다(rise).
  ({double fat, double wobble, double rise}) _inflated(
    FinalCallShowSeat s,
    int index,
  ) {
    final ms = m.introMs;
    if (ms == null || still) return (fat: 1, wobble: 0, rise: 1);
    final p =
        ((ms -
                    FinalCallShowTiming.inflateAt -
                    m.seats.indexOf(s) * 50 -
                    index * 70) /
                FinalCallShowTiming.inflateMs)
            .clamp(0.0, 1.0);
    if (p >= 1) return (fat: 1, wobble: 0, rise: 1);
    final puff = math.min(2, (p * 3).floor());
    final u = ((p * 3 - puff) / .55).clamp(0.0, 1.0);
    final up = Curves.easeInOut.transform(((p - .42) / .58).clamp(0.0, 1.0));
    return (
      fat: (puff + Curves.easeInOut.transform(u)) / 3,
      wobble: math.sin(u * math.pi) * (1 - p * .6),
      rise: up + math.sin(up * math.pi) * .4,
    );
  }

  int _popCount(FinalCallShowSeat s) => s.lost ? 1 : 0;

  void _shards(Canvas canvas, Offset at, Color color, double p, int seed) {
    final rnd = math.Random(seed);
    for (var i = 0; i < 18; i++) {
      final v = Offset.fromDirection(
        i / 18 * math.pi * 2 + rnd.nextDouble(),
        (.6 + rnd.nextDouble() * 1.6) * _u,
      );
      final e = Curves.easeOutCubic.transform(p);
      canvas.drawCircle(
        at + v * e + Offset(0, 30 * p * p),
        (3 + rnd.nextDouble() * 6) * (1 - p),
        Paint()..color = i.isEven ? color : Colors.white,
      );
    }
    canvas.drawCircle(
      at,
      (.4 + p * 1.1) * _u,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 8 * (1 - p)
        ..color = Colors.white.withValues(alpha: 1 - p),
    );
  }

  /// CALL! 순간 가운데에서 퍼지는 고리와 불꽃입니다.
  void _shoutBurst(Canvas canvas) {
    final age = now - state._shout.at;
    if (still || state._shout.value == null || age < 0 || age > 1.1) return;
    final c = layout.center;
    final q = age / 1.1;
    canvas.drawCircle(
      c,
      Curves.easeOutCubic.transform(q) * 9 * _u,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 60 * (1 - q)
        ..color = FinalCallColors.yellow.withValues(alpha: .35 * (1 - q)),
    );
    final rnd = math.Random(3);
    for (var i = 0; i < 26; i++) {
      final v = Offset.fromDirection(
        rnd.nextDouble() * math.pi * 2,
        (2 + rnd.nextDouble() * 4) * _u,
      );
      canvas.drawCircle(
        c + v * Curves.easeOut.transform(q),
        (4 + rnd.nextDouble() * 4) * (1 - q),
        Paint()
          ..color = i.isEven
              ? FinalCallColors.yellow
              : FinalCallShowColors.buzzer,
      );
    }
  }

  //=======================시작 연출==============================
  void _veil(Canvas canvas, Size size) {
    final ms = m.introMs!;
    final w = ms / 1000;
    final lift = ((ms - FinalCallShowTiming.blazeAt + 450) / 450).clamp(
      0.0,
      1.0,
    );
    if (lift >= 1) return;
    canvas
      ..saveLayer(Offset.zero & size, Paint())
      ..drawRect(
        Offset.zero & size,
        Paint()
          ..color = FinalCallShowColors.veil.withValues(
            alpha: .975 * (1 - lift),
          ),
      );
    void hole(Offset c, double r, double a) {
      if (a <= 0) return;
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..blendMode = BlendMode.dstOut
          ..shader = RadialGradient(
            colors: [
              Colors.black.withValues(alpha: a),
              Colors.black.withValues(alpha: a * .8),
              Colors.black.withValues(alpha: 0),
            ],
            stops: const [0, .6, 1],
          ).createShader(Rect.fromCircle(center: c, radius: r)),
      );
    }

    final c = layout.center;
    final meet = Curves.easeInOut.transform(((w - 1.3) / .7).clamp(0.0, 1.0));
    final on = ((w - .2) / .25).clamp(0.0, 1.0);
    Offset spot(double a, double b, double p, double q) => Offset.lerp(
      c + Offset(math.sin(w * a + p) * 6.5, math.cos(w * b + q) * 3.6) * _u,
      c,
      meet,
    )!;
    hole(spot(2.3, 1.7, 0, 0), 1.9 * _u, on * .92);
    hole(spot(1.9, 2.2, 2.6, 1), 1.9 * _u, on * .92);
    for (var i = 0; i < FinalCallShowSpec.bulbs; i++) {
      if (w < .5 + i * .04) continue;
      hole(
        c +
            Offset.fromDirection(
              i / FinalCallShowSpec.bulbs * math.pi * 2,
              FinalCallShowSpec.bulbRing * _u,
            ),
        .24 * _u,
        1,
      );
    }
    for (final s in m.seats) {
      hole(places[s.player.uid]!.plus(.4, 0), 2.7 * _u, _lit(s) * .95);
    }
    canvas.restore();
  }

  //=======================승리==============================
  void _win(Canvas canvas, Size size) {
    final winners = m.winners!;
    final age = still ? 9.0 : now - state._winAt;
    final c = Offset(size.width / 2, size.height * .42);
    final show = (age / .5).clamp(0.0, 1.0);
    if (winners.isNotEmpty) {
      final r = 9.0 * _u;
      final rect = Rect.fromCircle(center: c, radius: r);
      final path = Path();
      for (var i = 0; i < 14; i++) {
        path
          ..moveTo(c.dx, c.dy)
          ..arcTo(rect, t * .16 + i / 14 * math.pi * 2, math.pi / 14, false)
          ..close();
      }
      canvas.drawPath(
        path,
        Paint()
          ..shader = RadialGradient(
            colors: [
              FinalCallShowColors.ray.withValues(alpha: .8 * show),
              FinalCallShowColors.ray.withValues(alpha: .45 * show),
              FinalCallShowColors.ray.withValues(alpha: 0),
            ],
            stops: const [0, .5, 1],
          ).createShader(rect),
      );
    }
    final cast = winners.isEmpty
        ? [for (final s in m.seats) s.player]
        : winners;
    final gap = winners.isEmpty ? 3.0 : 4.6;
    for (var i = 0; i < cast.length; i++) {
      final player = cast[i];
      final seed = _phase(player.uid);
      final x = (i - (cast.length - 1) / 2) * gap * _u;
      final enter = Curves.easeOutBack.transform(
        ((age - .1 - i * .12) / .45).clamp(0.0, 1.0),
      );
      final foot = Offset(c.dx + x, c.dy + 2.3 * _u);
      canvas
        ..drawOval(
          Rect.fromCenter(
            center: foot,
            width: 3.6 * _u * enter,
            height: 1.5 * _u * enter,
          ),
          Paint()..color = FinalCallColors.ink,
        )
        ..drawOval(
          Rect.fromCenter(
            center: foot,
            width: 3.2 * _u * enter,
            height: 1.25 * _u * enter,
          ),
          Paint()..color = FinalCallShowColors.team(player.team),
        );
      final beat = math.max(0.0, age - .5 - i * .18) % 1.05 / .62;
      final air = still || winners.isEmpty || beat >= 1
          ? 0.0
          : 4 * beat * (1 - beat);
      final land = !still && beat > 1 && beat < 1.35
          ? math.sin((beat - 1) / .35 * math.pi)
          : 0.0;
      CharacterTopArt.instance.paint(
        canvas,
        characterId: player.characterId,
        foot: foot - Offset(0, air * .8 * _u),
        unit: _u * 1.55,
        lean: math.sin(t * 2.4 + seed) * .05,
        stretch: air * .05 - land * .1,
        scale: enter,
        mood: winners.isEmpty ? CharacterMood.sad : CharacterMood.laugh,
      );
    }
    canvas.drawRect(
      Rect.fromLTRB(0, size.height - 330, size.width, size.height),
      Paint()
        ..shader =
            LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                FinalCallColors.night.withValues(alpha: 0),
                FinalCallColors.night.withValues(alpha: .92 * show),
              ],
              stops: const [0, .75],
            ).createShader(
              Rect.fromLTRB(0, size.height - 330, size.width, size.height),
            ),
    );
    if (winners.isEmpty) return;
    final rnd = math.Random(7);
    for (var i = 0; i < 110; i++) {
      final x = rnd.nextDouble(), p = rnd.nextDouble();
      final v = .16 + rnd.nextDouble() * .12, a = rnd.nextDouble() * 6;
      final spin = 2 + rnd.nextDouble() * 4;
      final q = still ? p : (age * v + p) % 1;
      canvas
        ..save()
        ..translate(
          x * size.width + math.sin(age * 1.3 + a) * 18,
          q * (size.height + 60) - 30,
        )
        ..rotate(age * spin + a)
        ..scale(1, math.cos(age * spin * .7 + a).abs() * .8 + .2)
        ..drawRect(
          const Rect.fromLTWH(-6, -9, 12, 18),
          Paint()
            ..color = FinalCallShowColors
                .confetti[i % FinalCallShowColors.confetti.length]
                .withValues(alpha: show),
        )
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_ShowPainter old) => true;
}
