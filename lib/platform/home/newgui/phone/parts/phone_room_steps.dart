import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:game_kit/mosi_ui/mosi_motion.dart';
import 'package:game_kit/mosi_ui/mosi_pressable.dart';
import 'package:game_kit/mosi_ui/mosi_text.dart';
import 'package:project00/platform/home/newgui/common/lobby_canvas.dart';
import 'package:project00/platform/home/newgui/common/lobby_controls.dart';
import 'package:project00/platform/home/newgui/common/lobby_game_cover.dart';
import 'package:project00/platform/home/newgui/common/lobby_models.dart';
import 'package:project00/platform/home/newgui/common/lobby_strings.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_lobby_steps.dart';
import 'package:project00/platform/theme/lobby_prototype_style.dart';

/// 태블릿이 게임을 고르는 동안 기다리는 화면입니다.
class PhoneWaitStep extends StatelessWidget {
  const PhoneWaitStep({
    super.key,
    required this.players,
    required this.watching,
    required this.sideGames,
    this.roomCode = '',
    this.onTapCard,
    this.emptyTitle,
    this.emptySubtitle,
    this.onRetry,
    this.retryLabel,
  });

  final List<LobbyPlayerView> players;

  /// 태블릿이 지금 보고 있는 게임입니다. 없으면 고르는 중 안내를 보여 줍니다.
  final LobbyGameView? watching;

  /// 게임이 아직 없을 때의 제목과 설명입니다. 비우면 시안의 기본 문구입니다.
  final String? emptyTitle;
  final String? emptySubtitle;

  /// 게임 정보를 못 읽었을 때 다시 시도합니다.
  final VoidCallback? onRetry;
  final String? retryLabel;

  /// 가운데 표지 양옆에 살짝 보이는 표지입니다.
  final List<LobbyGameView> sideGames;

  /// 참여자 카드에 보이는 방 코드입니다.
  final String roomCode;
  final VoidCallback? onTapCard;

