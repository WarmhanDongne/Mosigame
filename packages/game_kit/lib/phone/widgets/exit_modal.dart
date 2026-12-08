// [exit_modal.dart] 휴대폰 게임 공용 퇴장 확인 전체 화면입니다.
//
// 게임별 퇴장 호출 API는 유지하고, 실제 확인 화면과 길게 누르기 동작을
// 이 파일에서 공통으로 관리합니다.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:game_kit/localization/game_locale.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';

const _exitPurple = Color(0xFF5A3FF0);
const _exitYellow = Color(0xFFF2E14C);
const _exitProgress = Color(0xFFA4D65E);
const _exitNavy = Color(0xFF0E0A3D);
const _exitInk = Color(0xFF111111);

/// 휴대폰 게임의 전체 화면 퇴장 확인입니다.
///
/// 나가기 버튼은 1.5초 동안 누르고 있어야 완료됩니다. 누르는 동안 초록색
/// 진행 표시가 차고, 손을 떼면 다시 비워집니다.
class SharedPhoneExitModal extends StatefulWidget {
  const SharedPhoneExitModal({
    super.key,
    required this.doorImage,
    this.characterId,
    required this.surfaceColor,
    required this.primaryColor,
    required this.titleColor,
    required this.descriptionColor,
    this.showSurface = true,
    this.showText = true,
    this.imageHeight,
    this.maxWidth = 380,
  });

  final Widget doorImage;
  final String? characterId;
  final Color surfaceColor;
  final Color primaryColor;
  final Color titleColor;
  final Color descriptionColor;
  final bool showSurface;
  final bool showText;
  final double? imageHeight;
  final double maxWidth;

  static Future<bool?> show(
    BuildContext context, {
    required Widget doorImage,
    required Color surfaceColor,
    required Color primaryColor,
    required Color titleColor,
    required Color descriptionColor,
    Offset? origin,
    bool showSurface = true,
    bool showText = true,
    double? imageHeight,
    double maxWidth = 380,
    String? characterId,
  }) {
    return showGeneralDialog<bool>(
      context: context,
      // 여는 버튼의 같은 터치가 새 전체 화면의 투명 barrier로 전달되어
      // 열리자마자 닫히지 않게 합니다. 취소는 '더 놀래요' 또는 시스템 뒤로가기로
      // 명시적으로 처리합니다.
      barrierDismissible: false,
      barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
      barrierColor: Colors.transparent,
      transitionDuration: const Duration(milliseconds: 260),
      pageBuilder: (_, _, _) => Material(
        color: Colors.transparent,
        child: SharedPhoneExitModal(
          doorImage: doorImage,
          characterId: characterId,
          surfaceColor: surfaceColor,
          primaryColor: primaryColor,
          titleColor: titleColor,
          descriptionColor: descriptionColor,
          showSurface: showSurface,
          showText: showText,
          imageHeight: imageHeight,
          maxWidth: maxWidth,
        ),
      ),
      transitionBuilder: (_, animation, _, child) => FadeTransition(
        opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
        child: child,
      ),
    );
  }

  @override
  State<SharedPhoneExitModal> createState() => _SharedPhoneExitModalState();
}

class _SharedPhoneExitModalState extends State<SharedPhoneExitModal> {
  Timer? _holdTimer;
  double _holdProgress = 0;
  bool _longPressRecognized = false;

  @override
  void dispose() {
    _holdTimer?.cancel();
    super.dispose();
  }

  void _startHold() {
    _holdTimer?.cancel();
    _longPressRecognized = false;
    setState(() => _holdProgress = 0);
    _holdTimer = Timer.periodic(const Duration(milliseconds: 16), (timer) {
      if (!mounted) return timer.cancel();
      final next = _holdProgress + 16 / 1500;
      if (next >= 1) {
        timer.cancel();
        _holdTimer = null;
        setState(() => _holdProgress = 1);
        Navigator.of(context).pop(true);
      } else {
        setState(() => _holdProgress = next);
      }
    });
  }

