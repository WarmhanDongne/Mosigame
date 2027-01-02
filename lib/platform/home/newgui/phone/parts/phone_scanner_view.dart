import 'dart:async';

import 'package:flutter/material.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:game_kit/mosi_ui/mosi_text.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:project00/platform/home/newgui/common/lobby_canvas.dart';
import 'package:project00/platform/home/newgui/common/lobby_controls.dart';
import 'package:project00/platform/home/newgui/common/lobby_strings.dart';
import 'package:project00/platform/theme/lobby_prototype_style.dart';
import 'package:project00/platform/theme/lobby_scanner_tokens.dart';

/// 네모 안에서 지금 하는 일입니다.
enum PhoneScannerPhase { scanning, joining, found }

/// 마지막으로 쓴 QR입니다.
///
/// 방에서 나오면 로비가 새로 그려지는데, 그때도 태블릿 QR을 비추고 있으면 방금
/// 나온 방에 바로 다시 들어가게 됩니다. 로비 바깥이 이 값을 갖고 있어 막습니다.
class PhoneScanMemory {
  String? usedCode;
}

/// 휴대폰 로비 네모 안의 진짜 카메라입니다. 방 QR을 읽어 [onCode]로 알립니다.
///
/// 카메라는 [enabled]이면서 이 화면이 맨 앞에 보일 때만 켭니다. 팝업이나 다른
/// 화면이 덮거나 앱이 뒤로 가면 끕니다.
class PhoneScannerView extends StatefulWidget {
  const PhoneScannerView({
    super.key,
    required this.enabled,
    required this.onCode,
    this.phase = PhoneScannerPhase.scanning,
    this.memory,
    this.onPermissionDenied,
  });

  final bool enabled;
  final ValueChanged<String> onCode;
  final PhoneScannerPhase phase;
  final PhoneScanMemory? memory;

  /// 카메라 허용을 눌렀는데도 권한이 없을 때 부릅니다.
  final VoidCallback? onPermissionDenied;

  @override
  State<PhoneScannerView> createState() => _PhoneScannerViewState();
}

