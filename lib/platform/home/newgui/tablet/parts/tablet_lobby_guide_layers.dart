import 'package:flutter/material.dart';
import 'package:game_kit/mosi_ui/mosi_pressable.dart';
import 'package:project00/platform/home/newgui/common/lobby_canvas.dart';
import 'package:project00/platform/home/newgui/common/lobby_controls.dart';
import 'package:project00/platform/home/newgui/common/lobby_models.dart';
import 'package:project00/platform/home/newgui/common/lobby_strings.dart';
import 'package:project00/platform/theme/lobby_prototype_style.dart';
import 'package:project00/platform/theme/platform_paints.dart';

/// 이용 설명 화면의 제목과 아래 조작부입니다. 설명 카드는 구 위에 뜹니다.
class TabletLobbyHowLayer extends StatelessWidget {
  const TabletLobbyHowLayer({
    super.key,
    required this.step,
    required this.onStep,
    required this.onClose,
  });

  /// 0부터 3까지입니다.
  final int step;
  final ValueChanged<int> onStep;
  final VoidCallback onClose;

  static const int stepCount = 4;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    final locale = Localizations.maybeLocaleOf(context);
    final first = step == 0;
    final last = step == stepCount - 1;
    return Padding(
      padding: EdgeInsets.fromLTRB(m.px(48), m.px(32), m.px(48), m.px(40)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(height: m.px(28)),
          Text(
            TabletLobbyText.howTitle,
            style: LobbyProtoStyle.text(
              m.px(36),
              weight: FontWeight.w900,
              letterSpacing: m.px(-.8),
              locale: locale,
            ),
          ),
          SizedBox(height: m.px(8)),
          Text(
            TabletLobbyText.howSub,
            style: LobbyProtoStyle.text(
              m.px(16),
              color: LobbyProtoStyle.textMuted,
              locale: locale,
            ),
          ),
          const Spacer(),
          Row(
            children: <Widget>[
              SizedBox(width: m.px(220)),
              Expanded(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    LobbyCircleButton(
                      icon: Icons.chevron_left_rounded,
                      semanticLabel: TabletLobbyText.aPrevH,
                      onPressed: first ? null : () => onStep(step - 1),
                    ),
                    SizedBox(width: m.px(18)),
                    for (var i = 0; i < stepCount; i++)
                      _Dot(index: i, current: step, onPressed: () => onStep(i)),
                    SizedBox(width: m.px(18)),
                    LobbyCircleButton(
                      icon: Icons.chevron_right_rounded,
                      semanticLabel: TabletLobbyText.aNextH,
                      onPressed: last ? null : () => onStep(step + 1),
                    ),
                  ],
                ),
              ),
              SizedBox(
                width: m.px(220),
                child: Align(
                  alignment: Alignment.centerRight,
                  child: last
                      ? LobbyPrimaryButton(
                          key: const ValueKey('lobby-how-done'),
                          label: TabletLobbyText.gotIt,
                          onPressed: onClose,
                          horizontalPadding: 40,
                        )
                      : LobbyPrimaryButton(
                          key: const ValueKey('lobby-how-next'),
                          label: TabletLobbyText.next,
                          onPressed: () => onStep(step + 1),
                          horizontalPadding: 28,
                          trailingIcon: Icon(
                            Icons.chevron_right_rounded,
                            size: m.px(20),
                            color: LobbyProtoStyle.surface,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot({
    required this.index,
    required this.current,
    required this.onPressed,
  });

  final int index;
  final int current;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    final active = index == current;
    return MosiPressable(
      onPressed: onPressed,
      semanticLabel: TabletLobbyText.stepLabel(index + 1),
      builder: (context, pressed) => SizedBox(
        width: m.px(28),
        height: m.px(44),
        child: Center(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            width: m.px(active ? 26 : 10),
            height: m.px(10),
            decoration: BoxDecoration(
              color: active
                  ? LobbyProtoStyle.primary
                  : LobbyProtoStyle.primaryA(.25),
              borderRadius: BorderRadius.circular(m.px(999)),
            ),
          ),
        ),
      ),
    );
  }
}

/// 구 위에 뜨는 설명 카드 한 장입니다.
class TabletLobbyHowCard extends StatelessWidget {
  const TabletLobbyHowCard({super.key, required this.index});

  /// 0부터 3까지입니다.
  final int index;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    final locale = Localizations.maybeLocaleOf(context);
    final titles = <String>[
      TabletLobbyText.h1t,
      TabletLobbyText.h2t,
      TabletLobbyText.h3t,
      TabletLobbyText.h4t,
    ];
    final bodies = <String>[
      TabletLobbyText.h1d,
      TabletLobbyText.h2d,
      TabletLobbyText.h3d,
      TabletLobbyText.h4d,
    ];
    return Container(
      padding: EdgeInsets.all(m.px(28)),
      decoration: BoxDecoration(
        color: LobbyProtoStyle.surfaceA(.96),
        borderRadius: BorderRadius.circular(m.px(28)),
        border: Border.all(color: LobbyProtoStyle.border),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: LobbyProtoStyle.primaryA(.12),
            blurRadius: m.px(36),
            offset: Offset(0, m.px(12)),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Stack(
            children: <Widget>[
              SizedBox(
                height: m.px(158),
                width: double.infinity,
                child: Center(child: _HowArt(index: index)),
              ),
              Container(
                width: m.px(36),
                height: m.px(36),
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: LobbyProtoStyle.primary,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  '${index + 1}',
                  style: LobbyProtoStyle.text(
                    m.px(17),
                    weight: FontWeight.w700,
                    color: LobbyProtoStyle.surface,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: m.px(18)),
          Text(
            titles[index],
            style: LobbyProtoStyle.text(
              m.px(22),
              weight: FontWeight.w700,
              height: 1.35,
              locale: locale,
            ),
          ),
          SizedBox(height: m.px(8)),
          Expanded(
            child: Text(
              bodies[index],
              style: LobbyProtoStyle.text(
                m.px(15),
                height: 1.65,
                color: LobbyProtoStyle.textBody,
                locale: locale,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 설명 카드의 그림입니다. 고정 일러스트 색을 씁니다.
class _HowArt extends StatelessWidget {
  const _HowArt({required this.index});

  final int index;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    return SizedBox(
      width: m.px(246),
      height: m.px(150),
      child: switch (index) {
        0 => _tableArt(m),
        1 => _phoneArt(m),
        2 => _aroundArt(m),
        _ => _playArt(m),
      },
    );
  }

  Widget _tableArt(LobbyMetrics m) => Stack(
    children: <Widget>[
      Positioned(
        left: m.px(10),
        right: m.px(10),
        top: m.px(30),
        height: m.px(96),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: PlatformPaints.lobbyGuideTable,
            borderRadius: BorderRadius.all(
              Radius.elliptical(m.px(113), m.px(48)),
            ),
          ),
        ),
      ),
      Positioned(
        left: m.px(75),
        top: m.px(52),
        width: m.px(96),
        height: m.px(54),
        child: Container(
          padding: EdgeInsets.all(m.px(5)),
          decoration: BoxDecoration(
            color: LobbyProtoStyle.darkSurface,
            borderRadius: BorderRadius.circular(m.px(10)),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: LobbyProtoStyle.inkA(.25),
                blurRadius: m.px(16),
                offset: Offset(0, m.px(8)),
              ),
            ],
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: LobbyProtoStyle.primaryA(.6),
              borderRadius: BorderRadius.circular(m.px(6)),
            ),
          ),
        ),
      ),
    ],
  );

  Widget _phoneArt(LobbyMetrics m) => Center(
    child: Container(
      width: m.px(80),
      height: m.px(140),
      padding: EdgeInsets.symmetric(horizontal: m.px(6), vertical: m.px(10)),
      decoration: BoxDecoration(
        color: LobbyProtoStyle.darkSurface,
        borderRadius: BorderRadius.circular(m.px(16)),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: LobbyProtoStyle.inkA(.25),
            blurRadius: m.px(16),
            offset: Offset(0, m.px(8)),
          ),
        ],
      ),
      child: Container(
        decoration: BoxDecoration(
          color: PlatformPaints.lobbyGuideScreen,
          borderRadius: BorderRadius.circular(m.px(10)),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            _QrChecker(side: m.px(40), cell: m.px(10)),
            SizedBox(height: m.px(6)),
            Text(
              'K7M2Q',
              style: LobbyProtoStyle.text(
                m.px(11),
                weight: FontWeight.w900,
                letterSpacing: m.px(2),
              ),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _aroundArt(LobbyMetrics m) => Stack(
    children: <Widget>[
      Positioned(
        left: m.px(81),
        top: m.px(48),
        width: m.px(84),
        height: m.px(54),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: LobbyProtoStyle.darkSurface,
            borderRadius: BorderRadius.circular(m.px(10)),
          ),
        ),
      ),
      _dot(m, left: m.px(106), top: m.px(6)),
      _dot(m, left: m.px(106), top: m.px(110)),
      _dot(m, left: m.px(18), top: m.px(58)),
      _dot(m, left: m.px(194), top: m.px(58)),
    ],
  );

  Widget _dot(LobbyMetrics m, {required double left, required double top}) =>
      Positioned(
        left: left,
        top: top,
        width: m.px(34),
        height: m.px(34),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: LobbyProtoStyle.primarySoft,
            shape: BoxShape.circle,
            border: Border.all(color: LobbyProtoStyle.primaryA(.35)),
          ),
        ),
      );

  Widget _playArt(LobbyMetrics m) => Stack(
    children: <Widget>[
      Positioned(
        left: m.px(8),
        top: m.px(30),
        width: m.px(130),
        height: m.px(86),
        child: Container(
          padding: EdgeInsets.all(m.px(6)),
          decoration: BoxDecoration(
            color: LobbyProtoStyle.darkSurface,
            borderRadius: BorderRadius.circular(m.px(12)),
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: PlatformPaints.lobbyGuideBoard,
              borderRadius: BorderRadius.circular(m.px(7)),
            ),
          ),
        ),
      ),
      Positioned(
        right: m.px(14),
        top: m.px(14),
        width: m.px(62),
        height: m.px(112),
        child: Container(
          decoration: BoxDecoration(
            color: LobbyProtoStyle.darkSurface,
            borderRadius: BorderRadius.circular(m.px(13)),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: LobbyProtoStyle.inkA(.25),
                blurRadius: m.px(16),
                offset: Offset(0, m.px(8)),
              ),
            ],
          ),
          child: Stack(
            children: <Widget>[
              Positioned(
                left: m.px(12),
                top: m.px(30),
                width: m.px(38),
                height: m.px(52),
                child: Container(
                  decoration: BoxDecoration(
                    color: PlatformPaints.lobbyGuideCard,
                    borderRadius: BorderRadius.circular(m.px(5)),
                    border: Border.all(
                      color: PlatformPaints.lobbyGuideCardEdge,
                      width: m.px(3),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      Positioned(
        right: m.px(4),
        top: m.px(4),
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: m.px(8), vertical: m.px(3)),
          decoration: BoxDecoration(
            color: PlatformPaints.lobbyGuideTurn,
            borderRadius: BorderRadius.circular(m.px(999)),
          ),
          child: Text(
            TabletLobbyText.myTurn,
            style: LobbyProtoStyle.text(
              m.px(10),
              weight: FontWeight.w700,
              color: LobbyProtoStyle.surface,
            ),
          ),
        ),
      ),
    ],
  );
}

/// 설명 그림에 들어가는 작은 QR 모양입니다.
class _QrChecker extends StatelessWidget {
  const _QrChecker({required this.side, required this.cell});

  final double side;
  final double cell;

  @override
  Widget build(BuildContext context) {
    final count = (side / cell).round();
    return SizedBox(
      width: side,
      height: side,
      child: Column(
        children: <Widget>[
          for (var y = 0; y < count; y++)
            Expanded(
              child: Row(
                children: <Widget>[
                  for (var x = 0; x < count; x++)
                    Expanded(
                      child: ColoredBox(
                        color: (x + y).isEven
                            ? LobbyProtoStyle.ink
                            : LobbyProtoStyle.surface,
                        child: const SizedBox.expand(),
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

/// 구 위에 뜨는 언어 선택 판입니다.
class TabletLobbyLanguagePanel extends StatelessWidget {
  const TabletLobbyLanguagePanel({
    super.key,
    required this.options,
    required this.selected,
    required this.onSelect,
  });

  final List<LobbyLanguageOption> options;
  final String selected;
  final ValueChanged<LobbyLanguageOption> onSelect;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    final locale = Localizations.maybeLocaleOf(context);
    return Container(
      padding: EdgeInsets.all(m.px(28)),
      decoration: BoxDecoration(
        color: LobbyProtoStyle.surfaceA(.96),
        borderRadius: BorderRadius.circular(m.px(28)),
        border: Border.all(color: LobbyProtoStyle.border),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: LobbyProtoStyle.primaryA(.12),
            blurRadius: m.px(36),
            offset: Offset(0, m.px(12)),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            TabletLobbyText.lang,
            style: LobbyProtoStyle.text(
              m.px(24),
              weight: FontWeight.w900,
              locale: locale,
            ),
          ),
          SizedBox(height: m.px(2)),
          Text(
            TabletLobbyText.langSub,
            style: LobbyProtoStyle.text(
              m.px(14),
              color: LobbyProtoStyle.textMuted,
              locale: locale,
            ),
          ),
          SizedBox(height: m.px(14)),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                for (final option in options)
                  LobbyLanguageTile(
                    option: option,
                    selected: option.code == selected,
                    onPressed: () => onSelect(option),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
