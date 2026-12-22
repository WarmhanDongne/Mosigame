import 'package:project00/platform/theme/platform_ui_effects.dart';
import 'dart:async';
import 'dart:math' as math;
import 'package:project00/platform/theme/platform_ui_dimensions.dart';
import 'package:project00/platform/theme/platform_paints.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:game_kit/core/constants/room_character.dart';
import 'package:game_kit/firebase/firebase_backend.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:game_kit/mosi_ui/mosi_pressable.dart';
import 'package:game_kit/localization/game_locale.dart';
import 'package:project00/platform/auth/models/nickname_policy.dart';
import 'package:project00/platform/auth/widgets/auth_design.dart';
import 'package:project00/platform/home/phone/screens/phone_room_waiting.dart';
import 'package:project00/platform/home/phone/widgets/phone_flow_transition.dart';
import 'package:project00/platform/home/room/models/room_player.dart';
import 'package:project00/platform/home/room/providers/room_provider.dart';
import 'package:project00/platform/profile/providers/profile_update_controller.dart';
import 'package:project00/platform/theme/seasonal_theme_art.dart';
import 'package:project00/platform/theme/special_day_theme_widgets.dart';

/// 닉네임·캐릭터 선택 화면의 시즌 배경입니다.
///
/// 시즌 원본 사진과 눈·전구 연출만 사용하며 별도 점 격자는 덧씌우지 않습니다.
class PhoneRoomNicknameBackground extends StatelessWidget {
  const PhoneRoomNicknameBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) =>
      SeasonalScene(scene: 'lobby', phone: true, child: child);
}

//=======================닉네임과 방 캐릭터 설정==============================
class PhoneRoomNickname extends StatefulWidget {
  const PhoneRoomNickname({
    super.key,
    required this.roomCode,
    required this.provider,
    this.analyticsSource = 'unknown',
  });

  final String roomCode;
  final String analyticsSource;
  final RoomProvider provider;

  @override
  State<PhoneRoomNickname> createState() => _PhoneRoomNicknameState();
}

const _roomNicknameMaxLength = 10;

enum _NicknameFieldStatus { empty, typing, available, duplicate, invalid }

class _PhoneRoomNicknameState extends State<PhoneRoomNickname> {
  late final TextEditingController _nicknameController;
  final FocusNode _nicknameFocus = FocusNode();
  String? _selectedCharacterId;

  /// 닉네임 칸 오류가 날 때마다 바뀌어 그 칸만 흔듭니다(로비 연출 10번).
  int _nicknameShake = 0;
  bool _isOpeningWaitingRoom = false;

  RoomProvider get _roomProvider => widget.provider;

  @override
  void initState() {
    super.initState();
    final user = FirebaseBackend.auth.currentUser;
    _selectedCharacterId = ProfileUpdateController.instance.characterIdFor(
      user?.uid,
    );
    final pendingNickname = ProfileUpdateController.instance
        .pendingFor(user?.uid)
        ?.nickname
        .trim();
    final nickname = pendingNickname?.isNotEmpty == true
        ? pendingNickname!
        : (user?.displayName?.trim().isNotEmpty == true
              ? user!.displayName!.trim()
              : user?.email?.split('@').first ?? '사용자');
    _nicknameController = TextEditingController(text: nickname);
    unawaited(
      ProfileUpdateController.instance.ensureLoaded(user?.uid).then((_) {
        if (!mounted) return;
        setState(() {
          _selectedCharacterId = ProfileUpdateController.instance
              .characterIdFor(user?.uid);
        });
      }),
    );
    _nicknameFocus.addListener(_handleNicknameFocus);
    _roomProvider.addListener(_handleRoomUpdate);
    _roomProvider.listenRoomPreview(widget.roomCode);
  }

  void _handleRoomUpdate() {
    if (!_roomProvider.roomPreviewReady) {
      if (mounted) setState(() {});
      return;
    }
    // 입장 요청 중에는 참가자 미리보기가 갱신되어도 사용자가 고른 캐릭터를
    // 자동으로 바꾸지 않습니다. 서버 거절 뒤 사용자가 직접 다시 고릅니다.
    if (_isOpeningWaitingRoom) {
      if (mounted) setState(() {});
      return;
    }
    // 이미 고른 캐릭터는 다른 참가자와 충돌해도 자동으로 바꾸지 않습니다.
    // 입장 버튼에서 충돌을 안내하고 사용자가 직접 다시 고르게 합니다.
    if (_selectedCharacterId != null) {
      if (mounted) setState(() {});
      return;
    }
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _roomProvider.removeListener(_handleRoomUpdate);
    _roomProvider.stopRoomPreview();
    _nicknameFocus.removeListener(_handleNicknameFocus);
    _nicknameFocus.dispose();
    _nicknameController.dispose();
    super.dispose();
  }

