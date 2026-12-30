// [game_settings_dialog.dart] 는 태블릿 게임의 공통 설정 창을 구성하는 파일이다.
//
// - [Package] : 게임 공통 기반(모든 게임)
// - [Widget] : 소리, 함께하는 사람, 다시 시작·게임 끝내기를 한 화면에 둔 흰 판
//
// 색과 버튼은 [GameMenuStyle]을 씁니다. 게임마다 모양을 바꾸지 않습니다.

// ========================[ import ]==========================
import 'dart:async';
import 'dart:math' as math;

import 'package:game_kit/mosi_ui/mosi_alert.dart';
import 'package:flutter/material.dart';
import 'package:game_kit/localization/game_locale.dart';
import 'package:game_kit/models/game_room_context.dart';
import 'package:game_kit/mosi_ui/game_menu_style.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:game_kit/mosi_ui/mosi_pressable.dart';
import 'package:game_kit/mosi_ui/mosi_text.dart';
import 'package:game_kit/sound/providers/sound_provider.dart';
import 'package:game_kit/tablet/widgets/game_menu.dart';
import 'package:provider/provider.dart';

// ============================================================

/// 모든 태블릿 게임이 재사용하는 설정 화면입니다.
class TabletGameSettingsDialog extends StatelessWidget {
  const TabletGameSettingsDialog({
    super.key,
    required this.provider,
    this.onRestartGame,
    this.onEndGame,
  });

  /// 시안(1194×834) 안에서 판이 차지하는 크기입니다.
  static const design = Size(900, 630);

