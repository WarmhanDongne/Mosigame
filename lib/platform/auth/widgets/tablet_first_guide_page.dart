import 'package:flutter/material.dart';
import 'package:game_kit/localization/game_locale.dart';
import 'package:game_kit/mosi_ui/mosi_pressable.dart';
import 'package:game_kit/mosi_ui/mosi_text.dart';
import 'package:project00/gen/assets.gen.dart';
import 'package:project00/platform/home/newgui/common/lobby_brand.dart';
import 'package:project00/platform/home/newgui/common/lobby_canvas.dart';
import 'package:project00/platform/home/newgui/common/lobby_controls.dart';
import 'package:project00/platform/theme/lobby_prototype_style.dart';
import 'package:project00/platform/update/app_update_gate.dart'
    show appUpdateAndroidStoreUrl, appUpdateIosStoreUrl;
import 'package:qr_flutter/qr_flutter.dart';

//=======================태블릿 첫 사용 안내(새 로비 디자인)==============================
// 시안 'FirstGuide'(태블릿 첫 사용 안내)입니다. 네 단계가 같은 탁자를 같은
// 자리에서 보여 주므로, 넘기면 탁자는 그대로이고 사람과 기기만 바뀝니다.
//
// 가로는 왼쪽 글 + 오른쪽 그림, 세로는 위 그림 + 아래 글입니다.

/// 태블릿 첫 사용 안내 한 화면입니다. 단계는 바깥(`FirstLaunchGuide`)이 정합니다.
class TabletFirstGuidePage extends StatelessWidget {
  const TabletFirstGuidePage({
    super.key,
    required this.index,
    required this.onPrev,
    required this.onNext,
  });

  /// 안내 단계 수입니다.
  static const int stepCount = 4;

  /// 0부터 시작하는 지금 단계입니다.
  final int index;

  /// 첫 단계에서는 null입니다.
  final VoidCallback? onPrev;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final wide = constraints.maxWidth >= constraints.maxHeight;
      return LobbyCanvas(
        design: wide
            ? LobbyProtoStyle.tabletCanvas
            : LobbyProtoStyle.tabletCanvas.flipped,
        builder: (context, m) => SafeArea(child: wide ? _wide(m) : _tall(m)),
      );
    },
  );

  Widget _wide(LobbyMetrics m) => Stack(
    children: <Widget>[
      // 그림 비율을 지키며 오른쪽 끝에 붙입니다.
      Positioned(
        right: 0,
        top: 0,
        bottom: m.px(26),
        width: m.px(_GuideScene.width),
        child: Center(child: _GuideScene(index: index)),
      ),
      Positioned(
        left: m.px(56),
        top: m.px(42),
        child: const LobbyBrandMark(height: 36),
      ),
      Positioned(
        left: m.px(56),
        top: m.px(168),
        bottom: m.px(224),
        width: m.px(372),
        child: _GuideText(index: index),
      ),
      Positioned(
        left: m.px(56),
        bottom: m.px(80),
        child: _GuideControls(index: index, onPrev: onPrev, onNext: onNext),
      ),
    ],
  );

  Widget _tall(LobbyMetrics m) => Padding(
    padding: m.insets(left: 56, top: 42, right: 56, bottom: 64),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const LobbyBrandMark(height: 36),
        Expanded(
          flex: 6,
          child: Center(
            child: FittedBox(child: _GuideScene(index: index)),
          ),
        ),
        Expanded(flex: 4, child: _GuideText(index: index)),
        SizedBox(height: m.px(20)),
        _GuideControls(index: index, onPrev: onPrev, onNext: onNext),
      ],
    ),
  );
}

/// 동작 줄이기를 켠 기기에서는 바로 바꿉니다.
Duration _motion(BuildContext context, int milliseconds) =>
    MediaQuery.disableAnimationsOf(context)
    ? Duration.zero
    : Duration(milliseconds: milliseconds);

//=======================그림==============================
class _GuideScene extends StatelessWidget {
  const _GuideScene({required this.index});

  final int index;

