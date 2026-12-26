import 'dart:async';

// ignore: depend_on_referenced_packages
import 'package:firebase_core_platform_interface/test.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/template_game.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_scanner_view.dart';
import 'package:project00/platform/home/newgui/phone/phone_lobby_connector.dart';
import 'package:project00/platform/home/phone/screens/phone_room_waiting.dart';
import 'package:project00/platform/home/room/providers/room_provider.dart';
import 'package:project00/platform/theme/lobby_scanner_tokens.dart';
import 'package:project00/preview/phone_scanner_preview.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'support/firebase_test_bootstrap.dart';

const _again = ValueKey('phone-scan-again');
const _failure = ValueKey('phone-camera-failure');
const _retry = ValueKey('phone-camera-retry');
const _dialog = Key('phone-camera-permission');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  TestFirebaseCoreHostApi.setUp(FirebaseTestCore());
  setUpAll(initializeFirebaseAppsForTest);
  setUp(() => SharedPreferences.setMockInitialValues(const {}));

  late _FakeCamera camera;
  late _JoinProvider provider;
  late PhoneScanMemory memory;

  Future<void> frames(WidgetTester tester, [int ms = 700]) async {
    // 스캔선이 계속 움직여 settle이 끝나지 않으므로 필요한 만큼만 넘깁니다.
    await tester.pump();
    for (var passed = 0; passed < ms; passed += 100) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  void prepare(WidgetTester tester, {Size size = const Size(390, 844)}) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final original = MobileScannerPlatform.instance;
    camera = _FakeCamera();
    MobileScannerPlatform.instance = camera;
    provider = _JoinProvider();
    memory = PhoneScanMemory();
    addTearDown(() {
      MobileScannerPlatform.instance = original;
      camera.captures.close();
      provider.dispose();
    });
  }

  Future<void> openLobby(
    WidgetTester tester, {
    bool requireProfileSetup = false,
    VoidCallback? onJoinFinished,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ko'),
        home: Scaffold(
          body: NewGuiPhoneLobby(
            gameCatalog: const EmptyGameCatalog(),
            roomProvider: provider,
            requireProfileSetup: requireProfileSetup,
            scanMemory: memory,
            onJoinFinished: onJoinFinished ?? () {},
          ),
        ),
      ),
    );
    await frames(tester);
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await frames(tester, 300);
    expect(camera.running, isFalse, reason: '화면을 떠나면 카메라가 꺼져야 합니다.');
    expect(tester.takeException(), isNull);
    await tester.pump(LobbyScannerSpec.rescanGap);
  }

  for (final size in const [Size(320, 700), Size(390, 844)]) {
    testWidgets('${size.width.toInt()}폭 로비는 누르지 않아도 네모 안 카메라가 켜진다', (
      tester,
    ) async {
      prepare(tester, size: size);
      await openLobby(tester);
      expect(camera.starts, 1);
      expect(camera.running, isTrue);
      final view = find.byType(PhoneScannerView);
      expect(view, findsOneWidget);
      // 네모를 눌러도 다른 화면으로 가지 않습니다.
      await tester.tap(view, warnIfMissed: false);
      await frames(tester);
      expect(Navigator.of(tester.element(view)).canPop(), isFalse);
      expect(camera.starts, 1);
      await close(tester);
    });
  }

  testWidgets('QR을 읽으면 저장된 프로필로 한 번만 들어간다', (tester) async {
    prepare(tester);
    var finished = 0;
    await openLobby(tester, onJoinFinished: () => finished++);
    camera
      ..show('https://example.com')
      ..show('abcde')
      ..show('ABCDE');
    await frames(tester, 100);
    camera.show('ABCDE');
    await frames(tester, 100);
    expect(provider.validations, 1);
    expect(provider.joins, 1);
    expect(provider.nickname, '사용자');
    expect(provider.characterId, isNotEmpty);
    expect(provider.source, 'new_gui_qr');
    expect(find.byKey(const ValueKey('phone-scan-found')), findsOneWidget);
    expect(camera.running, isFalse);

    provider.completeJoin(true);
    await frames(tester);
    expect(find.byType(PhoneRoomWaiting), findsOneWidget);

    // 방에서 나왔을 때 같은 QR을 아직 비추고 있어도 저절로 다시 들어가지 않습니다.
    Navigator.of(tester.element(find.byType(PhoneRoomWaiting))).pop();
    await frames(tester);
    expect(finished, 1);
    expect(camera.running, isTrue);
    for (var i = 0; i < 6; i++) {
      camera.show('ABCDE');
      await frames(tester, 500);
    }
    expect(provider.joins, 1);
    await tester.tap(find.byKey(_again));
    await frames(tester, 200);
    expect(provider.joins, 2);
    provider.completeJoin(false);
    await frames(tester, 200);
    await close(tester);
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('들어가지 못하면 까닭을 보여 주고, 치웠다 다시 비추면 또 읽는다', (tester) async {
    prepare(tester);
    await openLobby(tester);
    camera.show('ABCDE');
    await frames(tester, 100);
    provider.completeJoin(false, error: '인원이 초과되었습니다.');
    await frames(tester);
    expect(find.byType(PhoneRoomWaiting), findsNothing);
    expect(find.text('이 그룹은 정원을 초과했습니다.'), findsOneWidget);
    expect(camera.running, isTrue);

    camera.show('ABCDE');
    await frames(tester, 300);
    expect(provider.joins, 1);
    expect(find.byKey(_again), findsOneWidget);
    await tester.pump(LobbyScannerSpec.rescanGap);
    await frames(tester, 100);
    expect(find.byKey(_again), findsNothing);
    camera.show('ABCDE');
    await frames(tester, 100);
    expect(provider.joins, 2);
    provider.completeJoin(false);
    await frames(tester, 200);
    await close(tester);
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('권한이 없으면 안내에서 설정으로 보내고 돌아오면 다시 켠다', (tester) async {
    prepare(tester);
    camera.denied = true;
    const settings = MethodChannel('mosigame/camera_settings');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    var opened = 0;
    messenger.setMockMethodCallHandler(settings, (call) async {
      expect(call.method, 'open');
      opened++;
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(settings, null));

    await openLobby(tester);
    expect(find.byKey(_failure), findsOneWidget);
    expect(find.byKey(_dialog), findsNothing);
    // 화면 읽어주기에서도 버튼이 네모와 따로 잡혀야 누를 수 있습니다.
    expect(find.bySemanticsLabel('카메라 허용'), findsOneWidget);
    final attempts = camera.starts;
    await tester.tap(find.byKey(_retry));
    await frames(tester);
    expect(camera.starts, greaterThan(attempts));
    expect(find.byKey(_dialog), findsOneWidget);
    await tester.tap(find.text('설정 열기'));
    await frames(tester);
    expect(opened, 1);

    camera.denied = false;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await frames(tester);
    expect(find.byKey(_failure), findsNothing);
    expect(camera.running, isTrue);
    await close(tester);
  });

  testWidgets('코드 입력·앱 전환 동안에는 카메라를 끄고 돌아오면 다시 켠다', (tester) async {
    prepare(tester);
    await openLobby(tester);
    await tester.tap(find.text('또는 방 코드 입력'));
    await frames(tester, 1200);
    expect(camera.running, isFalse);
    await tester.tap(find.text('QR로 찍기'));
    await frames(tester, 1200);
    expect(camera.running, isTrue);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await frames(tester, 200);
    expect(camera.running, isFalse);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await frames(tester, 200);
    expect(camera.running, isTrue);

    // 다른 화면이 덮어도 끕니다.
    final navigator = Navigator.of(
      tester.element(find.byType(PhoneScannerView)),
    );
    unawaited(
      navigator.push<void>(
        MaterialPageRoute<void>(builder: (_) => const Scaffold()),
      ),
    );
    await frames(tester);
    expect(camera.running, isFalse);
    navigator.pop();
    await frames(tester);
    expect(camera.running, isTrue);
    await close(tester);
  });

  testWidgets('처음 온 사람은 프로필을 정하기 전까지 카메라를 켜지 않는다', (tester) async {
    prepare(tester);
    await openLobby(tester, requireProfileSetup: true);
    expect(camera.starts, 0);
    await close(tester);
  });

  testWidgets('켜는 도중에 화면을 떠나도 카메라가 켜진 채 남지 않는다', (tester) async {
    prepare(tester);
    final gate = camera.startGate = Completer<void>();
    await openLobby(tester);
    expect(camera.starts, 1);
    await tester.pumpWidget(const SizedBox.shrink());
    gate.complete();
    await frames(tester, 200);
    expect(camera.running, isFalse);
    expect(camera.disposed, isTrue);
  });

  testWidgets('네모 카메라 미리보기는 상태마다 넘치지 않고 바뀐다', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(buildPhoneScannerPreview());
    await frames(tester);
    for (final (name, expected) in <(String, Key)>[
      ('joining', const ValueKey('phone-scan-finding')),
      ('found', const ValueKey('phone-scan-found')),
      ('sameCode', _again),
      ('denied', _failure),
      ('broken', _failure),
    ]) {
      await tester.tap(find.byKey(ValueKey('phone-scanner-preview-$name')));
      await frames(tester, 1200);
      expect(find.byKey(expected), findsOneWidget, reason: name);
      expect(tester.takeException(), isNull, reason: name);
    }
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(LobbyScannerSpec.rescanGap);
  });
}

class _FakeCamera extends MobileScannerPlatform {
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

class _JoinProvider extends RoomProvider {
  _JoinProvider() : super(gameCatalog: const EmptyGameCatalog());

  Completer<bool> _result = Completer<bool>();
  int validations = 0;
  int joins = 0;
  String? nickname;
  String? characterId;
  String? source;

  @override
  Future<bool> validateRoomJoin(String rawRoomCode) async {
    validations++;
    return true;
  }

  @override
  Future<bool> joinRoom(
    String rawRoomCode,
    String nickname, {
    required String characterId,
    String analyticsSource = 'unknown',
  }) {
    joins++;
    this.nickname = nickname;
    this.characterId = characterId;
    source = analyticsSource;
    _result = Completer<bool>();
    return _result.future;
  }

  void completeJoin(bool joined, {String? error}) {
    if (joined) roomCode = 'ABCDE';
    errorMessage = error;
    _result.complete(joined);
  }

  @override
  Stream<bool> watchServerConnection() => Stream<bool>.value(true);

  @override
  Stream<String?> watchGameStatus(String code) => const Stream<String?>.empty();
}
