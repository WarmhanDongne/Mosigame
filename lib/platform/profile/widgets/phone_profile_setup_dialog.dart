import 'dart:async';
import 'dart:math' as math;

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:game_kit/core/constants/room_character.dart';
import 'package:game_kit/firebase/firebase_backend.dart';
import 'package:game_kit/localization/game_locale.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:project00/platform/auth/models/nickname_policy.dart';
import 'package:project00/platform/auth/services/auth_service.dart';
import 'package:project00/platform/profile/providers/profile_update_controller.dart';
import 'package:project00/platform/theme/platform_paints.dart';
import 'package:project00/platform/theme/platform_theme.dart';
import 'package:project00/platform/theme/platform_ui_dimensions.dart';
import 'package:project00/platform/widgets/platform_components.dart';
import 'package:shared_preferences/shared_preferences.dart';

// [phone_profile_setup_dialog.dart] 는 휴대폰 첫 실행 때 로비에서 띄우는
// 닉네임 → 캐릭터 2단계 설정 창이다.
//
// 자동 게스트 로그인 뒤 이름이 없는 계정에만 뜹니다. 두 단계를 모두 마치고
// "이 캐릭터로 시작"을 눌러야 이름과 캐릭터를 함께 서버에 저장합니다.
// 중간에 앱을 꺼서 저장하지 못하면 다음 실행 때 1단계부터 다시 뜹니다.
// 태블릿에는 띄우지 않습니다.
// 디자인: Claude Design '첫 실행 닉네임 설정 모달' 휴대폰 · 1안 이름 다음 캐릭터 단계.

/// 첫 실행 프로필 설정이 필요한지 판단하고, 마친 계정을 기억합니다.
abstract final class PhoneProfileSetup {
  static const _doneKeyPrefix = 'profile.setupDone.';

  /// 이름이 아직 없는 로그인 계정이면 참입니다. 이 기기에서 이미 마친
  /// 계정은 서버 반영이 늦어도 다시 묻지 않습니다.
  static Future<bool> needsSetup(User? user) async {
    if (user == null) return false;
    if ((user.displayName ?? '').trim().isNotEmpty) return false;
    try {
      final preferences = await SharedPreferences.getInstance();
      return !(preferences.getBool('$_doneKeyPrefix${user.uid}') ?? false);
    } catch (_) {
      return true;
    }
  }

  static Future<void> markDone(String uid) async {
    try {
      final preferences = await SharedPreferences.getInstance();
      await preferences.setBool('$_doneKeyPrefix$uid', true);
    } catch (_) {
      // 기록하지 못해도 서버 이름이 생겼으므로 다음 실행에 다시 뜨지 않습니다.
    }
  }

  /// 설정 창을 화면 가운데에서 원으로 퍼지며 엽니다. 바깥을 눌러도, 뒤로가기로도
  /// 닫히지 않고 두 단계를 마쳐야 닫힙니다.
  static Future<void> show(
    BuildContext context, {
    FirebaseAuthService? authService,
    User? Function()? readUser,
  }) => showMosiRippleDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: PhoneProfileSetupDialog(
          authService: authService,
          readUser: readUser,
        ),
      ),
    ),
  );
}

/// 닉네임(1/2) → 캐릭터(2/2) 설정 카드입니다.
class PhoneProfileSetupDialog extends StatefulWidget {
  const PhoneProfileSetupDialog({
    super.key,
    this.authService,
    this.readUser,
    this.onDone,
    this.onSave,
    this.ownerUid,
  });

  /// 테스트·미리보기에서 서버 대신 쓸 계정 서비스입니다.
  final FirebaseAuthService? authService;
  final User? Function()? readUser;

  /// 저장을 마친 뒤 부릅니다. 없으면 창을 닫습니다.
  final VoidCallback? onDone;

  /// Preview·호스트가 저장 경계를 주입할 때 사용하는 콜백입니다. 실제 앱은
  /// 기본값으로 [ProfileUpdateController]를 사용합니다.
  final Future<void> Function(PendingProfileUpdate draft)? onSave;

  /// Firebase User를 만들 수 없는 Preview에서만 사용하는 소유자 UID입니다.
  final String? ownerUid;

  @override
  State<PhoneProfileSetupDialog> createState() =>
      _PhoneProfileSetupDialogState();
}