class _PhoneScannerViewState extends State<PhoneScannerView>
    with WidgetsBindingObserver {
  static final RegExp _roomCode = RegExp(r'^[A-Z0-9]{5}$');

  final MobileScannerController _camera = MobileScannerController(
    autoStart: false,
    formats: const <BarcodeFormat>[BarcodeFormat.qrCode],
  );
  late final PhoneScanMemory _memory = widget.memory ?? PhoneScanMemory();
  Timer? _forgetUsedCode;

  /// 방금 쓴 QR을 아직 비추고 있어, 다시 들어갈지 버튼으로 묻는 중입니다.
  bool _sameCode = false;
  bool _visible = true;
  bool _resumed = true;
  bool _running = false;
  bool _syncing = false;
  MobileScannerErrorCode? _failure;

  bool get _wanted => widget.enabled && _visible && _resumed;

  @override
  void initState() {
    super.initState();
    final binding = WidgetsBinding.instance..addObserver(this);
    final lifecycle = binding.lifecycleState;
    _resumed = lifecycle == null || lifecycle == AppLifecycleState.resumed;
    _syncAfterFrame();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final visible =
        TickerMode.valuesOf(context).enabled &&
        (ModalRoute.isCurrentOf(context) ?? true);
    if (visible == _visible) return;
    _visible = visible;
    _syncAfterFrame();
  }

  @override
  void didUpdateWidget(PhoneScannerView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.enabled != widget.enabled) _syncAfterFrame();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _resumed = state == AppLifecycleState.resumed;
    unawaited(_syncCamera());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _forgetUsedCode?.cancel();
    // 켜는 중에 정리하면 카메라가 켜진 채 남습니다. 그때는 _syncCamera가 다 켠
    // 뒤에 끄고 정리합니다.
    if (!_syncing) unawaited(_camera.dispose());
    super.dispose();
  }

  void _syncAfterFrame() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (mounted) unawaited(_syncCamera());
  });

  /// 켜져 있어야 하는지와 실제 상태를 맞춥니다. 켜고 끄는 요청이 겹치지 않게
  /// 하나씩 처리합니다.
  Future<void> _syncCamera() async {
    if (_syncing) return;
    _syncing = true;
    while (mounted && _wanted != _running) {
      if (_running) {
        await _stop();
        if (mounted) setState(() => _running = false);
        continue;
      }
      final failure = await _start();
      if (!mounted) break;
      if (failure != null) {
        setState(() => _failure = failure);
        break;
      }
      setState(() {
        _running = true;
        _failure = null;
      });
      _watchUsedCode();
    }
    _syncing = false;
    if (!mounted) {
      await _stop();
      await _camera.dispose();
    }
  }

  Future<MobileScannerErrorCode?> _start() async {
    try {
      await _camera.start();
      // mobile_scanner는 시작 실패를 던지지 않고 상태에 저장합니다.
      return _camera.value.error?.errorCode;
    } on MobileScannerException catch (error) {
      return error.errorCode;
    }
  }

  Future<void> _stop() async {
    try {
      await _camera.stop();
    } on MobileScannerException {
      // 이미 꺼졌으면 할 일이 없습니다.
    }
  }

  /// 네모 안 버튼으로 카메라를 다시 켭니다.
  Future<void> _retryCamera() async {
    await _syncCamera();
    if (mounted && _failure == MobileScannerErrorCode.permissionDenied) {
      widget.onPermissionDenied?.call();
    }
  }

  void _handleDetect(BarcodeCapture capture) {
    if (!_running || !_wanted) return;
    for (final barcode in capture.barcodes) {
      final code = barcode.rawValue?.trim().toUpperCase();
      if (code == null || !_roomCode.hasMatch(code)) continue;
      if (code == _memory.usedCode) {
        _watchUsedCode();
        if (!_sameCode) setState(() => _sameCode = true);
        return;
      }
      _use(code);
      return;
    }
  }

  void _use(String code) {
    _forgetUsedCode?.cancel();
    _memory.usedCode = code;
    setState(() => _sameCode = false);
    widget.onCode(code);
  }

  /// 방금 쓴 QR은 치웠다가 다시 비출 때까지 자동으로 읽지 않습니다. 실패한 QR을
  /// 계속 비추는 동안 서버에 거듭 묻는 일도 막습니다.
  void _watchUsedCode() {
    if (_memory.usedCode == null) return;
    _forgetUsedCode?.cancel();
    _forgetUsedCode = Timer(LobbyScannerSpec.rescanGap, () {
      _memory.usedCode = null;
      if (mounted && _sameCode) setState(() => _sameCode = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final failure = _failure;
    final usedCode = _memory.usedCode;
    final scanning = widget.phase == PhoneScannerPhase.scanning;
    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        MobileScanner(
          controller: _camera,
          placeholderBuilder: (_) => const SizedBox.shrink(),
          errorBuilder: (_, _) => const SizedBox.shrink(),
          onDetect: _handleDetect,
        ),
        // 카메라가 꺼진 동안에는 멈춘 장면 대신 바탕을 덮어 둡니다.
        IgnorePointer(
          child: AnimatedOpacity(
            opacity: _running ? 0 : 1,
            duration: MosiMotion.of(context, MosiMotion.fade),
            child: const _ScannerBackdrop(),
          ),
        ),
        if (scanning && failure != null)
          _CameraFailure(
            permissionDenied:
                failure == MobileScannerErrorCode.permissionDenied,
            onRetry: () => unawaited(_retryCamera()),
          )
        else ...<Widget>[
          IgnorePointer(child: _CenteredFrame(scanning: scanning)),
          if (!scanning)
            _JoinProgress(found: widget.phase == PhoneScannerPhase.found),
          if (scanning && _running && _sameCode && usedCode != null)
            Align(
              alignment: Alignment.bottomCenter,
              child: _NoticeButton(
                key: const ValueKey('phone-scan-again'),
                bottom: LobbyScannerSpec.noticeButtonBottom,
                label: PhoneLobbyText.scanAgain,
                onPressed: () => _use(usedCode),
              ),
            ),
        ],
      ],
    );
  }
}