  /// 시안에서 그림이 차지하는 크기입니다.
  static const double width = 800;
  static const double height = 599;

  /// 앞뒤 단계의 그림이 옆으로 물러나 있는 거리(그림 너비 비율)입니다.
  static const double _slide = .035;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    final guide = Assets.images.guide;
    final scenes = <AssetGenImage>[
      guide.firstGuide1,
      guide.firstGuide2,
      guide.firstGuide3,
      guide.firstGuide4,
    ];
    final last = index == scenes.length - 1;
    return SizedBox(
      width: m.px(width),
      height: m.px(height),
      child: Stack(
        clipBehavior: Clip.none,
        children: <Widget>[
          for (var i = 0; i < scenes.length; i++)
            Positioned.fill(
              child: AnimatedSlide(
                offset: Offset(
                  i == index
                      ? 0
                      : i < index
                      ? -_slide
                      : _slide,
                  0,
                ),
                duration: _motion(context, 600),
                curve: MosiPressable.curve,
                child: AnimatedOpacity(
                  opacity: i == index ? 1 : 0,
                  duration: _motion(context, 450),
                  curve: Curves.easeOut,
                  child: scenes[i].image(
                    fit: BoxFit.contain,
                    excludeFromSemantics: true,
                  ),
                ),
              ),
            ),
          Positioned(
            left: m.px(210),
            top: m.px(444),
            child: _SceneChip(label: _GuideCopy.shared, visible: last),
          ),
          Positioned(
            left: m.px(494),
            top: m.px(572),
            child: _SceneChip(label: _GuideCopy.private, visible: last),
          ),
        ],
      ),
    );
  }
}

/// 마지막 그림에서 태블릿과 휴대폰이 무엇인지 알려 주는 이름표입니다.
class _SceneChip extends StatelessWidget {
  const _SceneChip({required this.label, required this.visible});

  final String label;
  final bool visible;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    return ExcludeSemantics(
      excluding: !visible,
      child: AnimatedOpacity(
        opacity: visible ? 1 : 0,
        duration: _motion(context, 400),
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: m.px(16),
            vertical: m.px(9),
          ),
          decoration: BoxDecoration(
            color: LobbyProtoStyle.surface,
            borderRadius: BorderRadius.circular(m.px(99)),
            boxShadow: LobbyProtoStyle.floatShadow(m.scale * .5),
          ),
          child: MosiText(
            label,
            style: LobbyProtoStyle.text(
              m.px(16),
              weight: FontWeight.w700,
              height: 1.35,
              locale: Localizations.maybeLocaleOf(context),
            ),
          ),
        ),
      ),
    );
  }
}

//=======================글==============================
class _GuideText extends StatelessWidget {
  const _GuideText({required this.index});