  void _cancelHold() {
    _holdTimer?.cancel();
    _holdTimer = null;
    if (mounted) setState(() => _holdProgress = 0);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _exitPurple,
      body: SafeArea(
        bottom: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final landscape = constraints.maxWidth > constraints.maxHeight;
            return Stack(
              children: [
                const Positioned.fill(child: _ExitBackdrop()),
                Positioned.fill(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(
                      landscape ? 28 : 24,
                      landscape ? 18 : 66,
                      landscape ? 28 : 24,
                      landscape ? 96 : 122,
                    ),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: widget.maxWidth,
                          minHeight: landscape
                              ? constraints.maxHeight - 114
                              : 0,
                        ),
                        child: _buildContent(landscape),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: landscape ? 28 : 20,
                  right: landscape ? 28 : 20,
                  bottom: 26,
                  height: 58,
                  child: _buildActions(),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildContent(bool landscape) {
    final iconSize = landscape ? 112.0 : 150.0;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildAvatar(iconSize),
        SizedBox(height: landscape ? 14 : 28),
        Text(
          '게임과 그룹에서 나갈까요?'.localized,
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: MosiFonts.sans(
            size: landscape ? 24 : 28,
            weight: FontWeight.w900,
            height: 1.3,
            color: Colors.white,
          ),
        ),
        SizedBox(height: landscape ? 18 : 24),
        _buildWarning(),
      ],
    );
  }

  Widget _buildAvatar(double size) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: _exitYellow,
            shape: BoxShape.circle,
            border: Border.all(color: _exitInk, width: 3),
            boxShadow: const [
              BoxShadow(color: Color(0x73000000), offset: Offset(5, 5)),
            ],
          ),
          child: widget.characterId == null
              ? Icon(
                  Icons.person_outline_rounded,
                  size: size * .61,
                  color: _exitNavy,
                )
              : MosiFace(characterId: widget.characterId, size: size * .82),
        ),
        Positioned(
          right: -70,
          top: -6,
          child: Transform.rotate(
            angle: .105,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border.fromBorderSide(
                  BorderSide(color: _exitInk, width: 2.5),
                ),
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(12),
                  topRight: Radius.circular(12),
                  bottomRight: Radius.circular(12),
                  bottomLeft: Radius.circular(2),
                ),
              ),
              child: Text(
                '정말 갈 거예요?',
                style: TextStyle(
                  fontFamily: 'IBMPlexSansKR',
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: _exitInk,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildWarning() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: .08),
        border: Border.all(
          color: Colors.white.withValues(alpha: .30),
          width: 2,
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.error_rounded, color: _exitYellow, size: 21),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              '나가면 이 게임에 다시 들어올 수 없어요. 그룹에 다시 들어오려면 방 코드를 입력해야 해요.'.localized,
              style: MosiFonts.sans(
                size: 13,
                weight: FontWeight.w700,
                height: 1.5,
                color: Colors.white.withValues(alpha: .88),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActions() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 나가기 버튼을 flex로 나누면 좁은 휴대폰에서 오른쪽 버튼에 밀려
        // 한글이 세로로 찌그러집니다. 시안처럼 고정 너비를 확보하고,
        // 남은 공간만 계속하기 버튼이 사용하도록 합니다.
        SizedBox(width: 104, child: _buildHoldExitButton()),
        const SizedBox(width: 12),
        Expanded(child: _buildStayButton()),
      ],
    );
  }

  Widget _buildHoldExitButton() {
    return Semantics(
      button: true,
      label: '길게 눌러 나가기'.localized,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _startHold(),
        onTapUp: (_) {
          _longPressRecognized = false;
          _cancelHold();
        },
        // Tap recognizer가 길게 누르기 전 취소된 경우에만 진행을 되돌립니다.
        // 길게 누르기가 시작된 뒤의 종료는 LongPress 이벤트에서 처리합니다.
        onTapCancel: () {
          Future<void>.microtask(() {
            if (mounted && !_longPressRecognized) _cancelHold();
          });
        },
        onLongPressStart: (_) => _longPressRecognized = true,
        onLongPressEnd: (_) {
          _longPressRecognized = false;
          _cancelHold();
        },
        onLongPressCancel: () {
          _longPressRecognized = false;
          _cancelHold();
        },
        child: Builder(
          builder: (context) {
            return Container(
              height: 58,
              alignment: Alignment.center,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: Colors.transparent,
                border: Border.all(
                  color: Colors.white.withValues(alpha: .65),
                  width: 2,
                ),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: _holdProgress,
                    child: const ColoredBox(color: _exitProgress),
                  ),
                  Center(
                    child: Text(
                      '나가기'.localized,
                      style: MosiFonts.sans(
                        size: 16,
                        weight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildStayButton() {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => Navigator.of(context).pop(false),
      child: Container(
        height: 58,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: const Color(0xFFA4D65E),
          border: Border.all(color: _exitInk, width: 3),
          borderRadius: BorderRadius.circular(8),
          boxShadow: const [BoxShadow(color: _exitInk, offset: Offset(4, 4))],
        ),
        child: Text(
          '더 놀래요'.localized,
          style: MosiFonts.sans(
            size: 17,
            weight: FontWeight.w700,
            color: _exitInk,
          ),
        ),
      ),
    );
  }
}

class _ExitBackdrop extends StatelessWidget {
  const _ExitBackdrop();

  @override
  Widget build(BuildContext context) =>
      CustomPaint(painter: _ExitBackdropPainter());
}

class _ExitBackdropPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    _mark(canvas, const Offset(-96, -72), 300, -.24, .16);
    _mark(canvas, Offset(size.width - 118, size.height - 228), 360, .14, .11);
  }

  void _mark(
    Canvas canvas,
    Offset origin,
    double size,
    double angle,
    double opacity,
  ) {
    final paint = Paint()..color = Colors.white.withValues(alpha: opacity);
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(0, 0, size * .714, size * .238),
          Radius.circular(size * .071),
        ),
      )
      ..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(size * .762, 0, size * .238, size * .714),
          Radius.circular(size * .071),
        ),
      )
      ..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(size * .286, size * .762, size * .714, size * .238),
          Radius.circular(size * .071),
        ),
      )
      ..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(0, size * .286, size * .238, size * .714),
          Radius.circular(size * .071),
        ),
      );
    canvas.save();
    canvas.translate(origin.dx, origin.dy);
    canvas.rotate(angle);
    canvas.drawPath(path, paint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