/// 카메라 없이 보여 주는 스캐너 그림입니다. 미리보기와 카메라를 켜기 전에 씁니다.
class PhoneScannerArt extends StatelessWidget {
  const PhoneScannerArt({super.key});

  @override
  Widget build(BuildContext context) => const Stack(
    fit: StackFit.expand,
    children: <Widget>[_ScannerBackdrop(), _CenteredFrame(scanning: true)],
  );
}

/// 카메라가 네모보다 길쭉해도 찍는 틀은 가운데에 정사각으로 둡니다.
class _CenteredFrame extends StatelessWidget {
  const _CenteredFrame({required this.scanning});

  final bool scanning;

  @override
  Widget build(BuildContext context) => Center(
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: SizedBox.square(
        dimension: LobbyMetrics.of(context).px(LobbyScannerSpec.size),
        child: PhoneScannerFrame(scanning: scanning),
      ),
    ),
  );
}

class _ScannerBackdrop extends StatelessWidget {
  const _ScannerBackdrop();

  @override
  Widget build(BuildContext context) => const DecoratedBox(
    decoration: BoxDecoration(
      gradient: RadialGradient(
        center: LobbyScannerSpec.glowCenter,
        radius: LobbyScannerSpec.glowRadius,
        colors: <Color>[
          LobbyProtoStyle.cameraSurface,
          LobbyProtoStyle.darkSurface,
        ],
        stops: LobbyScannerSpec.glowStops,
      ),
    ),
  );
}

/// 네 모서리와 위아래로 오가는 스캔선입니다.
class PhoneScannerFrame extends StatefulWidget {
  const PhoneScannerFrame({super.key, required this.scanning});

  /// false면 스캔선을 감춥니다.
  final bool scanning;

  @override
  State<PhoneScannerFrame> createState() => _PhoneScannerFrameState();
}