  /// 배경에 깔리는 빈 판의 줄 위치입니다(시안 값).
  static const List<double> _rows = <double>[-30, 105, 240, 375];
  static const List<double> _oddColumns = <double>[-10, 100, 210, 320, 430];
  static const List<double> _evenColumns = <double>[-65, 45, 155, 265, 375];

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    final locale = Localizations.maybeLocaleOf(context);
    final game = watching;
    return Stack(
      children: <Widget>[
        Positioned(
          left: 0,
          top: m.px(110),
          width: m.size.width,
          height: m.px(480),
          child: const ClipRect(child: _BackdropTiles()),
        ),
        if (sideGames.isNotEmpty)
          Positioned(
            left: m.px(60),
            top: m.px(150),
            child: _SideCover(game: sideGames.first, angle: -.1),
          ),
        if (sideGames.length > 1)
          Positioned(
            left: m.px(220),
            top: m.px(150),
            child: _SideCover(game: sideGames[1], angle: .1),
          ),
        if (game == null)
          Positioned(
            left: m.px(105),
            top: m.px(230),
            child: const _PickingCard(),
          ),
        if (game != null)
          Positioned(
            left: m.px(105),
            top: m.px(230),
            child: _PulseCard(
              child: MosiPressable(
                onPressed: onTapCard,
                semanticLabel: PhoneLobbyText.aWaitCard,
                builder: (context, pressed) => Container(
                  width: m.px(180),
                  height: m.px(180),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(m.px(26)),
                    boxShadow: <BoxShadow>[
                      BoxShadow(
                        color: LobbyProtoStyle.surface,
                        spreadRadius: m.px(5),
                      ),
                      BoxShadow(
                        color: LobbyProtoStyle.primary,
                        spreadRadius: m.px(10),
                      ),
                      BoxShadow(
                        color: LobbyProtoStyle.primaryA(.3),
                        blurRadius: m.px(40),
                        offset: Offset(0, m.px(20)),
                      ),
                    ],
                  ),
                  child: LobbyGameCover(
                    game: game,
                    size: 180,
                    radius: 26,
                    titleSize: 28,
                    shadow: const <BoxShadow>[],
                  ),
                ),
              ),
            ),
          ),
        Positioned(
          left: m.px(20),
          right: m.px(20),
          top: m.px(430),
          child: Column(
            children: <Widget>[
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: m.px(12),
                  vertical: m.px(6),
                ),
                decoration: BoxDecoration(
                  color: LobbyProtoStyle.primarySoft,
                  borderRadius: BorderRadius.circular(m.px(999)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    const PhoneLoadingDots(size: 8),
                    SizedBox(width: m.px(8)),
                    MosiText(
                      PhoneLobbyText.nowView,
                      style: LobbyProtoStyle.text(
                        m.px(13),
                        weight: FontWeight.w700,
                        color: LobbyProtoStyle.primary,
                        locale: locale,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: m.px(10)),
              if (game != null) ...<Widget>[
                // 이름은 길어도 한 줄에 맞춰 줄입니다. 높이가 같아 게임이 바뀌어도
                // 아래 줄이 움직이지 않습니다.
                SizedBox(
                  height: m.px(44),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: MosiText(
                      game.name,
                      maxLines: 1,
                      style: LobbyProtoStyle.title(m.px(40), locale: locale),
                    ),
                  ),
                ),
                SizedBox(height: m.px(10)),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: LobbyGameMeta(
                    players: PhoneLobbyText.players(game.players),
                    minutes: PhoneLobbyText.minutes(game.playTime),
                    size: 18,
                  ),
                ),
              ] else ...<Widget>[
                MosiText(
                  emptyTitle ?? PhoneLobbyText.waitTitle,
                  textAlign: TextAlign.center,
                  style: LobbyProtoStyle.text(
                    m.px(22),
                    weight: FontWeight.w900,
                    letterSpacing: m.px(-.4),
                    locale: locale,
                  ),
                ),
                SizedBox(height: m.px(6)),
                MosiText(
                  emptySubtitle ?? PhoneLobbyText.waitSub,
                  textAlign: TextAlign.center,
                  style: LobbyProtoStyle.text(
                    m.px(15),
                    color: LobbyProtoStyle.textMuted,
                    locale: locale,
                  ),
                ),
              ],
              if (game == null && onRetry != null) ...<Widget>[
                SizedBox(height: m.px(14)),
                LobbyPillButton(
                  onPressed: onRetry,
                  height: 44,
                  horizontalPadding: 18,
                  child: MosiText(
                    retryLabel ?? '',
                    style: LobbyProtoStyle.text(
                      m.px(14),
                      weight: FontWeight.w700,
                      color: LobbyProtoStyle.primary,
                      locale: locale,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        Positioned(
          left: m.px(20),
          right: m.px(20),
          bottom: m.px(30),
          child: PhoneParticipantCard(players: players, roomCode: roomCode),
        ),
      ],
    );
  }
}

/// 태블릿이 아직 게임을 고르지 않았을 때 가운데에 놓는 빈 카드입니다.
class _PickingCard extends StatelessWidget {
  const _PickingCard();

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    return Container(
      width: m.px(180),
      height: m.px(180),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: LobbyProtoStyle.surface,
        borderRadius: BorderRadius.circular(m.px(26)),
        border: Border.all(color: LobbyProtoStyle.border),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: LobbyProtoStyle.primaryA(.18),
            blurRadius: m.px(40),
            offset: Offset(0, m.px(20)),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: m.px(64),
            height: m.px(64),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: LobbyProtoStyle.primarySoft,
              borderRadius: BorderRadius.circular(m.px(20)),
            ),
            child: Icon(
              Icons.tablet_mac_rounded,
              size: m.px(32),
              color: LobbyProtoStyle.primary,
            ),
          ),
          SizedBox(height: m.px(14)),
          const PhoneLoadingDots(size: 8),
        ],
      ),
    );
  }
}

class _BackdropTiles extends StatelessWidget {
  const _BackdropTiles();

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    final tiles = <Widget>[];
    for (var row = 0; row < PhoneWaitStep._rows.length; row++) {
      final columns = row.isOdd
          ? PhoneWaitStep._oddColumns
          : PhoneWaitStep._evenColumns;
      for (final x in columns) {
        tiles.add(
          Positioned(
            left: m.px(x),
            top: m.px(PhoneWaitStep._rows[row]),
            child: Transform(
              alignment: Alignment.center,
              transform: Matrix4.identity()
                ..setEntry(3, 2, -1 / 500)
                ..rotateY((x - 145) * 0.1245 * 3.1415926535 / 180),
              child: Container(
                width: m.px(100),
                height: m.px(100),
                decoration: BoxDecoration(
                  color: LobbyProtoStyle.surfaceA(.85),
                  borderRadius: BorderRadius.circular(m.px(20)),
                  border: Border.all(color: LobbyProtoStyle.primaryA(.10)),
                  boxShadow: <BoxShadow>[
                    BoxShadow(
                      color: LobbyProtoStyle.primaryA(.07),
                      blurRadius: m.px(22),
                      offset: Offset(0, m.px(8)),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      }
    }
    return Stack(children: tiles);
  }
}

class _SideCover extends StatelessWidget {
  const _SideCover({required this.game, required this.angle});

  final LobbyGameView game;
  final double angle;

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: angle,
      child: Transform.scale(
        scale: .86,
        child: Opacity(
          opacity: .75,
          child: LobbyGameCover(
            game: game,
            size: 110,
            radius: 16,
            titleSize: 16,
          ),
        ),
      ),
    );
  }
}

/// 가운데 표지가 천천히 커졌다 작아집니다.
class _PulseCard extends StatefulWidget {
  const _PulseCard({required this.child});

  final Widget child;

  @override
  State<_PulseCard> createState() => _PulseCardState();
}

class _PulseCardState extends State<_PulseCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return widget.child;
    return ScaleTransition(
      scale: Tween<double>(
        begin: 1,
        end: 1.03,
      ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut)),
      child: widget.child,
    );
  }
}

/// 참여자 목록 카드입니다. 대기·자리 배치 화면이 함께 씁니다.
class PhoneParticipantCard extends StatelessWidget {
  const PhoneParticipantCard({
    super.key,
    required this.players,
    this.roomCode = '',
  });