  final int index;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    final locale = Localizations.maybeLocaleOf(context);
    final (title, body) = _GuideCopy.steps[index];
    return AnimatedSwitcher(
      duration: _motion(context, 420),
      reverseDuration: _motion(context, 140),
      switchInCurve: const Interval(.2, 1, curve: Curves.easeOutCubic),
      layoutBuilder: (current, previous) => Stack(
        alignment: Alignment.topLeft,
        children: <Widget>[...previous, ?current],
      ),
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, .04),
            end: Offset.zero,
          ).animate(animation),
          child: child,
        ),
      ),
      child: Align(
        key: ValueKey(index),
        alignment: Alignment.topLeft,
        // 글자가 긴 언어나 큰 글자 설정에서도 버튼을 덮지 않게 줄입니다.
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.topLeft,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              MosiText(
                title,
                style: LobbyProtoStyle.text(
                  m.px(52),
                  weight: FontWeight.w900,
                  height: 1.23,
                  letterSpacing: m.px(-1.6),
                  locale: locale,
                ),
              ),
              SizedBox(height: m.px(20)),
              MosiText(
                body,
                style: LobbyProtoStyle.text(
                  m.px(19),
                  height: 1.63,
                  color: LobbyProtoStyle.textBody,
                  locale: locale,
                ),
              ),
              if (index == _GuideCopy.installStep) ...<Widget>[
                SizedBox(height: m.px(26)),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    const _StoreCard(
                      url: appUpdateIosStoreUrl,
                      name: 'App Store',
                    ),
                    SizedBox(width: m.px(14)),
                    const _StoreCard(
                      url: appUpdateAndroidStoreUrl,
                      name: 'Google Play',
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// 휴대폰 카메라로 찍으면 앱 받는 곳이 열리는 QR 카드입니다.
class _StoreCard extends StatelessWidget {
  const _StoreCard({required this.url, required this.name});

  final String url;
  final String name;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    return Container(
      width: m.px(128),
      padding: m.insets(top: 16, bottom: 12),
      decoration: BoxDecoration(
        color: LobbyProtoStyle.surface,
        borderRadius: BorderRadius.circular(m.px(20)),
        border: Border.all(color: LobbyProtoStyle.modalBorder),
        boxShadow: LobbyProtoStyle.glassShadow(m.scale),
      ),
      child: Column(
        children: <Widget>[
          SizedBox.square(
            dimension: m.px(96),
            child: QrImageView(
              data: url,
              padding: EdgeInsets.zero,
              semanticsLabel: name,
              eyeStyle: const QrEyeStyle(
                eyeShape: QrEyeShape.square,
                color: LobbyProtoStyle.ink,
              ),
              dataModuleStyle: const QrDataModuleStyle(
                dataModuleShape: QrDataModuleShape.square,
                color: LobbyProtoStyle.ink,
              ),
            ),
          ),
          SizedBox(height: m.px(10)),
          MosiText(
            name,
            style: LobbyProtoStyle.text(
              m.px(14),
              weight: FontWeight.w700,
              height: 1.3,
            ),
          ),
        ],
      ),
    );
  }
}

//=======================조작부==============================
class _GuideControls extends StatelessWidget {
  const _GuideControls({
    required this.index,
    required this.onPrev,
    required this.onNext,
  });

  final int index;
  final VoidCallback? onPrev;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    const count = TabletFirstGuidePage.stepCount;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            for (var i = 0; i < count; i++)
              Padding(
                padding: m.insets(right: 8),
                child: AnimatedContainer(
                  duration: _motion(context, 250),
                  width: m.px(i == index ? 28 : 10),
                  height: m.px(10),
                  decoration: BoxDecoration(
                    color: i == index
                        ? LobbyProtoStyle.primary
                        : LobbyProtoStyle.primaryA(.25),
                    borderRadius: BorderRadius.circular(m.px(99)),
                  ),
                ),
              ),
            SizedBox(width: m.px(10)),
            MosiText(
              '${index + 1} / $count',
              style: LobbyProtoStyle.text(
                m.px(16),
                weight: FontWeight.w700,
                color: LobbyProtoStyle.textSubtle,
              ),
            ),
          ],
        ),
        SizedBox(height: m.px(34)),
        // 다음 버튼은 단계가 바뀌어도 같은 자리에 있어 계속 누르면 넘어갑니다.
        Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            SizedBox(
              width: m.px(220),
              child: LobbyPrimaryButton(
                key: const ValueKey('first-launch-guide-next'),
                label: index == count - 1 ? _GuideCopy.start : _GuideCopy.next,
                onPressed: onNext,
              ),
            ),
            SizedBox(width: m.px(12)),
            if (onPrev != null)
              MosiPressable(
                key: const ValueKey('first-launch-guide-prev'),
                onPressed: onPrev,
                builder: (context, pressed) => AnimatedOpacity(
                  opacity: pressed ? .6 : 1,
                  duration: MosiPressable.pressDuration,
                  child: Container(
                    height: m.px(64),
                    constraints: BoxConstraints(minWidth: m.px(104)),
                    padding: EdgeInsets.symmetric(horizontal: m.px(16)),
                    alignment: Alignment.center,
                    child: MosiText(
                      _GuideCopy.back,
                      style: LobbyProtoStyle.text(
                        m.px(19),
                        weight: FontWeight.w700,
                        color: LobbyProtoStyle.primary,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

//=======================문구==============================
abstract final class _GuideCopy {
  /// 앱 받기 QR이 나오는 단계입니다.
  static const int installStep = 1;

  static List<(String title, String body)> get steps => <(String, String)>[
    (
      GameLocale.select(
        ko: '태블릿을\n가운데에',
        en: 'Tablet in\nthe middle',
        zhHans: '平板放在\n桌子中间',
        zhHant: '平板放在\n桌子中間',
      ),
      GameLocale.select(
        ko: '로그인 없이 바로 방이 생겨요.\n친구들은 화면의 QR과 방 코드로\n들어옵니다.',
        en: 'A room opens right away, no sign-in.\nFriends join with the QR\nor room code on screen.',
        zhHans: '无需登录，马上就有房间。\n朋友们用屏幕上的二维码\n和房间码加入。',
        zhHant: '無需登入，馬上就有房間。\n朋友們用畫面上的 QR 碼\n和房間碼加入。',
      ),
    ),
    (
      GameLocale.select(
        ko: '휴대폰에\n모시겜 받기',
        en: 'Get the app\non phones',
        zhHans: '在手机上\n下载应用',
        zhHant: '在手機上\n下載應用程式',
      ),
      GameLocale.select(
        ko: '함께할 사람은 각자 휴대폰에\n모시겜 앱을 받아요.',
        en: 'Everyone playing gets MosiGame\non their own phone.',
        zhHans: '一起玩的人各自在手机上\n下载 MosiGame。',
        zhHant: '一起玩的人各自在手機上\n下載 MosiGame。',
      ),
    ),
    (
      GameLocale.select(
        ko: 'QR 찍고\n들어오기',
        en: 'Scan the QR\nto join',
        zhHans: '扫描二维码\n加入房间',
        zhHant: '掃描 QR 碼\n加入房間',
      ),
      GameLocale.select(
        ko: '휴대폰으로 태블릿의 QR을 비추면\n바로 같은 방에 들어와요.\n방 코드 5자리를 입력해도 됩니다.',
        en: "Point your phone at the tablet's QR\nand you're in the same room.\nThe 5-letter room code works too.",
        zhHans: '用手机对准平板上的二维码，\n马上进入同一个房间。\n也可以输入 5 位房间码。',
        zhHant: '用手機對準平板上的 QR 碼，\n馬上進入同一個房間。\n也可以輸入 5 位房間碼。',
      ),
    ),
    (
      GameLocale.select(
        ko: '둘러앉아\n게임 시작',
        en: 'Sit around\nand play',
        zhHans: '围坐一起\n开始游戏',
        zhHant: '圍坐一起\n開始遊戲',
      ),
      GameLocale.select(
        ko: '태블릿은 모두가 함께 보는 게임판,\n휴대폰은 나만 보는 카드예요.',
        en: 'The tablet is the board everyone shares,\nyour phone is the hand only you see.',
        zhHans: '平板是大家一起看的游戏桌，\n手机是只有自己能看的手牌。',
        zhHant: '平板是大家一起看的遊戲桌，\n手機是只有自己能看的手牌。',
      ),
    ),
  ];

  static String get shared => GameLocale.select(
    ko: '함께 보는 화면',
    en: 'Shared screen',
    zhHans: '大家一起看',
    zhHant: '大家一起看',
  );

  static String get private => GameLocale.select(
    ko: '나만 보는 화면',
    en: 'Only for you',
    zhHans: '只有自己看',
    zhHant: '只有自己看',
  );

  static String get next =>
      GameLocale.select(ko: '다음', en: 'Next', zhHans: '下一步', zhHant: '下一步');

  static String get back =>
      GameLocale.select(ko: '이전', en: 'Back', zhHans: '上一步', zhHant: '上一步');

  static String get start => GameLocale.select(
    ko: '시작하기',
    en: 'Get started',
    zhHans: '开始',
    zhHant: '開始',
  );
}