  final GameRoomContext provider;
  final VoidCallback? onRestartGame;
  final VoidCallback? onEndGame;

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.sizeOf(context);
    final scale = math.min(
      GameMenuStyle.tabletScale(screen),
      math.min(
        (screen.width - 32) / design.width,
        (screen.height - 32) / design.height,
      ),
    );
    return Center(
      child: Semantics(
        scopesRoute: true,
        namesRoute: true,
        explicitChildNodes: true,
        label: GameMenuCopy.settings,
        child: SizedBox.fromSize(
          size: design * scale,
          child: FittedBox(
            child: SizedBox.fromSize(
              size: design,
              child: Material(
                type: MaterialType.transparency,
                child: Container(
                  padding: const EdgeInsets.fromLTRB(38, 34, 38, 32),
                  decoration: BoxDecoration(
                    color: GameMenuStyle.surface,
                    borderRadius: BorderRadius.circular(36),
                    boxShadow: GameMenuStyle.raised(1.6),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _header(),
                      const SizedBox(height: 24),
                      Expanded(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Expanded(child: _SoundSettings()),
                            const SizedBox(width: 40),
                            Expanded(child: _RoomInfo(provider: provider)),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      _Actions(onRestart: onRestartGame, onEnd: onEndGame),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _header() {
    final code = provider.roomCode ?? '';
    return Row(
      children: [
        Expanded(
          child: MosiText(
            GameMenuCopy.settings,
            style: GameMenuStyle.text(
              32,
              weight: FontWeight.w900,
              height: 1.3,
              letterSpacing: -.8,
            ),
          ),
        ),
        if (code.isNotEmpty)
          Container(
            height: 44,
            padding: const EdgeInsets.symmetric(horizontal: 18),
            decoration: BoxDecoration(
              color: GameMenuStyle.panel,
              borderRadius: BorderRadius.circular(22),
            ),
            child: Row(
              children: [
                MosiText(
                  GameMenuCopy.roomCode,
                  style: GameMenuStyle.text(15, color: GameMenuStyle.muted),
                ),
                const SizedBox(width: 8),
                MosiText(
                  code,
                  style: GameMenuStyle.text(
                    18,
                    weight: FontWeight.w900,
                    letterSpacing: 2.5,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// 칸 제목 줄입니다.
class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title, {this.trailing});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 44,
    child: Row(
      children: [
        Expanded(
          child: MosiText(
            title,
            style: GameMenuStyle.text(18, weight: FontWeight.w900),
          ),
        ),
        ?trailing,
      ],
    ),
  );
}

/// 다시 시작·게임 끝내기는 한 번 더 물어본 뒤에 실행합니다.
class _Actions extends StatefulWidget {
  const _Actions({required this.onRestart, required this.onEnd});

  final VoidCallback? onRestart;
  final VoidCallback? onEnd;

  @override
  State<_Actions> createState() => _ActionsState();
}

class _ActionsState extends State<_Actions> {
  /// 확인을 기다리는 동작입니다.
  GameMenuGlyph? _asking;

  static String get _restart => GameLocale.select(
    ko: '다시 시작',
    en: 'Restart',
    zhHans: '重新开始',
    zhHant: '重新開始',
  );

  static String get _end => GameLocale.select(
    ko: '게임 끝내기',
    en: 'End game',
    zhHans: '结束游戏',
    zhHant: '結束遊戲',
  );

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 64,
    child: AnimatedSwitcher(
      duration: MosiMotion.of(context, MosiMotion.fade),
      child: switch (_asking) {
        null => _buttons(),
        final glyph => _confirm(glyph),
      },
    ),
  );

  Widget _buttons() => Row(
    key: const ValueKey('settings-actions'),
    children: [
      _RoundAction(
        glyph: GameMenuGlyph.restart,
        label: _restart,
        soft: GameMenuStyle.primarySoft,
        color: GameMenuStyle.primary,
        onPressed: widget.onRestart == null
            ? null
            : () => setState(() => _asking = GameMenuGlyph.restart),
      ),
      const SizedBox(width: 12),
      _RoundAction(
        glyph: GameMenuGlyph.stop,
        label: _end,
        soft: GameMenuStyle.dangerSoft,
        color: GameMenuStyle.danger,
        onPressed: widget.onEnd == null
            ? null
            : () => setState(() => _asking = GameMenuGlyph.stop),
      ),
      const Spacer(),
      SizedBox(
        width: 250,
        child: GameMenuButton(
          label: GameMenuCopy.resume,
          height: 64,
          radius: 32,
          fontSize: 18,
          shadow: true,
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
    ],
  );

  Widget _confirm(GameMenuGlyph glyph) {
    final ends = glyph == GameMenuGlyph.stop;
    final color = ends ? GameMenuStyle.danger : GameMenuStyle.primary;
    final action = ends ? widget.onEnd : widget.onRestart;
    return Row(
      key: ValueKey('settings-confirm-$glyph'),
      children: [
        _GlyphCircle(
          glyph: glyph,
          soft: ends ? GameMenuStyle.dangerSoft : GameMenuStyle.primarySoft,
          color: color,
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Semantics(
            liveRegion: true,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                MosiText(
                  ends
                      ? GameLocale.select(
                          ko: '게임을 끝낼까요?',
                          en: 'End the game?',
                          zhHans: '要结束游戏吗？',
                          zhHant: '要結束遊戲嗎？',
                        )
                      : GameLocale.select(
                          ko: '처음부터 다시 할까요?',
                          en: 'Start over?',
                          zhHans: '要从头开始吗？',
                          zhHant: '要從頭開始嗎？',
                        ),
                  maxLines: 1,
                  style: GameMenuStyle.text(19, weight: FontWeight.w900),
                ),
                MosiText(
                  ends
                      ? GameLocale.select(
                          ko: '모두 함께 로비로 돌아가요',
                          en: 'Everyone returns to the lobby',
                          zhHans: '所有人一起返回大厅',
                          zhHant: '所有人一起返回大廳',
                        )
                      : GameLocale.select(
                          ko: '지금 하던 판은 사라져요',
                          en: 'The current game will be lost',
                          zhHans: '当前这局将不会保留',
                          zhHant: '目前這局將不會保留',
                        ),
                  maxLines: 1,
                  style: GameMenuStyle.text(15, color: GameMenuStyle.muted),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 12),
        SizedBox(
          width: 100,
          child: GameMenuButton(
            label: GameLocale.select(
              ko: '취소',
              en: 'Cancel',
              zhHans: '取消',
              zhHant: '取消',
            ),
            height: 64,
            radius: 32,
            background: GameMenuStyle.surface,
            foreground: GameMenuStyle.muted,
            onPressed: () => setState(() => _asking = null),
          ),
        ),
        SizedBox(
          width: 180,
          child: GameMenuButton(
            label: ends
                ? GameLocale.select(
                    ko: '끝내기',
                    en: 'End',
                    zhHans: '结束',
                    zhHant: '結束',
                  )
                : _restart,
            height: 64,
            radius: 32,
            fontSize: 18,
            background: color,
            onPressed: action == null
                ? null
                : () {
                    Navigator.of(context).pop();
                    action();
                  },
          ),
        ),
      ],
    );
  }
}

class _GlyphCircle extends StatelessWidget {
  const _GlyphCircle({
    required this.glyph,
    required this.soft,
    required this.color,
  });

  final GameMenuGlyph glyph;
  final Color soft;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: 48,
    height: 48,
    alignment: Alignment.center,
    decoration: BoxDecoration(shape: BoxShape.circle, color: soft),
    child: GameMenuIcon(glyph, color: color),
  );
}

/// 동그란 그림이 붙은 알약 모양 버튼입니다.
class _RoundAction extends StatelessWidget {
  const _RoundAction({
    required this.glyph,
    required this.label,
    required this.soft,
    required this.color,
    required this.onPressed,
  });

  final GameMenuGlyph glyph;
  final String label;
  final Color soft;
  final Color color;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => MosiPressable(
    semanticLabel: label,
    onPressed: onPressed,
    builder: (_, pressed) => AnimatedScale(
      scale: pressed ? .96 : 1,
      duration: MosiMotion.press,
      child: Opacity(
        opacity: onPressed == null ? .45 : 1,
        child: Container(
          height: 64,
          padding: const EdgeInsets.fromLTRB(8, 0, 24, 0),
          decoration: BoxDecoration(
            color: GameMenuStyle.surface,
            borderRadius: BorderRadius.circular(32),
            border: Border.all(color: GameMenuStyle.line, width: 2),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _GlyphCircle(glyph: glyph, soft: soft, color: color),
              const SizedBox(width: 12),
              MosiText(
                label,
                style: GameMenuStyle.text(17, weight: FontWeight.w700),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _RoomInfo extends StatefulWidget {
  const _RoomInfo({required this.provider});

  final GameRoomContext provider;

  @override
  State<_RoomInfo> createState() => _RoomInfoState();
}

/// 내보내기는 두 번 눌러 확정하고, 처리 중 표시 → 줄이 접히며 사라짐 → 아래
/// 안내 순서로 보여 줍니다. 서버 목록이 먼저 갱신돼도 사라지는 줄은 마지막
/// 모습을 잠깐 유지해 갑자기 튀지 않게 합니다.
class _RoomInfoState extends State<_RoomInfo> {
  static const _confirmWindow = Duration(seconds: 3);
  static const _collapseDuration = Duration(milliseconds: 320);

  /// 한 번 눌러 확인을 기다리는 사람입니다.
  String? _confirmUid;
  Timer? _confirmTimer;

  /// 서버 처리를 기다리는 사람들입니다.
  final Set<String> _pendingUids = {};

  /// 내보내기가 끝나 접히는 중인 줄입니다. 목록에서 빠져도 이 모습으로 접힙니다.
  final Map<String, GameRoomPlayer> _leaving = {};

  /// 접히기가 끝나 더 이상 그리지 않는 사람들입니다.
  final Set<String> _gone = {};

  /// 마지막으로 본 순서입니다. 목록에서 빠진 줄을 원래 자리에 접기 위해 씁니다.
  List<GameRoomPlayer> _lastPlayers = const [];

  @override
  void dispose() {
    _confirmTimer?.cancel();
    super.dispose();
  }

  void _tapRemove(GameRoomPlayer player) {
    if (_pendingUids.contains(player.uid) || _leaving.containsKey(player.uid)) {
      return;
    }
    if (_confirmUid != player.uid) {
      _confirmTimer?.cancel();
      setState(() => _confirmUid = player.uid);
      _confirmTimer = Timer(_confirmWindow, () {
        if (mounted) setState(() => _confirmUid = null);
      });
      return;
    }
    _confirmTimer?.cancel();
    setState(() {
      _confirmUid = null;
      _pendingUids.add(player.uid);
    });
    unawaited(_remove(player));
  }

  Future<void> _remove(GameRoomPlayer player) async {
    final ok = await widget.provider.removePlayer(player.uid);
    if (!mounted) return;
    setState(() {
      _pendingUids.remove(player.uid);
      if (ok) _leaving[player.uid] = player;
    });
    if (!ok) {
      _showNotice(
        GameLocale.select(
          ko: '${player.nickname}님을 내보내지 못했어요. 다시 눌러 주세요.',
          en: "Couldn't remove ${player.nickname}. Try again.",
          zhHans: '未能移除 ${player.nickname}，请重试。',
          zhHant: '未能移除 ${player.nickname}，請重試。',
        ),
        error: true,
      );
      return;
    }
    _showNotice(
      GameLocale.select(
        ko: '${player.nickname}님을 내보냈어요',
        en: '${player.nickname} was removed',
        zhHans: '已移除 ${player.nickname}',
        zhHant: '已移除 ${player.nickname}',
      ),
    );
    await Future<void>.delayed(_collapseDuration);
    if (!mounted) return;
    setState(() {
      _leaving.remove(player.uid);
      _gone.add(player.uid);
    });
  }

  void _showNotice(String text, {bool error = false}) => MosiAlert.show(
    context,
    text,
    kind: error ? MosiAlertKind.failed : MosiAlertKind.done,
  );

  /// 서버 목록에 접히는 중인 줄을 원래 자리로 끼워 넣은 표시용 목록입니다.
  List<GameRoomPlayer> _displayPlayers(List<GameRoomPlayer> live) {
    final liveUids = {for (final player in live) player.uid};
    // 다시 들어온 사람은 숨김 목록에서 뺍니다.
    _gone.removeWhere(liveUids.contains);
    final result = <GameRoomPlayer>[];
    var liveIndex = 0;
    for (final previous in _lastPlayers) {
      if (liveUids.contains(previous.uid)) {
        while (liveIndex < live.length) {
          final player = live[liveIndex++];
          result.add(player);
          if (player.uid == previous.uid) break;
        }
      } else if (_leaving.containsKey(previous.uid)) {
        result.add(_leaving[previous.uid]!);
      }
    }
    while (liveIndex < live.length) {
      result.add(live[liveIndex++]);
    }
    return [
      for (final player in result)
        if (!_gone.contains(player.uid)) player,
    ];
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.provider,
    builder: (context, _) {
      final live = widget.provider.players;
      final players = _displayPlayers(live);
      _lastPlayers = players;
      final count = live
          .where((p) => !_leaving.containsKey(p.uid) && !_gone.contains(p.uid))
          .length;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _SectionTitle(
            GameLocale.select(
              ko: '함께하는 사람',
              en: 'Players',
              zhHans: '一起玩的人',
              zhHant: '一起玩的人',
            ),
            trailing: MosiText(
              GameLocale.select(
                ko: '$count명',
                en: '$count',
                zhHans: '$count 人',
                zhHant: '$count 人',
              ),
              style: GameMenuStyle.text(15, color: GameMenuStyle.muted),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.only(top: 6),
              children: [
                for (final player in players)
                  _GamePlayerRow(
                    key: ValueKey('settings-player-${player.uid}'),
                    player: player,
                    confirming: _confirmUid == player.uid,
                    pending: _pendingUids.contains(player.uid),
                    leaving: _leaving.containsKey(player.uid),
                    collapseDuration: _collapseDuration,
                    onRemove: () => _tapRemove(player),
                  ),
              ],
            ),
          ),
        ],
      );
    },
  );
}

/// 설정 창의 참가자 한 줄입니다. 내보내면 접히며 사라집니다.
class _GamePlayerRow extends StatelessWidget {
  const _GamePlayerRow({
    super.key,
    required this.player,
    required this.confirming,
    required this.pending,
    required this.leaving,
    required this.collapseDuration,
    required this.onRemove,
  });

  final GameRoomPlayer player;
  final bool confirming;
  final bool pending;
  final bool leaving;
  final Duration collapseDuration;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final connected = player.isConnected;
    return AnimatedSize(
      duration: collapseDuration,
      curve: Curves.easeInCubic,
      alignment: Alignment.topCenter,
      child: leaving
          ? const SizedBox(width: double.infinity)
          : AnimatedOpacity(
              duration: MosiMotion.state,
              opacity: pending ? .55 : 1,
              child: SizedBox(
                height: 66,
                child: Row(
                  children: [
                    Opacity(
                      opacity: connected ? 1 : .45,
                      child: Container(
                        width: 48,
                        height: 48,
                        alignment: Alignment.center,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: GameMenuStyle.primarySoft,
                        ),
                        child: MosiFace(
                          characterId: player.characterId,
                          size: 42,
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          MosiText(
                            player.nickname,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GameMenuStyle.text(
                              17,
                              weight: FontWeight.w700,
                            ),
                          ),
                          MosiText(
                            connected
                                ? '연결됨'.localized
                                : GameLocale.select(
                                    ko: '연결이 끊겼어요. 자리를 맡아 둘게요',
                                    en: 'Disconnected. Seat is saved',
                                    zhHans: '连接已断开，座位会保留',
                                    zhHant: '連線已中斷，座位會保留',
                                  ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GameMenuStyle.text(
                              14,
                              color: connected
                                  ? GameMenuStyle.muted
                                  : GameMenuStyle.dangerText,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    _RemoveButton(
                      nickname: player.nickname,
                      confirming: confirming,
                      pending: pending,
                      onTap: onRemove,
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}

/// 첫 번째는 '내보낼까요?'로 바뀌고, 두 번째에 실제로 내보냅니다.
class _RemoveButton extends StatelessWidget {
  const _RemoveButton({
    required this.nickname,
    required this.confirming,
    required this.pending,
    required this.onTap,
  });

  final String nickname;
  final bool confirming;
  final bool pending;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => MosiPressable(
    semanticLabel: confirming
        ? GameLocale.select(
            ko: '$nickname 내보내기 확인',
            en: 'Confirm removing $nickname',
            zhHans: '确认移除 $nickname',
            zhHant: '確認移除 $nickname',
          )
        : GameLocale.select(
            ko: '$nickname 내보내기',
            en: 'Remove $nickname',
            zhHans: '移除 $nickname',
            zhHant: '移除 $nickname',
          ),
    onPressed: pending ? null : onTap,
    builder: (_, pressed) => AnimatedContainer(
      duration: MosiMotion.state,
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: confirming
            ? GameMenuStyle.danger
            : pressed
            ? GameMenuStyle.panel
            : GameMenuStyle.surface,
        borderRadius: BorderRadius.circular(14),
      ),
      child: pending
          ? const MosiLoadingDots(color: GameMenuStyle.danger, size: 5)
          : MosiText(
              confirming
                  ? GameLocale.select(
                      ko: '내보낼까요?',
                      en: 'Remove?',
                      zhHans: '确认移除？',
                      zhHant: '確認移除？',
                    )
                  : GameLocale.select(
                      ko: '내보내기',
                      en: 'Remove',
                      zhHans: '移除',
                      zhHant: '移除',
                    ),
              maxLines: 1,
              style: GameMenuStyle.text(
                15,
                weight: FontWeight.w700,
                color: confirming ? GameMenuStyle.surface : GameMenuStyle.muted,
              ),
            ),
    ),
  );
}

// 창을 닫아도 같은 사운드 인스턴스의 복원값을 유지합니다.
// weak key이므로 provider가 사라지면 복원값도 정리됩니다.
final _volumeBeforeMute = Expando<double>('settings mute volume');

class _SoundSettings extends StatelessWidget {
  const _SoundSettings();

  void _toggleMute(SoundProvider sound) {
    if (sound.masterVolume == 0) {
      sound.setMasterVolume(_volumeBeforeMute[sound] ?? 50);
      return;
    }
    _volumeBeforeMute[sound] = sound.masterVolume;
    sound.setMasterVolume(0);
  }

  @override
  Widget build(BuildContext context) {
    final sound = context.watch<SoundProvider>();
    final muted = sound.masterVolume == 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SectionTitle(
          GameLocale.select(ko: '소리', en: 'Sound', zhHans: '声音', zhHant: '聲音'),
          trailing: SizedBox(
            height: 44,
            child: GameMenuButton(
              label: muted
                  ? '소리 다시 켜기'.localized
                  : GameLocale.select(
                      ko: '모두 끄기',
                      en: 'Mute all',
                      zhHans: '全部静音',
                      zhHant: '全部靜音',
                    ),
              height: 44,
              radius: 14,
              fontSize: 15,
              padding: 2,
              background: GameMenuStyle.surface,
              foreground: GameMenuStyle.primaryDeep,
              onPressed: () => _toggleMute(sound),
            ),
          ),
        ),
        for (final (title, value, onChanged) in [
          ('전체'.localized, sound.masterVolume, sound.setMasterVolume),
          (
            GameLocale.select(
              ko: '효과음',
              en: 'Effects',
              zhHans: '音效',
              zhHant: '音效',
            ),
            sound.effectVolume,
            sound.setEffectVolume,
          ),
          (
            GameLocale.select(
              ko: '배경음악',
              en: 'Music',
              zhHans: '背景音乐',
              zhHant: '背景音樂',
            ),
            sound.bgmVolume,
            sound.setBgmVolume,
          ),
        ])
          _SoundSlider(
            title: title,
            value: value,
            onChanged: onChanged,
            dim: muted,
          ),
      ],
    );
  }
}

class _SoundSlider extends StatelessWidget {
  const _SoundSlider({
    required this.title,
    required this.value,
    required this.onChanged,
    required this.dim,
  });

  final String title;
  final double value;
  final ValueChanged<double> onChanged;

  /// 전체 소리를 꺼 두면 손잡이를 흐리게 그립니다.
  final bool dim;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 14),
    child: Column(
      children: [
        Row(
          children: [
            Expanded(
              child: MosiText(
                title,
                style: GameMenuStyle.text(17, weight: FontWeight.w700),
              ),
            ),
            MosiText(
              value.round() == 0
                  ? GameLocale.select(
                      ko: '꺼짐',
                      en: 'Off',
                      zhHans: '关闭',
                      zhHant: '關閉',
                    )
                  : '${value.round()}%',
              style: GameMenuStyle.text(
                17,
                weight: FontWeight.w700,
                color: GameMenuStyle.muted,
              ),
            ),
          ],
        ),
        Opacity(
          opacity: dim ? .5 : 1,
          child: SizedBox(
            height: 44,
            child: SliderTheme(
              data: SliderTheme.of(context).copyWith(
                trackHeight: 10,
                activeTrackColor: GameMenuStyle.primary,
                inactiveTrackColor: GameMenuStyle.track,
                thumbColor: GameMenuStyle.surface,
                overlayColor: GameMenuStyle.primary.withValues(alpha: .12),
                thumbShape: const RoundSliderThumbShape(
                  enabledThumbRadius: 14,
                  elevation: 3,
                  pressedElevation: 5,
                ),
                overlayShape: const RoundSliderOverlayShape(overlayRadius: 22),
                trackShape: const _FullWidthTrack(),
              ),
              child: Semantics(
                label: title,
                child: Slider(
                  value: value.clamp(0, 100),
                  max: 100,
                  onChanged: onChanged,
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

/// 양끝이 글자 줄과 나란한 손잡이 길입니다.
class _FullWidthTrack extends RoundedRectSliderTrackShape {
  const _FullWidthTrack();

  @override
  Rect getPreferredRect({
    required RenderBox parentBox,
    Offset offset = Offset.zero,
    required SliderThemeData sliderTheme,
    bool isEnabled = false,
    bool isDiscrete = false,
  }) {
    const inset = 6.0;
    final height = sliderTheme.trackHeight!;
    return Rect.fromLTWH(
      offset.dx + inset,
      offset.dy + (parentBox.size.height - height) / 2,
      parentBox.size.width - inset * 2,
      height,
    );
  }
}