  final List<LobbyPlayerView> players;

  /// 카드 오른쪽 위에 보이는 방 코드입니다(시안: 참여자 수 옆).
  final String roomCode;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    final locale = Localizations.maybeLocaleOf(context);
    return Container(
      key: const Key('waiting-players-bar'),
      padding: EdgeInsets.all(m.px(16)),
      decoration: BoxDecoration(
        color: LobbyProtoStyle.surface,
        borderRadius: BorderRadius.circular(m.px(24)),
        border: Border.all(color: LobbyProtoStyle.border),
        boxShadow: LobbyProtoStyle.glassShadow(m.scale),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              MosiText(
                PhoneLobbyText.joinedCount(players.length),
                style: LobbyProtoStyle.text(
                  m.px(15),
                  weight: FontWeight.w700,
                  locale: locale,
                ),
              ),
              if (roomCode.isNotEmpty)
                MosiText(
                  roomCode,
                  key: const ValueKey('phone-room-code'),
                  style: LobbyProtoStyle.text(
                    m.px(15),
                    weight: FontWeight.w900,
                    color: LobbyProtoStyle.primary,
                    letterSpacing: m.px(2),
                  ),
                ),
            ],
          ),
          SizedBox(height: m.px(12)),
          SizedBox(
            height: m.px(76),
            child: ListView.separated(
              key: const Key('waiting-players-scroll'),
              scrollDirection: Axis.horizontal,
              itemCount: players.length,
              separatorBuilder: (_, _) => SizedBox(width: m.px(6)),
              itemBuilder: (context, index) {
                final player = players[index];
                return Container(
                  key: ValueKey<String>('waiting-player-${player.id}'),
                  // 옆으로 넘기는 목록이라 긴 닉네임은 칸을 넓힙니다.
                  constraints: BoxConstraints(
                    minWidth: m.px(66),
                    maxWidth: m.px(120),
                  ),
                  child: Column(
                    children: <Widget>[
                      LobbyAvatar(
                        player: player,
                        diameter: 46,
                        showAwayBadge: true,
                      ),
                      SizedBox(height: m.px(6)),
                      MosiFitText(
                        player.isMe
                            ? '${player.name}${PhoneLobbyText.meTag}'
                            : player.name,
                        style: LobbyProtoStyle.text(
                          m.px(13),
                          weight: player.isMe
                              ? FontWeight.w700
                              : FontWeight.w500,
                          locale: locale,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// 태블릿이 자리를 맞추는 동안 기다리는 화면입니다.
///
/// 자리를 다 맞춰 게임을 여는 중([starting])에는 제목이 바뀌고 점이 움직입니다.
class PhoneSeatStep extends StatelessWidget {
  const PhoneSeatStep({
    super.key,
    required this.game,
    required this.players,
    this.found = false,
    this.onFindMe,
    this.roomCode = '',
    this.starting = false,
    this.landscape = false,
  });

  /// 고른 게임입니다. 아직 정보를 못 받았으면 표지 자리를 비웁니다.
  final LobbyGameView? game;
  final List<LobbyPlayerView> players;

  /// 내 자리를 확인했는지입니다.
  final bool found;

  /// 내 자리 보기 버튼입니다. 없으면 자리 맞추는 방법을 대신 알려 줍니다.
  final VoidCallback? onFindMe;

  /// 참여자 카드에 보이는 방 코드입니다.
  final String roomCode;
  final bool starting;

  /// 가로 전용 게임에서 휴대폰을 눕힌 배치입니다.
  final bool landscape;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    if (landscape) {
      final safe = MediaQuery.paddingOf(context);
      return Padding(
        padding: EdgeInsets.fromLTRB(
          math.max(m.px(44), safe.left),
          m.px(72),
          math.max(m.px(44), safe.right),
          m.px(20),
        ),
        child: Row(
          children: <Widget>[
            Expanded(
              child: _fit(
                m.px(360),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    ..._words(context, m),
                    SizedBox(height: m.px(16)),
                    _footer(m),
                  ],
                ),
              ),
            ),
            SizedBox(width: m.px(24)),
            Expanded(
              child: _fit(
                m.px(360),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    _cover(m, 200, 134),
                    SizedBox(height: m.px(14)),
                    PhoneParticipantCard(players: players, roomCode: roomCode),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    }
    return PhoneStepBody(
      top: 118,
      bottom: 30,
      child: Column(
        children: <Widget>[
          _cover(m, 280, 188),
          SizedBox(height: m.px(18)),
          ..._words(context, m),
          SizedBox(height: m.px(20)),
          PhoneParticipantCard(players: players, roomCode: roomCode),
          const Spacer(),
          _footer(m),
        ],
      ),
    );
  }

  Widget _fit(double width, Widget child) => Center(
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: SizedBox(width: width, child: child),
    ),
  );

  Widget _cover(LobbyMetrics m, double width, double height) {
    final view = game;
    return Container(
      width: m.px(width),
      height: m.px(height),
      padding: EdgeInsets.all(m.px(10)),
      decoration: BoxDecoration(
        color: LobbyProtoStyle.darkSurface,
        borderRadius: BorderRadius.circular(m.px(24)),
        boxShadow: <BoxShadow>[
          BoxShadow(color: LobbyProtoStyle.surface, spreadRadius: m.px(4)),
          BoxShadow(
            color: LobbyProtoStyle.primaryA(.28),
            blurRadius: m.px(40),
            offset: Offset(0, m.px(18)),
          ),
        ],
      ),
      child: view == null
          ? null
          : ClipRRect(
              borderRadius: BorderRadius.circular(m.px(15)),
              child: LobbyGameCover(
                game: view,
                size: width - 20,
                radius: 15,
                titleSize: 24,
                shadow: const <BoxShadow>[],
              ),
            ),
    );
  }

  List<Widget> _words(BuildContext context, LobbyMetrics m) {
    final locale = Localizations.maybeLocaleOf(context);
    return <Widget>[
      MosiText(
        PhoneLobbyText.soon,
        textAlign: TextAlign.center,
        style: LobbyProtoStyle.text(
          m.px(15),
          weight: FontWeight.w700,
          color: LobbyProtoStyle.primary,
          locale: locale,
        ),
      ),
      SizedBox(height: m.px(8)),
      MosiText(
        starting ? PhoneLobbyText.startTitle : PhoneLobbyText.seatTitle,
        textAlign: TextAlign.center,
        style: LobbyProtoStyle.text(
          m.px(26),
          weight: FontWeight.w900,
          height: 1.35,
          letterSpacing: m.px(-.6),
          locale: locale,
        ),
      ),
      SizedBox(height: m.px(8)),
      MosiText(
        PhoneLobbyText.seatSub,
        textAlign: TextAlign.center,
        style: LobbyProtoStyle.text(
          m.px(15),
          color: LobbyProtoStyle.textBody,
          locale: locale,
        ),
      ),
    ];
  }

  Widget _footer(LobbyMetrics m) {
    final find = onFindMe;
    if (find != null) {
      return PhonePrimaryButton(
        key: const ValueKey('phone-find-seat'),
        label: found ? PhoneLobbyText.found : PhoneLobbyText.findMe,
        onPressed: find,
      );
    }
    return _SeatNote(
      label: starting ? PhoneLobbyText.opening : PhoneLobbyText.seatTip,
      busy: starting,
    );
  }
}

/// 화면 아래의 연보라 안내 띠입니다. 여는 중에는 점이 차례로 켜집니다.
class _SeatNote extends StatelessWidget {
  const _SeatNote({required this.label, required this.busy});

  final String label;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: m.px(16), vertical: m.px(15)),
      decoration: BoxDecoration(
        color: LobbyProtoStyle.primaryA(.08),
        borderRadius: BorderRadius.circular(m.px(18)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          Flexible(
            child: MosiText(
              label,
              textAlign: TextAlign.center,
              style: LobbyProtoStyle.text(
                m.px(15),
                weight: FontWeight.w700,
                color: LobbyProtoStyle.primaryDeep,
                locale: Localizations.maybeLocaleOf(context),
              ),
            ),
          ),
          if (busy) ...<Widget>[
            SizedBox(width: m.px(8)),
            MosiLoadingDots(size: m.px(6), color: LobbyProtoStyle.primaryDeep),
          ],
        ],
      ),
    );
  }
}
