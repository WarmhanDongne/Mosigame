import 'dart:async';

import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

/// 기기 카메라 없이 QR 화면을 띄우는 가짜 카메라입니다.
class FakeCamera extends MobileScannerPlatform {
  int starts = 0;
  bool running = false;
  bool disposed = false;
  bool denied = false;
  Completer<void>? startGate;
  final captures = StreamController<BarcodeCapture?>.broadcast();

  void show(String code) => captures.add(
    BarcodeCapture(barcodes: <Barcode>[Barcode(rawValue: code)]),
  );

  @override
  Stream<BarcodeCapture?> get barcodesStream => captures.stream;
  @override
  Stream<TorchState> get torchStateStream => const Stream.empty();
  @override
  Stream<double> get zoomScaleStateStream => const Stream.empty();
  @override
  Widget buildCameraView() => const SizedBox.expand();
  @override
  Future<MobileScannerViewAttributes> start(StartOptions options) async {
    starts++;
    await startGate?.future;
    if (denied) {
      throw const MobileScannerException(
        errorCode: MobileScannerErrorCode.permissionDenied,
      );
    }
    running = true;
    return const MobileScannerViewAttributes(
      cameraDirection: CameraFacing.back,
      currentTorchMode: TorchState.off,
      size: Size(300, 300),
    );
  }

  @override
  Future<void> stop() async => running = false;

  @override
  Future<void> dispose() async {
    running = false;
    disposed = true;
  }

  @override
  Future<void> updateScanWindow(Rect? window) async {}
}