  void _handleNicknameFocus() {
    if (mounted) setState(() {});
  }

  _NicknameFieldStatus _nicknameStatus({
    required String nickname,
    required bool duplicate,
  }) {
    if (nickname.isEmpty) return _NicknameFieldStatus.empty;
    if (nickname == '나' || nickname.runes.length < nicknameMinLength) {
      return _nicknameFocus.hasFocus
          ? _NicknameFieldStatus.typing
          : _NicknameFieldStatus.invalid;
    }
    if (duplicate) return _NicknameFieldStatus.duplicate;
    return _nicknameFocus.hasFocus
        ? _NicknameFieldStatus.typing
        : _NicknameFieldStatus.available;
  }

  /// 계정 프로필에 저장된 닉네임·프로필 이미지를 그대로 방에 전달합니다.
  Future<void> _joinRoomWithNickname() async {
    FocusScope.of(context).unfocus();
    final nickname = _nicknameController.text.trim();
    final characterId = ProfileUpdateController.instance.characterIdFor(
      FirebaseBackend.auth.currentUser?.uid,
    );
    if (nickname.isEmpty) {
      _roomProvider.errorMessage = GameLocale.select(
        ko: '닉네임을 입력해주세요.',
        en: 'Enter a nickname.',
        zhHans: '请输入昵称。',
        zhHant: '請輸入暱稱。',
      );
      setState(() => _nicknameShake++);
      return;
    }
    if (nickname == '나') {
      _roomProvider.errorMessage = GameLocale.select(
        ko: '닉네임으로 “나”는 사용할 수 없어요.',
        en: '“Me” cannot be used as a nickname.',
        zhHans: '不能使用“我”作为昵称。',
        zhHant: '不能使用「我」作為暱稱。',
      );
      setState(() => _nicknameShake++);
      return;
    }
    if (nickname.runes.length > _roomNicknameMaxLength) {
      _roomProvider.errorMessage = GameLocale.select(
        ko: '닉네임은 $_roomNicknameMaxLength자 이하로 입력해주세요.',
        en: 'Use no more than $_roomNicknameMaxLength characters.',
        zhHans: '昵称不得超过 $_roomNicknameMaxLength 个字符。',
        zhHant: '暱稱不得超過 $_roomNicknameMaxLength 個字元。',
      );
      setState(() => _nicknameShake++);
      return;
    }
    if (_isOpeningWaitingRoom) return;
    setState(() => _isOpeningWaitingRoom = true);

    final joined = await _roomProvider.joinRoom(
      widget.roomCode,
      nickname,
      characterId: characterId,
      analyticsSource: widget.analyticsSource,
    );
    if (!mounted) return;
    if (!joined) {
      setState(() => _isOpeningWaitingRoom = false);
      return;
    }

    await Navigator.push(
      context,
      PhoneFlowRoute<void>(
        builder: (_) => PhoneRoomWaiting(provider: _roomProvider),
      ),
    );
    if (!mounted) return;
    setState(() => _isOpeningWaitingRoom = false);

    final route = ModalRoute.of(context);
    if (route == null || !route.isCurrent) return;
    if (!_roomProvider.isInRoom) Navigator.of(context).pop();
  }

