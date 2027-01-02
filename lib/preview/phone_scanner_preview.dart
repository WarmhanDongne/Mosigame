import 'dart:async';

import 'package:flutter/material.dart';
import 'package:game_kit/core/constants/room_character.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:project00/generated/l10n/app_localizations.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_home_stage.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_camera_permission_dialog.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_scanner_view.dart';
import 'package:project00/platform/home/newgui/phone/phone_lobby_prototype.dart';
import 'package:project00/platform/home/phone/models/room_join_feedback.dart';
import 'package:project00/platform/theme/lobby_prototype_style.dart';
import 'package:project00/platform/theme/platform_theme.dart';

/// 휴대폰 로비에서 입장을 눌렀을 때 카메라의 상태를 하나씩 골라 봅니다. 진짜 카메라 대신
/// 가짜 카메라를 쓰므로 시뮬레이터에서도 볼 수 있습니다.
///
/// ```bash
/// flutter run -t lib/preview/phone_scanner_preview.dart
/// ```
void main() => runApp(buildPhoneScannerPreview());

Widget buildPhoneScannerPreview() => const PhoneScannerPreview();

enum _ScannerCase {
  scanning('찍는 중'),
  joining('방 찾는 중'),
  found('입장했어요'),
  rejected('입장 실패'),
  sameCode('방금 쓴 QR'),
  denied('권한 없음'),
  broken('카메라 오류');

  const _ScannerCase(this.label);

  final String label;
}

class PhoneScannerPreview extends StatefulWidget {
  const PhoneScannerPreview({super.key});

  @override
  State<PhoneScannerPreview> createState() => _PhoneScannerPreviewState();
}

class _PhoneScannerPreviewState extends State<PhoneScannerPreview> {
  static const _roomCode = 'K7M2Q';

  final MobileScannerPlatform _original = MobileScannerPlatform.instance;
  final _PreviewCamera _camera = _PreviewCamera();
  _ScannerCase _case = _ScannerCase.scanning;
  Timer? _repeat;

  @override
  void initState() {
    super.initState();
    MobileScannerPlatform.instance = _camera;
  }

  @override
  void dispose() {
    _repeat?.cancel();
    MobileScannerPlatform.instance = _original;
    unawaited(_camera.captures.close());
    super.dispose();
  }

  void _show(_ScannerCase next) {
    _repeat?.cancel();
    _camera.failure = switch (next) {
      _ScannerCase.denied => MobileScannerErrorCode.permissionDenied,
      _ScannerCase.broken => MobileScannerErrorCode.genericError,
      _ => null,
    };
    if (next == _ScannerCase.sameCode) {
      // 방금 나온 방의 QR을 계속 비추고 있는 상태입니다.
      _repeat = Timer.periodic(
        const Duration(milliseconds: 500),
        (_) => _camera.show(_roomCode),
      );
    }
    setState(() => _case = next);
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    locale: const Locale('ko'),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    theme: PlatformTheme.light(),
    home: Scaffold(
      body: Column(
        children: <Widget>[
          Expanded(child: Builder(builder: _lobby)),
          SafeArea(
            top: false,
            child: Wrap(
              alignment: WrapAlignment.center,
              children: <Widget>[
                for (final value in _ScannerCase.values)
                  TextButton(
                    key: ValueKey('phone-scanner-preview-${value.name}'),
                    onPressed: () => _show(value),
                    child: Text(value.label),
                  ),
              ],
            ),
          ),
        ],
      ),
    ),
  );

  Widget _lobby(BuildContext context) => PhoneLobbyPrototype(
    step: PhoneLobbyStep.home,
    view: PhoneHomeView.scan,
    nickname: '현서',
    characterId: roomCharacters.first.id,
    enterError: _case == _ScannerCase.rejected
        ? roomJoinFeedbackFor('not-found').message
        : null,
    scanner: PhoneScannerView(
      key: ValueKey(_case),
      enabled: _case != _ScannerCase.joining && _case != _ScannerCase.found,
      phase: switch (_case) {
        _ScannerCase.joining => PhoneScannerPhase.joining,
        _ScannerCase.found => PhoneScannerPhase.found,
        _ => PhoneScannerPhase.scanning,
      },
      memory: PhoneScanMemory()
        ..usedCode = _case == _ScannerCase.sameCode ? _roomCode : null,
      onCode: (_) => _show(_ScannerCase.joining),
      onPermissionDenied: () =>
          unawaited(showPhoneCameraPermissionDialog(context)),
    ),
  );
}

/// 카메라 대신 QR 그림을 보여 주는 가짜 카메라입니다.
class _PreviewCamera extends MobileScannerPlatform {
  final StreamController<BarcodeCapture?> captures =
      StreamController<BarcodeCapture?>.broadcast();
  MobileScannerErrorCode? failure;

  void show(String code) => captures.add(
    BarcodeCapture(barcodes: <Barcode>[Barcode(rawValue: code)]),
  );

  @override
  Stream<BarcodeCapture?> get barcodesStream => captures.stream;

  @override
  Stream<TorchState> get torchStateStream => const Stream<TorchState>.empty();

  @override
  Stream<double> get zoomScaleStateStream => const Stream<double>.empty();

  @override
  Widget buildCameraView() => const ColoredBox(
    color: LobbyProtoStyle.cameraSurface,
    child: FittedBox(
      child: Icon(Icons.qr_code_2_rounded, color: LobbyProtoStyle.surface),
    ),
  );

  @override
  Future<MobileScannerViewAttributes> start(StartOptions options) async {
    final failure = this.failure;
    if (failure != null) throw MobileScannerException(errorCode: failure);
    return const MobileScannerViewAttributes(
      cameraDirection: CameraFacing.back,
      currentTorchMode: TorchState.off,
      size: Size.square(300),
    );
  }

  @override
  Future<void> stop() async {}

  @override
  Future<void> dispose() async {}

  @override
  Future<void> updateScanWindow(Rect? window) async {}
}
