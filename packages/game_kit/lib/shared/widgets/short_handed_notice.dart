// [short_handed_notice.dart] 는 누가 나가 게임을 이어 갈 수 없을 때의 안내를 그리는 파일이다.
//
// - [Package] : 공용(파이널콜·전략 윷놀이)
// - [Widget] : 나간 사람이 흐려지는 얼굴 줄, 안내 글, 로비까지 남은 시간
//
// 언제 끝낼지는 서버가 정합니다. 여기서는 이미 끝난 게임을 알리고 로비로 돌아가는
// 시간만 셉니다.
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:game_kit/localization/game_locale.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:game_kit/mosi_ui/mosi_pressable.dart';
import 'package:game_kit/mosi_ui/mosi_text.dart';
import 'package:game_kit/phone/widgets/show_header.dart';

/// 안내에 보여 줄 한 사람입니다.
@immutable
class ShortHandedPlayer {
  const ShortHandedPlayer({
    required this.characterId,
    required this.nickname,
    this.left = false,
  });

  final String? characterId;
  final String nickname;

  /// 게임에서 나갔는지입니다.
  final bool left;
}

/// 이 안내에서만 쓰는 색입니다. 앱 테마가 있으면 테마 색을 먼저 씁니다.
abstract final class ShortHandedColors {
  static const primary = Color(0xFF5B47E0);
  static const card = Colors.white;
  static const phone = Color(0xFFF4F2FB);
  static const text = Color(0xFF1E1B2E);
  static const muted = Color(0xFF5A5570);
  static const leftName = Color(0xFF767086);
  static const badge = Color(0xFF6A6478);
  static const chip = Color(0xFFE6E1FB);
  static const chipText = Color(0xFF4B37C9);
  static const scrim = Color(0xBD120E20);
}

/// 게임 중에 누가 나갔는지 기억합니다.
///
/// 서버는 나간 사람도 탈락으로 남기므로, 끝나기 직전까지 게임에 있던 사람과 비교해야
/// 나간 사람을 알 수 있습니다.
class ShortHandedWatch {
  Set<String> _playing = const {};
  Set<String> _left = const {};

  Set<String> get left => _left;

  /// [playing]은 지금 게임에 있는 사람입니다. 끝난 뒤 처음 한 번만 비교합니다.
  void update(Iterable<String> playing, {required bool finished}) {
    final now = playing.toSet();
    if (!finished) {
      _playing = now;
      _left = const {};
    } else if (_left.isEmpty) {
      _left = _playing.difference(now);
    }
  }
}

/// 8초 뒤 저절로 [onLobby]를 부르는 안내입니다.
///
/// 태블릿은 게임판 위의 카드로, 휴대폰([phone])은 화면 전체로 보여 줍니다.
class GameShortHandedNotice extends StatefulWidget {
  const GameShortHandedNotice({
    super.key,
    required this.players,
    required this.need,
    required this.onLobby,
    this.phone = false,
  });

  /// 안내가 머무는 시간입니다.
  static const visibleFor = Duration(seconds: 8);

  final List<ShortHandedPlayer> players;

  /// 왜 이어 갈 수 없는지 한 줄로 적습니다.
  final String need;
  final VoidCallback onLobby;
  final bool phone;

  /// 정해진 인원이 다 있어야 하는 게임의 [need]입니다.
  static String needPlayers(int count) => GameLocale.select(
    ko: '$count명이 있어야 계속할 수 있어요',
    en: 'You need $count players to continue',
    zhHans: '需要 $count 人才能继续',
    zhHant: '需要 $count 人才能繼續',
  );

  @override
  State<GameShortHandedNotice> createState() => _GameShortHandedNoticeState();
}