  Future<void> _cancelSetup() async {
    if (_roomProvider.isLoading) return;
    _roomProvider.stopRoomPreview();
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _roomProvider,
      builder: (context, _) {
        final violet = context.mosiColor(MosiColors.violet);
        final white = context.mosiColor(MosiColors.white);
        final bottomInset = MediaQuery.paddingOf(context).bottom;
        final nickname = _nicknameController.text.trim();
        final profileCharacterId = ProfileUpdateController.instance
            .characterIdFor(FirebaseBackend.auth.currentUser?.uid);
        final nicknameTaken = false;
        final nicknameStatus = _nicknameStatus(
          nickname: nickname,
          duplicate: nicknameTaken,
        );
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle.light,
          child: Scaffold(
            backgroundColor: SpecialDayThemeScope.of(context).enabled
                ? Colors.transparent
                : violet,
            body: PhoneRoomNicknameBackground(
              child: SafeArea(
                bottom: false,
                child: Column(
                  children: [
                    _JoinHeader(
                      roomCode: widget.roomCode,
                      players: _roomProvider.players,
                      checking: !_roomProvider.roomPreviewReady,
                      onBack: _cancelSetup,
                    ),
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(18, 2, 18, 16),
                        child: Align(
                          alignment: Alignment.topCenter,
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 480),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                  GameLocale.select(
                                    ko: '프로필 확인',
                                    en: 'Check your profile',
                                    zhHans: '确认个人资料',
                                    zhHant: '確認個人資料',
                                  ),
                                  style: TextStyle(
                                    fontFamily:
                                        'packages/${MosiFonts.package}'
                                        '/${MosiFonts.logo}',
                                    fontSize: PlatformUiDimensions.text26,
                                    height: 1.2,
                                    color: white,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                MosiBalancedText(
                                  GameLocale.select(
                                    ko: '프로필에서 정한 닉네임과 이미지를 이 방과 게임에 그대로 사용해요.',
                                    en: 'Your saved nickname and profile image are used in this room and game.',
                                    zhHans: '此房间和游戏会使用你保存的昵称和个人资料图片。',
                                    zhHant: '此房間和遊戲會使用你儲存的暱稱和個人資料圖片。',
                                  ),
                                  maxLines: 3,
                                  style: MosiFonts.sans(
                                    size: PlatformUiDimensions.text12_5,
                                    color: PlatformPaints.resolve(
                                      MosiColorTheme.of(context),
                                      PlatformPaints.whiteAlphaD9,
                                    ),
                                    height: 1.45,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                MosiShake(
                                  trigger: _nicknameShake == 0
                                      ? null
                                      : _nicknameShake,
                                  child: _nicknameField(
                                    nickname: nickname,
                                    status: nicknameStatus,
                                  ),
                                ),
                                const SizedBox(height: 18),
                                _ProfileSummaryCard(
                                  nickname: nickname,
                                  characterId: profileCharacterId,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    PhoneRoomNicknameFooter(
                      bottomInset: bottomInset,
                      opening: _isOpeningWaitingRoom,
                      errorMessage: _roomProvider.errorMessage,
                      enabled: _selectedCharacterId != null,
                      onPressed: _joinRoomWithNickname,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  /// 흰 닉네임 칸입니다. 오른쪽 끝에서 쓸 수 있는지 바로 알려 줍니다.
  Widget _nicknameField({
    required String nickname,
    required _NicknameFieldStatus status,
  }) {
    final white = context.mosiColor(MosiColors.white);
    final navy = context.mosiColor(MosiColors.navy);
    final ink = context.mosiColor(MosiColors.ink);
    final red = context.mosiColor(MosiColors.red);
    final muted = context.mosiColor(MosiColors.muted);
    final invalid = status == _NicknameFieldStatus.invalid;
    final taken = status == _NicknameFieldStatus.duplicate;
    return Container(
      height: 58,
      padding: const EdgeInsets.only(left: 14, right: 10),
      decoration: BoxDecoration(
        color: white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: invalid || taken ? red : ink, width: 3),
        boxShadow: [
          BoxShadow(color: navy, offset: PlatformUiEffects.shadow0x5),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _nicknameController,
              focusNode: _nicknameFocus,
              readOnly: true,
              maxLength: _roomNicknameMaxLength,
              inputFormatters: [
                LengthLimitingTextInputFormatter(_roomNicknameMaxLength),
              ],
              style: MosiFonts.sans(
                size: PlatformUiDimensions.text20,
                weight: FontWeight.w800,
                color: navy,
              ),
              // 앱 테마의 입력칸 테두리(눌렀을 때 생기는 네모 선)를 모두 끕니다.
              // 바깥 흰 칸이 테두리 역할을 합니다.
              decoration: InputDecoration(
                isCollapsed: true,
                filled: false,
                contentPadding: EdgeInsets.zero,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                disabledBorder: InputBorder.none,
                errorBorder: InputBorder.none,
                focusedErrorBorder: InputBorder.none,
                counterText: '',
                hintText: GameLocale.select(
                  ko: '닉네임 · 최대 $_roomNicknameMaxLength자',
                  en: 'Nickname · up to $_roomNicknameMaxLength characters',
                  zhHans: '昵称 · 最多 $_roomNicknameMaxLength 个字符',
                  zhHant: '暱稱 · 最多 $_roomNicknameMaxLength 個字元',
                ),
                hintStyle: MosiFonts.sans(
                  size: PlatformUiDimensions.text15,
                  color: muted,
                ),
              ),
            ),
          ),
          AnimatedSwitcher(
            duration: MosiMotion.fade,
            transitionBuilder: (child, animation) =>
                ScaleTransition(scale: animation, child: child),
            child: switch (status) {
              _NicknameFieldStatus.empty => const SizedBox(
                key: ValueKey('nickname-status-empty'),
                width: 28,
              ),
              _NicknameFieldStatus.typing => _NicknameCountBadge(
                key: const ValueKey('nickname-count'),
                count: nickname.runes.length,
              ),
              _NicknameFieldStatus.available => const _NicknameOkBadge(
                key: ValueKey('nickname-ok'),
              ),
              _NicknameFieldStatus.duplicate => const _NicknameTakenBadge(
                key: ValueKey('nickname-taken'),
              ),
              _NicknameFieldStatus.invalid => const _NicknameInvalidBadge(
                key: ValueKey('nickname-invalid'),
              ),
            },
          ),
        ],
      ),
    );
  }
}

/// 같은 이름을 이미 쓰고 있을 때 체크 자리에 들어서는 분홍 알약입니다.
class _NicknameTakenBadge extends StatelessWidget {
  const _NicknameTakenBadge({super.key});

  @override
  Widget build(BuildContext context) {
    final label = GameLocale.select(
      ko: '이미 있어요',
      en: 'Taken',
      zhHans: '已被使用',
      zhHant: '已被使用',
    );
    return Semantics(
      label: label,
      excludeSemantics: true,
      child: Container(
        height: 28,
        padding: const EdgeInsets.symmetric(horizontal: 11),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: PlatformPaints.resolve(
            MosiColorTheme.of(context),
            PlatformPaints.roomDangerSoft,
          ),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: PlatformPaints.resolve(
              MosiColorTheme.of(context),
              MosiColors.ink,
            ),
            width: 2.5,
          ),
        ),
        child: Text(
          label,
          style: MosiFonts.sans(
            size: PlatformUiDimensions.text12_5,
            weight: FontWeight.w800,
            color: PlatformPaints.resolve(
              MosiColorTheme.of(context),
              PlatformPaints.profileDanger,
            ),
          ),
        ),
      ),
    );
  }
}

/// 입력 중인 닉네임 길이를 보여 주는 오른쪽 카운터입니다.
class _NicknameCountBadge extends StatelessWidget {
  const _NicknameCountBadge({super.key, required this.count});

  final int count;

  @override
  Widget build(BuildContext context) => Text(
    '$count/$_roomNicknameMaxLength',
    key: const ValueKey('nickname-count-label'),
    style: MosiFonts.grotesk(
      size: PlatformUiDimensions.text13,
      color: PlatformPaints.resolve(
        MosiColorTheme.of(context),
        MosiColors.muted,
      ),
      weight: FontWeight.w700,
    ),
  );
}

/// 사용할 수 없는 닉네임에 표시하는 X 배지입니다.
class _NicknameInvalidBadge extends StatelessWidget {
  const _NicknameInvalidBadge({super.key});

  @override
  Widget build(BuildContext context) => Semantics(
    label: GameLocale.select(
      ko: '사용할 수 없는 닉네임',
      en: 'Nickname unavailable',
      zhHans: '昵称不可用',
      zhHant: '暱稱不可用',
    ),
    excludeSemantics: true,
    child: Container(
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        color: PlatformPaints.resolve(
          MosiColorTheme.of(context),
          MosiColors.red,
        ),
        shape: BoxShape.circle,
        border: Border.all(
          color: PlatformPaints.resolve(
            MosiColorTheme.of(context),
            MosiColors.ink,
          ),
          width: 2.5,
        ),
      ),
      child: Icon(
        Icons.close_rounded,
        size: 18,
        color: PlatformPaints.resolve(
          MosiColorTheme.of(context),
          MosiColors.white,
        ),
        weight: 800,
      ),
    ),
  );
}

/// 닉네임을 쓸 수 있을 때 칸 오른쪽에 붙는 초록 체크 배지입니다.
class _NicknameOkBadge extends StatelessWidget {
  const _NicknameOkBadge({super.key});

  @override
  Widget build(BuildContext context) => Semantics(
    label: GameLocale.select(
      ko: '사용 가능한 닉네임',
      en: 'Nickname available',
      zhHans: '昵称可用',
      zhHant: '暱稱可用',
    ),
    excludeSemantics: true,
    child: Container(
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        color: PlatformPaints.resolve(
          MosiColorTheme.of(context),
          PlatformPaints.roomSuccess,
        ),
        shape: BoxShape.circle,
        border: Border.all(
          color: PlatformPaints.resolve(
            MosiColorTheme.of(context),
            MosiColors.ink,
          ),
          width: 2.5,
        ),
        boxShadow: [
          BoxShadow(
            color: PlatformPaints.resolve(
              MosiColorTheme.of(context),
              MosiColors.navy,
            ),
            offset: PlatformUiEffects.shadow0x2,
          ),
        ],
      ),
      child: Icon(
        Icons.check_rounded,
        size: 18,
        color: PlatformPaints.resolve(
          MosiColorTheme.of(context),
          MosiColors.white,
        ),
        weight: 800,
      ),
    ),
  );
}

/// 보라 바탕 위 뒤로가기 · 제목 · 이미 들어온 사람 얼굴입니다.
class _JoinHeader extends StatelessWidget {
  const _JoinHeader({
    required this.roomCode,
    required this.players,
    required this.checking,
    required this.onBack,
  });

  final String roomCode;
  final List<RoomPlayer> players;
  final bool checking;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final faces = players.take(4).toList(growable: false);
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 14),
      child: Row(
        children: [
          Semantics(
            button: true,
            label: '뒤로'.localized,
            child: GestureDetector(
              onTap: onBack,
              child: Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: PlatformPaints.resolve(
                    MosiColorTheme.of(context),
                    PlatformPaints.whiteAlpha26,
                  ),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: PlatformPaints.resolve(
                      MosiColorTheme.of(context),
                      PlatformPaints.whiteAlpha80,
                    ),
                    width: 2,
                  ),
                ),
                child: Icon(
                  Icons.arrow_back_ios_new_rounded,
                  size: 17,
                  color: PlatformPaints.resolve(
                    MosiColorTheme.of(context),
                    MosiColors.white,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          // 어느 방에 들어가는 중인지 코드로 보여 줍니다.
          Semantics(
            label: GameLocale.select(
              ko: '방 코드 ${roomCode.split('').join(' ')}',
              en: 'Room code ${roomCode.split('').join(' ')}',
              zhHans: '房间码 ${roomCode.split('').join(' ')}',
              zhHant: '房間碼 ${roomCode.split('').join(' ')}',
            ),
            excludeSemantics: true,
            child: Container(
              padding: const EdgeInsets.fromLTRB(9, 5, 12, 5),
              decoration: BoxDecoration(
                color: PlatformPaints.resolve(
                  MosiColorTheme.of(context),
                  PlatformPaints.blackAlpha33,
                ),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    GameLocale.select(
                      ko: '방',
                      en: 'ROOM',
                      zhHans: '房间',
                      zhHant: '房間',
                    ),
                    style: MosiFonts.sans(
                      size: PlatformUiDimensions.text10_5,
                      weight: FontWeight.w700,
                      color: PlatformPaints.resolve(
                        MosiColorTheme.of(context),
                        PlatformPaints.whiteAlphaCC,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    roomCode,
                    style: MosiFonts.grotesk(
                      size: PlatformUiDimensions.text14,
                      color: PlatformPaints.resolve(
                        MosiColorTheme.of(context),
                        MosiColors.white,
                      ),
                      letterSpacing: 2,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const Spacer(),
          if (checking)
            Semantics(
              liveRegion: true,
              child: Text(
                GameLocale.select(
                  ko: '참가자 확인 중…',
                  en: 'Checking…',
                  zhHans: '正在确认…',
                  zhHant: '正在確認…',
                ),
                style: MosiFonts.sans(
                  size: PlatformUiDimensions.text12,
                  color: PlatformPaints.resolve(
                    MosiColorTheme.of(context),
                    PlatformPaints.brandSoft,
                  ),
                ),
              ),
            )
          else if (faces.isNotEmpty) ...[
            Semantics(
              label: players.map((player) => player.nickname).join(', '),
              excludeSemantics: true,
              child: SizedBox(
                width: 32 + (faces.length - 1) * 22,
                height: 32,
                child: Stack(
                  children: [
                    for (final (i, player) in faces.indexed)
                      Positioned(
                        left: i * 22,
                        child: Container(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: PlatformPaints.resolve(
                                MosiColorTheme.of(context),
                                MosiColors.white,
                              ),
                              width: 2,
                            ),
                          ),
                          child: MosiFace(
                            characterId: player.characterId,
                            size: 28,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 6),
            Text(
              GameLocale.select(
                ko: '${players.length}명',
                en: '${players.length}',
                zhHans: '${players.length} 人',
                zhHant: '${players.length} 人',
              ),
              style: MosiFonts.sans(
                size: PlatformUiDimensions.text13,
                weight: FontWeight.w700,
                color: PlatformPaints.resolve(
                  MosiColorTheme.of(context),
                  MosiColors.white,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// 검정 테두리와 남색 그림자를 가진 흰 카드입니다.
/// 주사위 두 개 아이콘이 붙은 노란 랜덤 버튼입니다.
class _RandomCharacterButton extends StatefulWidget {
  const _RandomCharacterButton({required this.onPressed});

  final VoidCallback? onPressed;

  @override
  State<_RandomCharacterButton> createState() => _RandomCharacterButtonState();
}

class _RandomCharacterButtonState extends State<_RandomCharacterButton> {
  int _rolls = 0;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    final theme = MosiColorTheme.of(context);
    return MosiPressable(
      onPressed: enabled
          ? () {
              setState(() => _rolls++);
              widget.onPressed!();
            }
          : null,
      semanticLabel: '랜덤 선택'.localized,
      builder: (context, pressed) => Opacity(
        opacity: enabled ? 1 : .45,
        child: AnimatedContainer(
          duration: MosiMotion.press,
          transform: Matrix4.translationValues(
            pressed ? 3 : 0,
            pressed ? 3 : 0,
            0,
          ),
          padding: const EdgeInsets.fromLTRB(8, 5, 12, 5),
          decoration: BoxDecoration(
            color: PlatformPaints.role(
              theme,
              PlatformPaintRole.warning,
              fallback: MosiColors.sun,
            ),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: PlatformPaints.role(
                theme,
                PlatformPaintRole.border,
                fallback: MosiColors.ink,
              ),
              width: 2.5,
            ),
            boxShadow: [
              BoxShadow(
                color: MosiPressShadow.color,
                offset: Offset(pressed ? 0 : 3, pressed ? 0 : 3),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // 누를 때마다 주사위가 한 바퀴 굴러갑니다.
              AnimatedRotation(
                turns: _rolls.toDouble(),
                duration: MosiMotion.emphasis,
                curve: Curves.easeOutBack,
                child: CustomPaint(
                  size: Size(28, 24),
                  painter: _TwoDicePainter(mosiTheme: theme),
                ),
              ),
              const SizedBox(width: 6),
              Text(
                GameLocale.select(
                  ko: '랜덤',
                  en: 'Random',
                  zhHans: '随机',
                  zhHant: '隨機',
                ),
                style: MosiFonts.sans(
                  size: PlatformUiDimensions.text14,
                  weight: FontWeight.w700,
                  color: PlatformPaints.role(
                    theme,
                    PlatformPaintRole.border,
                    fallback: MosiColors.ink,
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

/// 보라 주사위(눈 2)와 흰 주사위(눈 3)가 엇갈려 구르는 아이콘입니다(28×24 기준).
class _TwoDicePainter extends CustomPainter {
  final MosiColorTheme mosiTheme;

  const _TwoDicePainter({this.mosiTheme = MosiColorTheme.base});

  void _die(
    Canvas canvas,
    Rect rect,
    double degrees,
    Color fill,
    Color pip,
    List<Offset> pips,
    double s,
  ) {
    canvas.save();
    canvas.translate(rect.center.dx, rect.center.dy);
    canvas.rotate(degrees * math.pi / 180);
    final local = Rect.fromCenter(
      center: Offset.zero,
      width: rect.width,
      height: rect.height,
    );
    final rrect = RRect.fromRectAndRadius(local, Radius.circular(4 * s));
    canvas.drawRRect(rrect, Paint()..color = fill);
    canvas.drawRRect(
      rrect,
      Paint()
        ..color = PlatformPaints.resolve(mosiTheme, MosiColors.ink)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2 * s,
    );
    for (final p in pips) {
      canvas.drawCircle(
        Offset(p.dx * rect.width, p.dy * rect.height),
        1.4 * s,
        Paint()..color = pip,
      );
    }
    canvas.restore();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 28;
    _die(
      canvas,
      Rect.fromLTWH(2 * s, 6 * s, 14 * s, 14 * s),
      -14,
      PlatformPaints.resolve(mosiTheme, MosiColors.violet),
      PlatformPaints.resolve(mosiTheme, MosiColors.white),
      const [Offset(-.2, -.2), Offset(.2, .2)],
      s,
    );
    _die(
      canvas,
      Rect.fromLTWH(12 * s, 2 * s, 14 * s, 14 * s),
      12,
      PlatformPaints.resolve(mosiTheme, MosiColors.white),
      PlatformPaints.resolve(mosiTheme, MosiColors.ink),
      const [Offset(-.2, -.2), Offset(0, 0), Offset(.2, .2)],
      s,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) =>
      (oldDelegate as _TwoDicePainter).mosiTheme != mosiTheme || (false);
}

/// 동그란 캐릭터 한 칸입니다. 얼굴 아래에 이름표가 붙고, 고르면 테두리와
/// 체크가, 다른 사람이 쓰면 흑백 얼굴에 '사용 중' 이름표가 됩니다.
class PhoneRoomCharacterChoice extends StatelessWidget {
  const PhoneRoomCharacterChoice({
    super.key,
    required this.character,
    required this.selected,
    required this.taken,
    required this.onTap,
  });

  final RoomCharacter character;
  final bool selected;

  /// 다른 사람이 이미 쓰고 있어 고를 수 없는 캐릭터입니다.
  final bool taken;
  final VoidCallback onTap;

  static const _grayscale = ColorFilter.matrix(<double>[
    0.2126, 0.7152, 0.0722, 0, 0, //
    0.2126, 0.7152, 0.0722, 0, 0, //
    0.2126, 0.7152, 0.0722, 0, 0, //
    0, 0, 0, 1, 0,
  ]);

  @override
  Widget build(BuildContext context) {
    final disabled = taken;
    final face = MosiFace(characterId: character.id, size: 60, ring: true);
    final desaturate = !selected || disabled;
    return Semantics(
      key: ValueKey('room-character-${character.id}'),
      button: true,
      selected: selected,
      enabled: !disabled,
      label: disabled
          ? GameLocale.select(
              ko: '${character.localizedLabel}, 사용 중',
              en: '${character.localizedLabel}, already in use',
              zhHans: '${character.localizedLabel}，已被其他人使用',
              zhHant: '${character.localizedLabel}，已被其他人使用',
            )
          : character.localizedLabel,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: disabled ? null : onTap,
        child: Column(
          children: [
            Expanded(
              child: Center(
                child: AspectRatio(
                  aspectRatio: 1,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Positioned.fill(
                        child: AnimatedContainer(
                          duration: MosiMotion.state,
                          decoration: BoxDecoration(shape: BoxShape.circle),
                          // 선택 표시가 얼굴의 레이아웃 영역을 줄이지 않도록
                          // 테두리는 자식 위에 그립니다. 기존 padding 방식은
                          // 선택된 프로필만 4px씩 안쪽으로 줄였습니다.
                          foregroundDecoration: selected
                              ? BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: PlatformPaints.resolve(
                                      MosiColorTheme.of(context),
                                      MosiColors.ink,
                                    ),
                                    width: 4,
                                  ),
                                )
                              : null,
                          // 고른 얼굴이 살짝 커졌다 안착합니다(로비 연출 2번).
                          child: MosiSelectPop(
                            selected: selected,
                            child: FittedBox(
                              child: Opacity(
                                opacity: disabled ? .45 : 1,
                                child: desaturate
                                    ? ColorFiltered(
                                        colorFilter: _grayscale,
                                        child: face,
                                      )
                                    : face,
                              ),
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        right: -4,
                        bottom: -2,
                        child: MosiPopBadge(
                          visible: selected,
                          child: Container(
                            width: 22,
                            height: 22,
                            decoration: BoxDecoration(
                              color: PlatformPaints.resolve(
                                MosiColorTheme.of(context),
                                MosiColors.lime,
                              ),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: PlatformPaints.resolve(
                                  MosiColorTheme.of(context),
                                  MosiColors.ink,
                                ),
                                width: 2.5,
                              ),
                            ),
                            child: Icon(
                              Icons.check_rounded,
                              size: 13,
                              color: PlatformPaints.resolve(
                                MosiColorTheme.of(context),
                                MosiColors.ink,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 6),
            SizedBox(
              height: 24,
              child: Center(
                child: Container(
                  padding: selected
                      ? const EdgeInsets.symmetric(horizontal: 7, vertical: 1)
                      : EdgeInsets.zero,
                  decoration: selected
                      ? BoxDecoration(
                          color: PlatformPaints.resolve(
                            MosiColorTheme.of(context),
                            MosiColors.lime,
                          ),
                          borderRadius: BorderRadius.circular(999),
                        )
                      : null,
                  child: Text(
                    disabled
                        ? GameLocale.select(
                            ko: '사용 중',
                            en: 'In use',
                            zhHans: '使用中',
                            zhHant: '使用中',
                          )
                        : character.localizedLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: MosiFonts.sans(
                      size: PlatformUiDimensions.text11,
                      weight: selected ? FontWeight.w800 : FontWeight.w600,
                      color: selected
                          ? PlatformPaints.resolve(
                              MosiColorTheme.of(context),
                              MosiColors.navy,
                            )
                          : disabled
                          ? PlatformPaints.resolve(
                              MosiColorTheme.of(context),
                              PlatformPaints.whiteAlpha99,
                            )
                          : PlatformPaints.resolve(
                              MosiColorTheme.of(context),
                              PlatformPaints.whiteAlphaE6,
                            ),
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

/// 방 입장 버튼과 안전영역을 감싸는 하단 영역입니다.
///
/// 버튼은 특별일 키 컬러를 따르지만, 배경 스크림은 시즌 장면의 기본색을
/// 사용해 강조색이 화면 배경으로 번지지 않게 역할을 분리합니다.
class _ProfileSummaryCard extends StatelessWidget {
  const _ProfileSummaryCard({
    required this.nickname,
    required this.characterId,
  });

  final String nickname;
  final String characterId;

  @override
  Widget build(BuildContext context) {
    final white = context.mosiColor(MosiColors.white);
    final ink = context.mosiColor(MosiColors.ink);
    final navy = context.mosiColor(MosiColors.navy);
    final character = roomCharacterById(characterId);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: white.withValues(alpha: .94),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: ink, width: 3),
        boxShadow: [
          BoxShadow(color: navy, offset: PlatformUiEffects.shadow0x5),
        ],
      ),
      child: Row(
        children: [
          MosiFace(characterId: character.id, size: 64, ring: true),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  nickname,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: MosiFonts.sans(
                    size: PlatformUiDimensions.text20,
                    weight: FontWeight.w900,
                    color: navy,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  character.localizedLabel,
                  style: MosiFonts.sans(
                    size: PlatformUiDimensions.text13,
                    weight: FontWeight.w700,
                    color: context.mosiColor(MosiColors.muted),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class PhoneRoomNicknameFooter extends StatelessWidget {
  const PhoneRoomNicknameFooter({
    super.key,
    required this.bottomInset,
    required this.opening,
    required this.errorMessage,
    required this.enabled,
    required this.onPressed,
  });

  final double bottomInset;
  final bool opening;
  final String? errorMessage;
  final bool enabled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final seasonal = SpecialDayThemeScope.of(context);
    final seasonalBase = seasonal.enabled
        ? SeasonalThemeArt.baseColors[seasonal.id]
        : null;
    final mosiTheme = MosiColorTheme.of(context);
    final colors = seasonalBase == null
        ? [
            PlatformPaints.resolve(mosiTheme, PlatformPaints.brandDeepAlpha00),
            PlatformPaints.resolve(mosiTheme, PlatformPaints.brandDeepAlphaF2),
          ]
        : [
            seasonalBase.withValues(
              alpha: SeasonalThemeArt.lobbyFooterScrimStartOpacity,
            ),
            seasonalBase.withValues(
              alpha: SeasonalThemeArt.lobbyFooterScrimEndOpacity,
            ),
          ];
    final white = context.mosiColor(MosiColors.white);
    final ink = context.mosiColor(MosiColors.ink);
    final lime = context.mosiColor(MosiColors.lime);

    return DecoratedBox(
      key: const ValueKey('phone-room-nickname-footer'),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: colors,
          stops: SeasonalThemeArt.lobbyFooterGradientStops,
        ),
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(18, 14, 18, 16 + bottomInset),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (opening) ...[
              Semantics(
                liveRegion: true,
                child: Text(
                  '입장하는 중…'.localized,
                  textAlign: TextAlign.center,
                  style: MosiFonts.sans(
                    size: PlatformUiDimensions.text14,
                    color: white,
                  ),
                ),
              ),
              const SizedBox(height: 10),
            ],
            // 오류 안내는 부드럽게 펼쳐지고, 고치면 접힙니다(로비 연출 10번).
            MosiReveal(
              visible: errorMessage != null,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Semantics(
                  liveRegion: true,
                  child: _SetupAlert(message: errorMessage ?? ''),
                ),
              ),
            ),
            MosiButton(
              label: '입장하기'.localized,
              expand: true,
              height: PlatformUiDimensions.buttonHeight56,
              fontSize: PlatformUiDimensions.buttonFontSize18,
              radius: PlatformUiDimensions.buttonRadius16,
              shadowOffset: PlatformUiDimensions.buttonShadowOffset5,
              background: lime,
              foreground: ink,
              trailing: Icon(Icons.arrow_forward_rounded, size: 20, color: ink),
              loading: opening,
              // 참가 전에는 RTDB 규칙상 다른 참가자 목록을 읽지 못할 수 있습니다.
              // 미리보기는 보조 정보이고 최종 중복 검증은 join callable이 담당합니다.
              onPressed: enabled && !opening ? onPressed : null,
            ),
          ],
        ),
      ),
    );
  }
}

class _SetupAlert extends StatelessWidget {
  const _SetupAlert({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => MosiNotice(message: message);
}