class _PhoneProfileSetupDialogState extends State<PhoneProfileSetupDialog> {
  late final FirebaseAuthService _auth =
      widget.authService ?? FirebaseAuthService();
  final _nickname = TextEditingController();
  final _random = math.Random();
  bool _characterStep = false;
  bool _forward = true;
  String _characterId = defaultRoomCharacterId;
  bool _saving = false;
  String? _error;

  User? get _user => widget.readUser != null
      ? widget.readUser!()
      : FirebaseBackend.auth.currentUser;

  int get _length => _nickname.text.trim().runes.length;
  bool get _nameValid => _length >= nicknameMinLength;

  @override
  void dispose() {
    _nickname.dispose();
    super.dispose();
  }

  void _go(bool characterStep) {
    if (characterStep && !_nameValid) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _forward = characterStep;
      _characterStep = characterStep;
      _error = null;
    });
  }

  void _rollName() {
    final current = _nickname.text.trim();
    var next = current;
    // 지금 이름과 다르고 최대 길이 안에 드는 조합이 나올 때까지 고릅니다.
    for (
      var i = 0;
      i < 20 && (next == current || next.runes.length > nicknameMaxLength);
      i++
    ) {
      next = _PlayfulNames.make(_random);
    }
    _nickname.value = TextEditingValue(
      text: next,
      selection: TextSelection.collapsed(offset: next.length),
    );
    setState(() => _error = null);
  }

  Future<void> _finish() async {
    if (_saving) return;
    final user = _user;
    final ownerUid = user?.uid ?? widget.ownerUid;
    if (ownerUid == null || ownerUid.isEmpty) {
      setState(
        () => _error = GameLocale.select(
          ko: '로그인 정보를 확인하지 못했어요.',
          en: 'Could not find your sign-in information.',
          zhHans: '无法确认登录信息。',
          zhHant: '無法確認登入資訊。',
        ),
      );
      return;
    }
    final nickname = _nickname.text.trim();
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final draft = PendingProfileUpdate(
        ownerUid: ownerUid,
        nickname: nickname,
        nicknameChanged: true,
        profileCharacterId: _characterId,
      );
      if (widget.onSave != null) {
        await widget.onSave!(draft);
      } else {
        await ProfileUpdateController.instance.save(draft, service: _auth);
      }
      if (user != null) await PhoneProfileSetup.markDone(user.uid);
      // 서버가 바꾼 표시 이름을 머리글이 바로 읽도록 계정을 새로 읽습니다.
      unawaited(user?.reload().catchError((_) {}) ?? Future<void>.value());
      if (!mounted) return;
      if (widget.onDone != null) {
        widget.onDone!();
      } else {
        Navigator.of(context).pop();
      }
    } on Object catch (error) {
      if (!mounted) return;
      // 같은 이름을 다른 사람이 쓰면 이름 단계로 돌아가 다시 고르게 합니다.
      final taken =
          error is AuthServiceException && error.code == 'already-exists';
      setState(() {
        _saving = false;
        if (taken) {
          _forward = false;
          _characterStep = false;
        }
        _error = error is AuthServiceException
            ? error.message
            : GameLocale.select(
                ko: '저장하지 못했어요. 다시 눌러 주세요.',
                en: 'Could not save. Please try again.',
                zhHans: '未能保存，请再试一次。',
                zhHant: '未能儲存，請再試一次。',
              );
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _characterStep && !_saving) _go(false);
      },
      child: MosiDialogFrame(
        width: PlatformUiDimensions.profileSetupCardWidth,
        padding: PlatformUiDimensions.profileSetupDialogPadding,
        semanticLabel: GameLocale.select(
          ko: '프로필 설정',
          en: 'Profile setup',
          zhHans: '设置个人资料',
          zhHant: '設定個人資料',
        ),
        child: AnimatedSize(
          duration: MosiMotion.fade,
          curve: MosiMotion.curve,
          alignment: Alignment.topCenter,
          child: AnimatedSwitcher(
            duration: MosiMotion.fade,
            switchInCurve: MosiMotion.curve,
            layoutBuilder: (current, previous) => Stack(
              alignment: Alignment.topCenter,
              children: [
                for (final child in previous)
                  Positioned(left: 0, right: 0, top: 0, child: child),
                ?current,
              ],
            ),
            transitionBuilder: (child, animation) {
              final entering = child.key == ValueKey(_characterStep);
              final dx = (_forward == entering) ? .12 : -.12;
              return FadeTransition(
                opacity: animation,
                child: SlideTransition(
                  position: Tween<Offset>(
                    begin: Offset(dx, 0),
                    end: Offset.zero,
                  ).animate(animation),
                  child: child,
                ),
              );
            },
            child: KeyedSubtree(
              key: ValueKey(_characterStep),
              child: _characterStep ? _characterPanel() : _namePanel(),
            ),
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 1단계: 닉네임
  // ---------------------------------------------------------------------------

  Widget _namePanel() {
    final colors = context.platformColors;
    final ink = context.mosiColor(MosiColors.ink);
    final navy = context.mosiColor(MosiColors.navy);
    final locale = Localizations.maybeLocaleOf(context);
    final tooShort = _length == 1;
    final hintColor = _error != null || tooShort
        ? colors.danger
        : colors.textMuted;
    final hint =
        _error ??
        (tooShort
            ? GameLocale.select(
                ko: '두 글자 이상 적어 주세요',
                en: 'Use at least 2 characters',
                zhHans: '请至少输入 2 个字',
                zhHant: '請至少輸入 2 個字',
              )
            : GameLocale.select(
                ko: '$nicknameMinLength~$nicknameMaxLength자, 나중에 프로필에서 바꿀 수 있어요',
                en: '$nicknameMinLength–$nicknameMaxLength characters. You can change it later.',
                zhHans: '$nicknameMinLength~$nicknameMaxLength 个字，之后可以在个人资料中修改',
                zhHant: '$nicknameMinLength~$nicknameMaxLength 個字，之後可以在個人資料中修改',
              ));
    return Column(
      key: const Key('profile-setup-name'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _StepLabel(text: '1 / 2'),
        const SizedBox(height: 10),
        _Title(
          GameLocale.select(
            ko: '반가워요!\n뭐라고 불러 드릴까요?',
            en: 'Welcome!\nWhat should we call you?',
            zhHans: '欢迎！\n我们该怎么称呼你？',
            zhHant: '歡迎！\n我們該怎麼稱呼你？',
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: Text(
                GameLocale.select(
                  ko: '닉네임',
                  en: 'Nickname',
                  zhHans: '昵称',
                  zhHant: '暱稱',
                ),
                style: MosiFonts.sans(
                  locale: locale,
                  size: PlatformUiDimensions.text13,
                  weight: FontWeight.w900,
                  color: colors.primary,
                ),
              ),
            ),
            Text(
              '$_length / $nicknameMaxLength',
              style: MosiFonts.grotesk(
                locale: locale,
                size: PlatformUiDimensions.text13,
                color: colors.textMuted,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: TextField(
                key: const Key('profile-setup-nickname'),
                controller: _nickname,
                autofocus: false,
                maxLength: nicknameMaxLength,
                maxLengthEnforcement: MaxLengthEnforcement.enforced,
                textInputAction: TextInputAction.next,
                onChanged: (_) => setState(() => _error = null),
                onSubmitted: (_) => _go(true),
                style: MosiFonts.sans(
                  locale: locale,
                  size: PlatformUiDimensions.text26,
                  weight: FontWeight.w900,
                  color: navy,
                ),
                decoration: InputDecoration(
                  counterText: '',
                  hintText: GameLocale.select(
                    ko: '$nicknameMinLength~$nicknameMaxLength자로 적어 주세요',
                    en: '$nicknameMinLength–$nicknameMaxLength characters',
                    zhHans: '请输入 $nicknameMinLength~$nicknameMaxLength 个字',
                    zhHant: '請輸入 $nicknameMinLength~$nicknameMaxLength 個字',
                  ),
                  hintStyle: MosiFonts.sans(
                    locale: locale,
                    size: PlatformUiDimensions.text20,
                    weight: FontWeight.w700,
                    color: colors.textMuted.withValues(alpha: .6),
                  ),
                  filled: true,
                  fillColor: context.mosiColor(
                    PlatformPaints.profileWarningSoft,
                  ),
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 16,
                  ),
                  enabledBorder: _fieldBorder(ink),
                  focusedBorder: _fieldBorder(colors.primary),
                ),
              ),
            ),
            const SizedBox(width: 8),
            _RollButton(onTap: _rollName),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          hint,
          key: const Key('profile-setup-hint'),
          style: MosiFonts.sans(
            locale: locale,
            size: PlatformUiDimensions.text12_5,
            color: hintColor,
            height: 1.5,
          ),
        ),
        const SizedBox(height: 16),
        PlatformButton(
          key: const Key('profile-setup-next'),
          label: GameLocale.select(
            ko: '다음',
            en: 'Next',
            zhHans: '下一步',
            zhHant: '下一步',
          ),
          onPressed: _nameValid ? () => _go(true) : null,
        ),
      ],
    );
  }

  OutlineInputBorder _fieldBorder(Color color) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(16),
    borderSide: BorderSide(color: color, width: 3),
  );

  // ---------------------------------------------------------------------------
  // 2단계: 캐릭터
  // ---------------------------------------------------------------------------

  Widget _characterPanel() {
    final colors = context.platformColors;
    final locale = Localizations.maybeLocaleOf(context);
    final name = _nickname.text.trim();
    return Column(
      key: const Key('profile-setup-character'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            MosiPressSink(
              child: TextButton.icon(
                key: const Key('profile-setup-back'),
                onPressed: _saving ? null : () => _go(false),
                style: TextButton.styleFrom(
                  foregroundColor: colors.primary,
                  padding: const EdgeInsets.only(right: 8),
                  minimumSize: const Size(44, 44),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                icon: const Icon(Icons.chevron_left_rounded, size: 20),
                label: Text(
                  GameLocale.select(
                    ko: '이름',
                    en: 'Name',
                    zhHans: '名字',
                    zhHant: '名字',
                  ),
                  style: MosiFonts.sans(
                    locale: locale,
                    size: PlatformUiDimensions.text13,
                    weight: FontWeight.w700,
                    color: colors.primary,
                  ),
                ),
              ),
            ),
            const Spacer(),
            _StepLabel(text: '2 / 2'),
          ],
        ),
        const SizedBox(height: 6),
        _Title(
          GameLocale.select(
            ko: '$name님,\n어떤 캐릭터로 놀까요?',
            en: 'Hi $name!\nPick your character',
            zhHans: '$name，\n选一个角色吧',
            zhHant: '$name，\n選一個角色吧',
          ),
          key: const Key('profile-setup-heading'),
        ),
        const SizedBox(height: PlatformUiDimensions.profileSetupTitleGridGap),
        GridView.count(
          crossAxisCount: 4,
          shrinkWrap: true,
          // 모달은 이미 SafeArea 안에 배치됩니다. GridView의 기본 MediaQuery
          // 상단 패딩까지 더하면 노치가 있는 휴대폰에서 제목 아래가 크게 벌어집니다.
          padding: EdgeInsets.zero,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: PlatformUiDimensions.profileSetupGridMainAxisGap,
          crossAxisSpacing: PlatformUiDimensions.profileSetupGridCrossAxisGap,
          children: [
            for (final character in roomCharacters)
              _CharacterChoice(
                character: character,
                selected: character.id == _characterId,
                onTap: _saving
                    ? null
                    : () => setState(() => _characterId = character.id),
              ),
          ],
        ),
        if (_error != null) ...[
          const SizedBox(height: 10),
          Text(
            _error!,
            key: const Key('profile-setup-error'),
            textAlign: TextAlign.center,
            style: MosiFonts.sans(
              locale: locale,
              size: PlatformUiDimensions.text12_5,
              weight: FontWeight.w700,
              color: colors.danger,
            ),
          ),
        ],
        const SizedBox(height: PlatformUiDimensions.profileSetupActionGap),
        PlatformButton(
          key: const Key('profile-setup-start'),
          label: GameLocale.select(
            ko: '이 캐릭터로 시작',
            en: 'Start with this character',
            zhHans: '用这个角色开始',
            zhHant: '用這個角色開始',
          ),
          loading: _saving,
          onPressed: _saving ? null : () => unawaited(_finish()),
        ),
      ],
    );
  }
}

class _StepLabel extends StatelessWidget {
  const _StepLabel({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: MosiFonts.grotesk(
      locale: Localizations.maybeLocaleOf(context),
      size: PlatformUiDimensions.text13,
      color: context.platformColors.primary,
    ),
  );
}

class _Title extends StatelessWidget {
  const _Title(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: TextStyle(
      fontFamily: 'packages/${MosiFonts.package}/${MosiFonts.logo}',
      fontSize: PlatformUiDimensions.text26,
      height: 1.25,
      color: context.mosiColor(MosiColors.navy),
    ),
  );
}

/// 재미있는 이름을 무작위로 채워 주는 버튼입니다.
class _RollButton extends StatelessWidget {
  const _RollButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ink = context.mosiColor(MosiColors.ink);
    final label = GameLocale.select(
      ko: '재미있는 이름 랜덤으로 만들기',
      en: 'Make a random name',
      zhHans: '随机生成名字',
      zhHant: '隨機產生名字',
    );
    return Tooltip(
      message: label,
      child: Semantics(
        button: true,
        label: label,
        excludeSemantics: true,
        child: MosiPressShadow(
          offset: 4,
          borderRadius: BorderRadius.circular(16),
          child: MosiPressSink(
            child: GestureDetector(
              key: const Key('profile-setup-roll'),
              onTap: onTap,
              child: Container(
                width: PlatformUiDimensions.profileSetupFieldHeight,
                height: PlatformUiDimensions.profileSetupFieldHeight,
                decoration: BoxDecoration(
                  color: context.mosiColor(MosiColors.navy),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: ink, width: 3),
                ),
                child: Icon(
                  Icons.autorenew_rounded,
                  size: 28,
                  color: context.mosiColor(MosiColors.white),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 동그란 캐릭터 한 칸입니다. 고른 얼굴만 컬러에 키컬러 고리가 두르고,
/// 나머지는 흑백입니다(방 입장 캐릭터 고르기와 같은 규칙).
class _CharacterChoice extends StatelessWidget {
  const _CharacterChoice({
    required this.character,
    required this.selected,
    required this.onTap,
  });

  final RoomCharacter character;
  final bool selected;
  final VoidCallback? onTap;

  static const _grayscale = ColorFilter.matrix(<double>[
    0.2126, 0.7152, 0.0722, 0, 0, //
    0.2126, 0.7152, 0.0722, 0, 0, //
    0.2126, 0.7152, 0.0722, 0, 0, //
    0, 0, 0, 1, 0,
  ]);

  @override
  Widget build(BuildContext context) {
    final colors = context.platformColors;
    final face = MosiFace(characterId: character.id, size: 64, ring: true);
    return Semantics(
      key: ValueKey('profile-setup-character-${character.id}'),
      button: true,
      selected: selected,
      label: character.localizedLabel,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: Center(
          child: AnimatedContainer(
            duration: MosiMotion.state,
            curve: MosiMotion.curve,
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: selected ? colors.primary : Colors.transparent,
                width: 3,
              ),
            ),
            child: MosiSelectPop(
              selected: selected,
              child: selected
                  ? face
                  : Opacity(
                      opacity: .75,
                      child: ColorFiltered(
                        colorFilter: _grayscale,
                        child: face,
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 이름 굴리기용 단어 목록입니다. 조합이 최대 길이를 넘지 않게 짧은 말만 둡니다.
abstract final class _PlayfulNames {
  static const _ko = (
    <String>[
      '졸린',
      '신난',
      '용감한',
      '배고픈',
      '춤추는',
      '반짝',
      '느긋한',
      '수줍은',
      '엉뚱한',
      '말랑한',
      '씩씩한',
      '깜찍한',
      '통통한',
    ],
    <String>[
      '판다',
      '고래',
      '오리',
      '여우',
      '펭귄',
      '토끼',
      '거북',
      '감자',
      '만두',
      '고양이',
      '호빵',
      '두부',
      '햄스터',
      '붕어빵',
    ],
  );
  static const _en = (
    <String>['Lazy', 'Happy', 'Brave', 'Hungry', 'Silly', 'Comfy', 'Sunny'],
    <String>['Panda', 'Duck', 'Fox', 'Seal', 'Bun', 'Bean', 'Toad'],
  );
  static const _zh = (
    <String>['困困', '开心', '勇敢', '饿饿', '跳舞', '闪闪', '慢慢'],
    <String>['熊猫', '鲸鱼', '鸭子', '狐狸', '企鹅', '兔子', '包子'],
  );

  static String make(math.Random random) {
    final (adjectives, nouns) = GameLocale.isKorean
        ? _ko
        : GameLocale.isEnglish
        ? _en
        : _zh;
    final adjective = adjectives[random.nextInt(adjectives.length)];
    final noun = nouns[random.nextInt(nouns.length)];
    return GameLocale.isKorean ? '$adjective $noun' : '$adjective$noun';
  }
}
