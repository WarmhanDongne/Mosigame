import 'package:flutter/material.dart';
import 'package:game_kit/mosi_ui/mosi_motion.dart';
import 'package:game_kit/mosi_ui/mosi_pressable.dart';
import 'package:game_kit/mosi_ui/mosi_text.dart';
import 'package:project00/platform/home/collection/lobby_progress.dart';
import 'package:project00/platform/home/newgui/common/lobby_brand.dart';
import 'package:project00/platform/home/newgui/common/lobby_canvas.dart';
import 'package:project00/platform/home/newgui/common/lobby_controls.dart';
import 'package:project00/platform/home/newgui/common/lobby_models.dart';
import 'package:project00/platform/home/newgui/common/lobby_strings.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_challenge_sheet.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_enter_button.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_my_games_sheet.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_scanner_view.dart';
import 'package:project00/platform/theme/lobby_enter_button_tokens.dart';
import 'package:project00/platform/theme/lobby_prototype_style.dart';
import 'package:project00/platform/theme/lobby_scanner_tokens.dart';

/// 휴대폰 화면의 공통 바깥 여백입니다(시안: 좌우 20, 위 124, 아래 36).
class PhoneStepBody extends StatelessWidget {
  const PhoneStepBody({
    super.key,
    required this.child,
    this.top = 124,
    this.bottom = 36,
  });

  final Widget child;
  final double top;
  final double bottom;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    return Padding(
      padding: EdgeInsets.only(
        left: m.px(20),
        right: m.px(20),
        top: m.px(top),
        bottom: m.px(bottom),
      ),
      child: child,
    );
  }
}

/// 게스트 로그인을 기다리는 첫 화면입니다.
class PhoneBootStep extends StatelessWidget {
  const PhoneBootStep({super.key});

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    final locale = Localizations.maybeLocaleOf(context);
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          LobbyBrandMark(height: 52, label: PhoneLobbyText.logoAlt),
          SizedBox(height: m.px(28)),
          const PhoneLoadingDots(size: 9),
          SizedBox(height: m.px(12)),
          MosiText(
            PhoneLobbyText.boot,
            style: LobbyProtoStyle.text(
              m.px(15),
              color: LobbyProtoStyle.textMuted,
              locale: locale,
            ),
          ),
        ],
      ),
    );
  }
}

/// 점 세 개가 번갈아 밝아지는 표시입니다.
class PhoneLoadingDots extends StatefulWidget {
  const PhoneLoadingDots({super.key, this.size = 8});

  final double size;

  @override
  State<PhoneLoadingDots> createState() => _PhoneLoadingDotsState();
}