class _GameShortHandedNoticeState extends State<GameShortHandedNotice> {
  late final Timer _timer;
  int _seconds = GameShortHandedNotice.visibleFor.inSeconds;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_seconds <= 1) {
        _finish();
      } else {
        setState(() => _seconds--);
      }
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  void _finish() {
    if (_done) return;
    _done = true;
    _timer.cancel();
    widget.onLobby();
  }

  String get _title {
    final left = widget.players.where((p) => p.left).toList();
    if (left.isEmpty) {
      return GameLocale.select(
        ko: '인원이 모자라요',
        en: 'Not enough players',
        zhHans: '人数不足',
        zhHant: '人數不足',
      );
    }
    final name = left.map((p) => p.nickname).join(', ');
    return GameLocale.select(
      ko: '$name님이 나갔어요',
      en: '$name left the game',
      zhHans: '$name离开了',
      zhHant: '$name離開了',
    );
  }

  @override
  Widget build(BuildContext context) =>
      widget.phone ? _phone(context) : _tablet(context);

  Widget _tablet(BuildContext context) => ColoredBox(
    color: ShortHandedColors.scrim,
    child: Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: _Rise(
            child: Container(
              constraints: const BoxConstraints(minWidth: 640),
              padding: const EdgeInsets.fromLTRB(52, 46, 52, 40),
              decoration: BoxDecoration(
                color: ShortHandedColors.card,
                borderRadius: BorderRadius.circular(40),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _faces(size: 110, gap: 20, name: 20, row: true),
                  const SizedBox(height: 30),
                  _text(_title, 42, ShortHandedColors.text, FontWeight.w900),
                  const SizedBox(height: 8),
                  _text(
                    widget.need,
                    20,
                    ShortHandedColors.muted,
                    FontWeight.w500,
                  ),
                  const SizedBox(height: 30),
                  _LobbyButton(seconds: _seconds, onPressed: _finish),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );

  Widget _phone(BuildContext context) => ColoredBox(
    color: ShortHandedColors.phone,
    child: SafeArea(
      child: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: SizedBox(
            width: 342,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _faces(size: 69, gap: 13, name: 15, row: false),
                const SizedBox(height: 26),
                _text(_title, 32, ShortHandedColors.text, FontWeight.w900),
                const SizedBox(height: 6),
                _text(
                  widget.need,
                  16,
                  ShortHandedColors.muted,
                  FontWeight.w500,
                ),
                const SizedBox(height: 24),
                Container(
                  height: 46,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  decoration: const ShapeDecoration(
                    color: ShortHandedColors.chip,
                    shape: StadiumBorder(),
                  ),
                  child: Center(
                    widthFactor: 1,
                    child: _text(
                      GameLocale.select(
                        ko: '$_seconds초 뒤 로비로 가요',
                        en: 'Back to the lobby in $_seconds',
                        zhHans: '$_seconds 秒后返回大厅',
                        zhHant: '$_seconds 秒後返回大廳',
                      ),
                      16,
                      ShortHandedColors.chipText,
                      FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  Widget _text(String text, double size, Color color, FontWeight weight) =>
      MosiText(
        text,
        textAlign: TextAlign.center,
        style: MosiFonts.sans(
          size: size,
          weight: weight,
          color: color,
          height: 1.3,
        ).copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
      );

  Widget _faces({
    required double size,
    required double gap,
    required double name,
    required bool row,
  }) {
    final faces = [
      for (final player in widget.players)
        SizedBox(
          width: size * 1.08,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _Face(player: player, size: size),
              SizedBox(height: size * .1),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: MosiText(
                  player.nickname,
                  maxLines: 1,
                  style: MosiFonts.sans(
                    size: name,
                    weight: FontWeight.w700,
                    color: player.left
                        ? ShortHandedColors.leftName
                        : ShortHandedColors.text,
                  ),
                ),
              ),
            ],
          ),
        ),
    ];
    return row
        ? Row(mainAxisSize: MainAxisSize.min, spacing: gap, children: faces)
        : Wrap(
            alignment: WrapAlignment.center,
            spacing: gap,
            runSpacing: gap,
            children: faces,
          );
  }
}

/// 아래에서 살짝 올라오며 나타납니다.
class _Rise extends StatelessWidget {
  const _Rise({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(
      begin: (MediaQuery.maybeDisableAnimationsOf(context) ?? false) ? 1 : 0,
      end: 1,
    ),
    duration: const Duration(milliseconds: 280),
    curve: Curves.easeOutCubic,
    builder: (_, value, child) => Opacity(
      opacity: value,
      child: Transform.translate(
        offset: Offset(0, 16 * (1 - value)),
        child: child,
      ),
    ),
    child: child,
  );
}

/// 나간 사람은 한 번 튀어 오른 뒤 흐려지고 나가기 표시가 붙습니다.
class _Face extends StatelessWidget {
  const _Face({required this.player, required this.size});
  final ShortHandedPlayer player;
  final double size;

  static const _gray = <double>[
    .299, .587, .114, 0, 0, //
    .299, .587, .114, 0, 0, //
    .299, .587, .114, 0, 0, //
    0, 0, 0, 1, 0,
  ];

  @override
  Widget build(BuildContext context) {
    if (!player.left) {
      return ShowPhoneFace(
        characterId: player.characterId,
        size: size,
        ring: ShortHandedColors.primary,
        ringWidth: size * .035,
      );
    }
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final face = ShowPhoneFace(
      characterId: player.characterId,
      size: size,
      ring: Colors.transparent,
      ringWidth: size * .035,
    );
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: still ? 1 : 0, end: 1),
      duration: const Duration(milliseconds: 1050),
      builder: (_, t, _) {
        final hop = math.sin((t / .6).clamp(0.0, 1.0) * math.pi);
        final gone = ((t - .35) / .4).clamp(0.0, 1.0);
        final badge = Curves.easeOutBack.transform(
          ((t - .6) / .4).clamp(0.0, 1.0),
        );
        return SizedBox.square(
          dimension: size,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Transform.translate(
                offset: Offset(0, -size * .08 * hop),
                child: Opacity(
                  opacity: 1 - .55 * gone,
                  child: gone < .5
                      ? face
                      : ColorFiltered(
                          colorFilter: const ColorFilter.matrix(_gray),
                          child: face,
                        ),
                ),
              ),
              Positioned(
                right: -size * .04,
                bottom: -size * .04,
                child: Transform.scale(
                  scale: badge,
                  child: Container(
                    width: size * .37,
                    height: size * .37,
                    decoration: BoxDecoration(
                      color: ShortHandedColors.badge,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: ShortHandedColors.card,
                        width: size * .03,
                      ),
                    ),
                    child: Icon(
                      Icons.logout_rounded,
                      size: size * .2,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _LobbyButton extends StatelessWidget {
  const _LobbyButton({required this.seconds, required this.onPressed});
  final int seconds;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final label = GameLocale.select(
      ko: '로비로 가기',
      en: 'Go to lobby',
      zhHans: '返回大厅',
      zhHant: '返回大廳',
    );
    final text = MosiFonts.sans(
      size: 23,
      weight: FontWeight.w900,
      color: Colors.white,
    );
    return MosiPressable(
      semanticLabel: label,
      onPressed: onPressed,
      builder: (_, pressed) => Opacity(
        opacity: pressed ? .8 : 1,
        child: Container(
          height: 70,
          padding: const EdgeInsets.only(left: 14, right: 34),
          decoration: ShapeDecoration(
            color: MosiColorTheme.of(
              context,
            ).pick(MosiColorRole.primary, ShortHandedColors.primary),
            shape: const StadiumBorder(),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox.square(
                dimension: 44,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Positioned.fill(
                      child: TweenAnimationBuilder<double>(
                        tween: Tween(
                          end:
                              seconds /
                              GameShortHandedNotice.visibleFor.inSeconds,
                        ),
                        duration: const Duration(seconds: 1),
                        builder: (_, value, _) => CircularProgressIndicator(
                          value: value,
                          strokeWidth: 4,
                          strokeCap: StrokeCap.round,
                          color: Colors.white,
                          backgroundColor: Colors.white24,
                        ),
                      ),
                    ),
                    MosiText('$seconds', style: text.copyWith(fontSize: 19)),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              MosiText(label, style: text),
            ],
          ),
        ),
      ),
    );
  }
}