class _PhoneScannerFrameState extends State<PhoneScannerFrame>
    with SingleTickerProviderStateMixin {
  late final AnimationController _sweep = AnimationController(
    vsync: this,
    duration: LobbyScannerSpec.sweep,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // 움직임 줄이기를 켠 사람에게는 선을 가운데에 세워 둡니다.
    if (MediaQuery.disableAnimationsOf(context)) {
      _sweep
        ..stop()
        ..value = .5;
    } else if (!_sweep.isAnimating) {
      _sweep.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _sweep.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        for (final corner in const <Alignment>[
          Alignment.topLeft,
          Alignment.topRight,
          Alignment.bottomLeft,
          Alignment.bottomRight,
        ])
          Align(
            alignment: corner,
            child: Padding(
              padding: EdgeInsets.all(m.px(LobbyScannerSpec.cornerInset)),
              child: _Corner(alignment: corner),
            ),
          ),
        if (widget.scanning)
          AnimatedBuilder(
            animation: _sweep,
            builder: (context, child) => Positioned(
              left: m.px(LobbyScannerSpec.lineInset),
              right: m.px(LobbyScannerSpec.lineInset),
              top: m.px(
                LobbyScannerSpec.lineTop +
                    LobbyScannerSpec.lineTravel * _sweep.value,
              ),
              child: child!,
            ),
            child: Container(
              height: m.px(LobbyScannerSpec.lineHeight),
              decoration: BoxDecoration(
                color: LobbyProtoStyle.primarySoft,
                boxShadow: <BoxShadow>[
                  BoxShadow(
                    color: LobbyProtoStyle.primarySoft,
                    blurRadius: m.px(LobbyScannerSpec.lineGlow),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _Corner extends StatelessWidget {
  const _Corner({required this.alignment});

  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    final top = alignment.y < 0;
    final left = alignment.x < 0;
    final side = BorderSide(
      color: LobbyProtoStyle.surface,
      width: m.px(LobbyScannerSpec.cornerStroke),
    );
    final round = Radius.circular(m.px(LobbyScannerSpec.cornerRadius));
    return SizedBox.square(
      dimension: m.px(LobbyScannerSpec.cornerSize),
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(
            top: top ? side : BorderSide.none,
            bottom: top ? BorderSide.none : side,
            left: left ? side : BorderSide.none,
            right: left ? BorderSide.none : side,
          ),
          borderRadius: BorderRadius.only(
            topLeft: top && left ? round : Radius.zero,
            topRight: top && !left ? round : Radius.zero,
            bottomLeft: !top && left ? round : Radius.zero,
            bottomRight: !top && !left ? round : Radius.zero,
          ),
        ),
      ),
    );
  }
}

/// 방을 찾는 동안의 점 셋과, 찾은 뒤의 체크 표시입니다.
class _JoinProgress extends StatelessWidget {
  const _JoinProgress({required this.found});

  final bool found;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    return Semantics(
      liveRegion: true,
      label: found ? PhoneLobbyText.codeOk : PhoneLobbyText.scanFinding,
      child: Center(
        child: found
            ? Container(
                key: const ValueKey('phone-scan-found'),
                width: m.px(LobbyScannerSpec.foundBadge),
                height: m.px(LobbyScannerSpec.foundBadge),
                decoration: BoxDecoration(
                  color: LobbyProtoStyle.primary,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.check_rounded,
                  size: m.px(LobbyScannerSpec.foundIcon),
                  color: LobbyProtoStyle.surface,
                ),
              )
            : MosiLoadingDots(
                key: const ValueKey('phone-scan-finding'),
                color: LobbyProtoStyle.surface,
                size: m.px(LobbyScannerSpec.dot),
              ),
      ),
    );
  }
}

/// 카메라를 켜지 못했을 때의 안내입니다. 방 코드로는 계속 들어갈 수 있습니다.
class _CameraFailure extends StatelessWidget {
  const _CameraFailure({required this.permissionDenied, required this.onRetry});

  final bool permissionDenied;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    final locale = Localizations.maybeLocaleOf(context);
    return Padding(
      key: const ValueKey('phone-camera-failure'),
      padding: EdgeInsets.all(m.px(LobbyScannerSpec.noticePadding)),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: SizedBox(
          width: m.px(
            LobbyScannerSpec.size - LobbyScannerSpec.noticePadding * 2,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(
                Icons.no_photography_outlined,
                size: m.px(LobbyScannerSpec.noticeIcon),
                color: LobbyProtoStyle.surface,
              ),
              SizedBox(height: m.px(LobbyScannerSpec.noticeGap)),
              MosiText(
                PhoneLobbyText.cameraOff,
                textAlign: TextAlign.center,
                style: LobbyProtoStyle.text(
                  m.px(LobbyScannerSpec.noticeTitle),
                  weight: FontWeight.w700,
                  color: LobbyProtoStyle.surface,
                  locale: locale,
                ),
              ),
              SizedBox(height: m.px(LobbyScannerSpec.noticeGap)),
              MosiText(
                PhoneLobbyText.cameraOffSub,
                textAlign: TextAlign.center,
                style: LobbyProtoStyle.text(
                  m.px(LobbyScannerSpec.noticeText),
                  color: LobbyProtoStyle.surfaceA(.78),
                  locale: locale,
                ),
              ),
              SizedBox(height: m.px(LobbyScannerSpec.noticeButtonGap)),
              _NoticeButton(
                key: const ValueKey('phone-camera-retry'),
                label: permissionDenied
                    ? PhoneLobbyText.cameraAllow
                    : PhoneLobbyText.cameraRetry,
                onPressed: onRetry,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NoticeButton extends StatelessWidget {
  const _NoticeButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.bottom = 0,
  });

  final String label;
  final VoidCallback onPressed;
  final double bottom;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    return Padding(
      padding: EdgeInsets.only(bottom: m.px(bottom)),
      child: LobbyPillButton(
        onPressed: onPressed,
        height: LobbyScannerSpec.noticeButtonHeight,
        background: LobbyProtoStyle.surface,
        child: MosiText(
          label,
          style: LobbyProtoStyle.text(
            m.px(LobbyScannerSpec.noticeText),
            weight: FontWeight.w700,
            color: LobbyProtoStyle.primary,
            locale: Localizations.maybeLocaleOf(context),
          ),
        ),
      ),
    );
  }
}