class _PhoneLoadingDotsState extends State<PhoneLoadingDots>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) => Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          for (var i = 0; i < 3; i++) ...<Widget>[
            if (i > 0) SizedBox(width: m.px(7)),
            Opacity(
              opacity: _opacity(i),
              child: Container(
                width: m.px(widget.size),
                height: m.px(widget.size),
                decoration: BoxDecoration(
                  color: LobbyProtoStyle.primary,
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  double _opacity(int index) {
    final shifted = (_controller.value - index * .17) % 1;
    final wave = shifted < .5 ? shifted * 2 : (1 - shifted) * 2;
    return .25 + wave * .75;
  }
}

/// 휴대폰의 큰 보라 버튼입니다.
class PhonePrimaryButton extends StatelessWidget {
  const PhonePrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.height = 58,
    this.radius = 18,
    this.fontSize = 17,
    this.busy = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final double height;
  final double radius;
  final double fontSize;

  /// 답을 기다리는 중인지입니다. 색을 유지한 채 도는 표시를 붙이고 누름을 막습니다.
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    final onPressed = busy ? null : this.onPressed;
    final enabled = busy || onPressed != null;
    return MosiPressable(
      onPressed: onPressed,
      haptic: true,
      builder: (context, pressed) => AnimatedScale(
        scale: pressed ? .98 : 1,
        duration: MosiPressable.pressDuration,
        curve: MosiPressable.curve,
        child: Container(
          width: double.infinity,
          height: m.px(height),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: enabled
                ? LobbyProtoStyle.primary
                : LobbyProtoStyle.primaryA(.35),
            borderRadius: BorderRadius.circular(m.px(radius)),
            boxShadow: enabled
                ? LobbyProtoStyle.primaryShadow(m.scale)
                : const <BoxShadow>[],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (busy) ...<Widget>[
                LobbyBusyMark(size: 18, color: LobbyProtoStyle.surface),
                SizedBox(width: m.px(10)),
              ],
              Flexible(
                child: MosiText(
                  label,
                  textAlign: TextAlign.center,
                  style: LobbyProtoStyle.text(
                    m.px(fontSize),
                    weight: FontWeight.w700,
                    color: LobbyProtoStyle.surface,
                    locale: Localizations.maybeLocaleOf(context),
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

/// 버튼 안에서 답을 기다릴 때 도는 동그라미입니다.
class LobbyBusyMark extends StatelessWidget {
  const LobbyBusyMark({super.key, required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    return SizedBox.square(
      dimension: m.px(size),
      child: CircularProgressIndicator(
        strokeWidth: m.px(2.5),
        color: color,
        backgroundColor: color.withValues(alpha: .3),
      ),
    );
  }
}

/// QR을 비추는 홈 화면입니다.
class PhoneScanStep extends StatelessWidget {
  const PhoneScanStep({
    super.key,
    required this.onEnterCode,
    this.scanner,
    this.message,
    this.messageIsError = false,
    this.collection,
    this.onChallenges,
    this.myGames = const <LobbyGameView>[],
    this.onMyGames,
  });

  final VoidCallback onEnterCode;

  /// 네모 안의 카메라([PhoneScannerView])입니다. 없으면 시안의 그림을 보여 줍니다.
  final Widget? scanner;

  /// QR로 들어가지 못한 까닭입니다. 있으면 네모 아래 안내 대신 보여 줍니다.
  final String? message;
  final bool messageIsError;

  /// 있으면 방 코드 버튼 위에 도전과제 카드를 보여 줍니다.
  final LobbyCollection? collection;
  final VoidCallback? onChallenges;

  /// 있으면 도전과제 카드 위에 '내 게임' 카드를 보여 줍니다.
  final List<LobbyGameView> myGames;
  final VoidCallback? onMyGames;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    final locale = Localizations.maybeLocaleOf(context);
    final collection = this.collection;
    final onChallenges = this.onChallenges;
    return PhoneStepBody(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          RichText(
            text: TextSpan(
              style: LobbyProtoStyle.text(
                m.px(28),
                weight: FontWeight.w900,
                height: 1.35,
                letterSpacing: m.px(-.6),
                locale: locale,
              ),
              children: <TextSpan>[
                TextSpan(text: PhoneLobbyText.homeA),
                TextSpan(
                  text: 'QR',
                  style: TextStyle(color: LobbyProtoStyle.primary),
                ),
                TextSpan(text: PhoneLobbyText.homeB),
              ],
            ),
          ),
          SizedBox(height: m.px(26)),
          Center(
            child: Semantics(
              container: true,
              // 안내와 버튼이 네모 이름에 섞이지 않고 따로 읽히게 합니다.
              explicitChildNodes: true,
              label: PhoneLobbyText.aScan,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(
                  m.px(LobbyScannerSpec.radius),
                ),
                child: SizedBox.square(
                  dimension: m.px(LobbyScannerSpec.size),
                  child: scanner ?? const PhoneScannerArt(),
                ),
              ),
            ),
          ),
          SizedBox(height: m.px(16)),
          Center(
            child: Semantics(
              liveRegion: message != null,
              child: MosiShake(
                trigger: message,
                child: MosiText(
                  message ?? PhoneLobbyText.homeHint,
                  textAlign: TextAlign.center,
                  style: LobbyProtoStyle.text(
                    m.px(14),
                    weight: message != null ? FontWeight.w700 : FontWeight.w500,
                    color: message != null && messageIsError
                        ? LobbyProtoStyle.fresh
                        : LobbyProtoStyle.textMuted,
                    locale: locale,
                  ),
                ),
              ),
            ),
          ),
          const Spacer(),
          if (onMyGames case final onMyGames?) ...<Widget>[
            PhoneMyGamesCard(
              key: const ValueKey('phone-lobby-my-games'),
              games: myGames,
              onPressed: onMyGames,
            ),
            SizedBox(height: m.px(10)),
          ],
          if (collection != null && onChallenges != null) ...<Widget>[
            PhoneChallengeCard(
              key: const ValueKey('phone-lobby-challenge-card'),
              collection: collection,
              onPressed: onChallenges,
            ),
            SizedBox(height: m.px(12)),
          ],
          MosiPressable(
            onPressed: onEnterCode,
            haptic: true,
            builder: (context, pressed) => Container(
              height: m.px(58),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: LobbyProtoStyle.surfaceA(.92),
                borderRadius: BorderRadius.circular(m.px(18)),
                border: Border.all(color: LobbyProtoStyle.border),
                boxShadow: LobbyProtoStyle.glassShadow(m.scale, strength: .8),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  Icon(
                    Icons.dialpad_rounded,
                    size: m.px(20),
                    color: LobbyProtoStyle.ink,
                  ),
                  SizedBox(width: m.px(8)),
                  MosiText(
                    PhoneLobbyText.orCode,
                    style: LobbyProtoStyle.text(
                      m.px(17),
                      weight: FontWeight.w700,
                      locale: locale,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 방 코드를 직접 넣는 화면입니다.
class PhoneCodeStep extends StatelessWidget {
  const PhoneCodeStep({
    super.key,
    required this.code,
    required this.length,
    required this.onBack,
    required this.onTapBoxes,
    required this.onEnter,
    this.status = PhoneEnterStatus.idle,
    this.errorMessage,
    this.checkCode = false,
  });

  final String code;
  final int length;
  final VoidCallback onBack;
  final VoidCallback onTapBoxes;
  final VoidCallback onEnter;
  final PhoneEnterStatus status;

  /// 들어가지 못한 이유입니다. 코드를 고치거나 다시 누를 때까지 남겨 둡니다.
  final String? errorMessage;

  /// 코드가 틀려서 실패했는지입니다.
  final bool checkCode;

  /// 칸 아래에 쓰는 지금 상태입니다. 글자를 넣는 중에는 버튼이 알려 줍니다.
  String? get _message => switch (status) {
    PhoneEnterStatus.finding => PhoneLobbyText.enterFinding,
    PhoneEnterStatus.joining ||
    PhoneEnterStatus.success => PhoneLobbyText.codeOk,
    _ when errorMessage != null => errorMessage,
    _ when code.length < length => null,
    PhoneEnterStatus.preparing => PhoneLobbyText.enterRestoring,
    _ => PhoneLobbyText.enterHint,
  };

  Color get _messageColor => switch (status) {
    PhoneEnterStatus.joining ||
    PhoneEnterStatus.success => LobbyProtoStyle.successText,
    PhoneEnterStatus.finding => LobbyProtoStyle.primary,
    _ when errorMessage != null => LobbyProtoStyle.fresh,
    _ => LobbyProtoStyle.primary,
  };

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    final locale = Localizations.maybeLocaleOf(context);
    final message = _message;
    return PhoneStepBody(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Align(
            alignment: Alignment.centerLeft,
            child: LobbyPillButton(
              onPressed: onBack,
              height: 44,
              horizontalPadding: 12,
              background: LobbyProtoStyle.surfaceA(.88),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Icon(
                    Icons.chevron_left_rounded,
                    size: m.px(18),
                    color: LobbyProtoStyle.ink,
                  ),
                  SizedBox(width: m.px(4)),
                  MosiText(
                    PhoneLobbyText.byQR,
                    style: LobbyProtoStyle.text(m.px(15), locale: locale),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(height: m.px(22)),
          MosiText(
            PhoneLobbyText.codeTitle,
            style: LobbyProtoStyle.text(
              m.px(28),
              weight: FontWeight.w900,
              letterSpacing: m.px(-.6),
              locale: locale,
            ),
          ),
          SizedBox(height: m.px(8)),
          MosiText(
            PhoneLobbyText.codeSub,
            style: LobbyProtoStyle.text(
              m.px(15),
              color: LobbyProtoStyle.textMuted,
              locale: locale,
            ),
          ),
          SizedBox(height: m.px(28)),
          Semantics(
            label: PhoneLobbyText.aCodeBoxes,
            textField: true,
            child: GestureDetector(
              onTap: onTapBoxes,
              behavior: HitTestBehavior.opaque,
              child: Row(
                children: <Widget>[
                  for (var i = 0; i < length; i++) ...<Widget>[
                    if (i > 0) SizedBox(width: m.px(10)),
                    Expanded(
                      child: _CodeBox(
                        character: i < code.length ? code[i] : '',
                        caret: i == code.length,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          SizedBox(height: m.px(14)),
          if (message != null)
            Semantics(
              liveRegion: true,
              child: MosiText(
                message,
                style: LobbyProtoStyle.text(
                  m.px(LobbyEnterButtonSpec.messageFont),
                  weight: FontWeight.w700,
                  color: _messageColor,
                  locale: locale,
                ),
              ),
            ),
          const Spacer(),
          PhoneEnterButton(
            key: const ValueKey('phone-code-enter'),
            status: status,
            typed: code.length,
            length: length,
            checkCode: checkCode,
            onEnter: onEnter,
          ),
        ],
      ),
    );
  }
}

class _CodeBox extends StatelessWidget {
  const _CodeBox({required this.character, required this.caret});

  final String character;
  final bool caret;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    final filled = character.isNotEmpty;
    return Container(
      height: m.px(68),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: filled || caret
            ? LobbyProtoStyle.surface
            : LobbyProtoStyle.surfaceA(.82),
        borderRadius: BorderRadius.circular(m.px(18)),
        border: filled || caret
            ? null
            : Border.all(
                color: LobbyProtoStyle.inkA(.2),
                style: BorderStyle.solid,
              ),
        boxShadow: <BoxShadow>[
          if (caret)
            BoxShadow(color: LobbyProtoStyle.primary, spreadRadius: m.px(3)),
          if (filled || caret)
            BoxShadow(
              color: LobbyProtoStyle.primaryA(.1),
              blurRadius: m.px(16),
              offset: Offset(0, m.px(6)),
            ),
        ],
      ),
      child: filled
          ? MosiText(
              character,
              style: LobbyProtoStyle.text(m.px(30), weight: FontWeight.w900),
            )
          : caret
          ? const _Caret()
          : null,
    );
  }
}

class _Caret extends StatefulWidget {
  const _Caret();

  @override
  State<_Caret> createState() => _CaretState();
}

class _CaretState extends State<_Caret> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 1),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) => Opacity(
        opacity: _controller.value < .5 ? 1 : 0,
        child: Container(
          width: m.px(3),
          height: m.px(30),
          decoration: BoxDecoration(
            color: LobbyProtoStyle.primary,
            borderRadius: BorderRadius.circular(m.px(2)),
          ),
        ),
      ),
    );
  }
}
