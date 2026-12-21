import 'dart:async';

// ignore: depend_on_referenced_packages
import 'package:firebase_core_platform_interface/test.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:game_kit/template_game.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:project00/platform/home/gamelist/models/game_info.dart';
import 'package:project00/platform/home/phone/screens/phone_room_join.dart';
import 'package:project00/platform/home/phone/screens/phone_room_waiting.dart';
import 'package:project00/platform/home/phone/widgets/phone_flow_transition.dart';
import 'package:project00/platform/home/phone/widgets/phone_join_scanner.dart';
import 'package:project00/platform/home/phone/widgets/phone_own_game_list.dart';
import 'package:project00/platform/home/room/providers/room_provider.dart';
import 'support/firebase_test_bootstrap.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  TestFirebaseCoreHostApi.setUp(FirebaseTestCore());
  setUpAll(initializeFirebaseAppsForTest);

  testWidgets('휴대폰 로비 단계는 기존 화면을 밀지 않고 앱 기본 대각 와이프로 덮는다', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            key: const ValueKey('phone-flow-origin'),
            body: Center(
              child: ElevatedButton(
                onPressed: () => Navigator.of(context).push<void>(
                  PhoneFlowRoute<void>(
                    builder: (_) => const Scaffold(
                      key: ValueKey('phone-flow-next'),
                      body: SizedBox.expand(),
                    ),
                  ),
                ),
                child: const Text('다음'),
              ),
            ),
          ),
        ),
      ),
    );
    final originBefore = tester.getRect(
      find.byKey(const ValueKey('phone-flow-origin')),
    );

    await tester.tap(find.text('다음'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));

    final next = find.byKey(const ValueKey('phone-flow-next'));
    expect(
      find.ancestor(
        of: next,
        matching: find.byKey(const Key('mosi-page-wipe')),
      ),
      findsOneWidget,
    );
    expect(
      find.ancestor(of: next, matching: find.byType(FadeTransition)),
      findsNothing,
    );
    expect(
      find.ancestor(of: next, matching: find.byType(SlideTransition)),
      findsNothing,
    );
    expect(
      tester.getRect(find.byKey(const ValueKey('phone-flow-origin'))),
      originBefore,
    );

    await tester.pumpAndSettle();
    expect(next, findsOneWidget);
  });

  testWidgets('빠른 연속 배경 변경은 진행 중 경계를 튀게 하지 않고 마지막 색을 이어서 덮는다', (tester) async {
    var color = MosiColors.violet;
    late StateSetter changeColor;
    await tester.pumpWidget(
      MaterialApp(
        home: StatefulBuilder(
          builder: (context, setState) {
            changeColor = setState;
            return PhoneBackgroundWipe(
              color: color,
              child: const SizedBox.expand(),
            );
          },
        ),
      ),
    );

    changeColor(() => color = MosiColors.lime);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    final firstReveal = tester.widget<PhoneBackgroundReveal>(
      find.byKey(const Key('phone-background-wipe-reveal')),
    );
    expect(firstReveal.color, MosiColors.lime);
    expect(firstReveal.progress, inExclusiveRange(0, 1));

    changeColor(() => color = MosiColors.coral);
    await tester.pump();
    expect(
      tester
          .widget<PhoneBackgroundReveal>(
            find.byKey(const Key('phone-background-wipe-reveal')),
          )
          .color,
      MosiColors.lime,
    );
    await tester.pump(const Duration(milliseconds: 460));
    await tester.pump(const Duration(milliseconds: 100));

    final queuedReveal = tester.widget<PhoneBackgroundReveal>(
      find.byKey(const Key('phone-background-wipe-reveal')),
    );
    expect(queuedReveal.color, MosiColors.coral);
    expect(queuedReveal.progress, inExclusiveRange(0, 1));
    expect(
      tester
          .widget<ColoredBox>(
            find.byKey(const Key('phone-background-wipe-base')),
          )
          .color,
      MosiColors.lime,
    );
    await tester.pump(const Duration(milliseconds: 500));
    expect(tester.takeException(), isNull);
  });

  for (final width in [320.0, 390.0]) {
    testWidgets('책장은 $width 폭에서 순서대로 스와이프·점 선택한다', (tester) async {
      tester.view.physicalSize = Size(width, 700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final games = ['liars_poker', 'final_call', 'mafia']
          .map(
            (id) => GameInfo.fromJson({
              'id': id,
              'name': id,
              'minPlayers': 2,
              'maxPlayers': 6,
              'playTime': 20,
            }),
          )
          .toList();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            backgroundColor: MosiColors.violet,
            body: Column(
              children: [PhoneOwnGameList(games: Future.value(games))],
            ),
          ),
        ),
      );
      // 스캔선은 반복 애니메이션이므로 settle 대신 첫 프레임만 확인합니다.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.text('1 / 3'), findsOneWidget);
      await tester.drag(
        find.byKey(const Key('phone-book-shelf')),
        const Offset(-150, 0),
      );
      // 스캔선은 반복 애니메이션이므로 settle 대신 첫 프레임만 확인합니다.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.text('2 / 3'), findsOneWidget);
      expect(find.text('final_call'), findsOneWidget);
      // 옆 책등도 같은 이름표를 가지므로 마지막(점 버튼)을 누릅니다.
      await tester.tap(find.bySemanticsLabel('mafia 선택').last);
      await tester.pumpAndSettle();
      expect(find.text('3 / 3'), findsOneWidget);
      await tester.drag(
        find.byKey(const Key('phone-book-shelf')),
        const Offset(-150, 0),
      );
      await tester.pumpAndSettle();
      expect(find.text('3 / 3'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  for (final size in [const Size(320, 700), const Size(390, 844)]) {
    testWidgets('QR 로비는 ${size.width.toInt()} 폭에서 스캐너와 코드 칸을 함께 둔다', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      tester.view.viewPadding = FakeViewPadding(
        bottom: size.width == 390 ? 34 : 0,
      );
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetViewPadding);
      final original = MobileScannerPlatform.instance;
      final camera = FakeEntryCamera();
      MobileScannerPlatform.instance = camera;
      addTearDown(() {
        MobileScannerPlatform.instance = original;
        camera.captures.close();
      });
      var finished = 0;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            backgroundColor: phoneScannerLobbyBackground,
            body: Column(
              children: [
                Expanded(
                  child: PhoneJoinScanner(
                    gameCatalog: const EmptyGameCatalog(),
                    busy: false,
                    onJoinFinished: () => finished++,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      // 스캔선은 반복 애니메이션이므로 settle 대신 첫 프레임만 확인합니다.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      // 로비에서 바로 카메라가 켜지고, 코드를 다 넣기 전에는 참여 버튼이 없습니다.
      expect(camera.starts, 1);
      expect(find.byType(MobileScanner), findsOneWidget);
      expect(find.textContaining('QR'), findsWidgets);
      expect(find.text('또는 방 코드 입력'), findsOneWidget);
      expect(find.text('그룹 참여'), findsNothing);
      expect(find.text('QR로 찍기'), findsNothing);
      final boxes = find.byKey(const ValueKey('lobby-room-code-boxes'));
      expect(boxes, findsOneWidget);
      final initialCodeTop = tester.getTopLeft(boxes).dy;

      // 코드 칸을 누르면 이전 디자인의 전용 자판이 올라옵니다.
      await tester.tap(boxes);
      await tester.pump();
      expect(find.byKey(const ValueKey('room-code-keyboard')), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('방 코드 입력'), findsOneWidget);
      expect(tester.getTopLeft(boxes).dy, lessThan(initialCodeTop));
      expect(find.byKey(const Key('lobby-qr-scan-button')), findsOneWidget);
      expect(
        tester.getRect(find.byKey(const ValueKey('room-code-keyboard'))).bottom,
        size.height,
      );
      expect(camera.stops, greaterThan(0));
      expect(finished, 0);
      await tester.tap(find.bySemanticsLabel('키보드 내리기'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 320));
      expect(find.byKey(const ValueKey('room-code-keyboard')), findsNothing);
      await tester.tap(boxes);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.byKey(const Key('lobby-qr-scan-button')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 320));
      expect(find.byKey(const ValueKey('room-code-keyboard')), findsNothing);
      await tester.tap(boxes);
      await tester.pump();
      expect(find.byKey(const ValueKey('room-code-keyboard')), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'ABCDE');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('그룹 참여'), findsOneWidget);
      expect(
        tester.getRect(find.text('그룹 참여')).bottom,
        lessThanOrEqualTo(
          tester.getRect(find.byKey(const ValueKey('room-code-keyboard'))).top,
        ),
      );
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
    });
  }

  testWidgets('유효한 방 코드는 프로필 확인 없이 저장 프로필로 바로 입장한다', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final original = MobileScannerPlatform.instance;
    final camera = FakeEntryCamera();
    final provider = _DirectJoinProvider();
    MobileScannerPlatform.instance = camera;
    addTearDown(() {
      MobileScannerPlatform.instance = original;
      camera.captures.close();
      provider.dispose();
    });
    var finished = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PhoneJoinScanner(
            gameCatalog: const EmptyGameCatalog(),
            busy: false,
            onJoinFinished: () => finished++,
            roomProvider: provider,
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    await tester.tap(find.byKey(const ValueKey('lobby-room-code-boxes')));
    await tester.pump();
    await tester.enterText(find.byType(TextField), 'ABCDE');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('그룹 참여'));
    await tester.pump();

    expect(provider.validations, 1);
    expect(provider.joins, 1);
    expect(provider.nickname, '사용자');
    expect(provider.characterId, isNotEmpty);
    expect(find.text('프로필 확인'), findsNothing);

    // 입장 응답을 기다리는 동안 다시 눌러도 요청은 한 번만 갑니다.
    await tester.tap(find.text('그룹 참여'));
    await tester.pump();
    expect(provider.joins, 1);

    provider.completeJoin(true);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(PhoneRoomWaiting), findsOneWidget);
    expect(find.text('프로필 확인'), findsNothing);

    Navigator.of(tester.element(find.byType(PhoneRoomWaiting))).pop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(finished, 1);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets('직접 입장이 거절되면 스캐너에서 오류를 보여 주고 대기실을 열지 않는다', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final original = MobileScannerPlatform.instance;
    final camera = FakeEntryCamera();
    final provider = _DirectJoinProvider();
    MobileScannerPlatform.instance = camera;
    addTearDown(() {
      MobileScannerPlatform.instance = original;
      camera.captures.close();
      provider.dispose();
    });

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PhoneJoinScanner(
            gameCatalog: const EmptyGameCatalog(),
            busy: false,
            onJoinFinished: () {},
            roomProvider: provider,
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    await tester.tap(find.byKey(const ValueKey('lobby-room-code-boxes')));
    await tester.pump();
    await tester.enterText(find.byType(TextField), 'ABCDE');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('그룹 참여'));
    await tester.pump();
    provider.completeJoin(false, error: '인원이 초과되었습니다.');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(provider.joins, 1);
    expect(find.byType(PhoneRoomWaiting), findsNothing);
    expect(find.text('프로필 확인'), findsNothing);
    expect(find.text('이 그룹은 정원을 초과했습니다.'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets('로비 카메라 거절은 버튼으로 재시도하고 설정 복귀 후 다시 시작한다', (tester) async {
    final original = MobileScannerPlatform.instance;
    final camera = FakeEntryCamera()..denied = true;
    MobileScannerPlatform.instance = camera;
    const settings = MethodChannel('mosigame/camera_settings');
    var openedSettings = 0;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(settings, (call) async {
          expect(call.method, 'open');
          openedSettings++;
          return null;
        });
    addTearDown(() {
      MobileScannerPlatform.instance = original;
      camera.captures.close();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(settings, null);
    });
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PhoneJoinScanner(
            gameCatalog: const EmptyGameCatalog(),
            busy: false,
            onJoinFinished: () {},
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('카메라 허용'), findsOneWidget);
    expect(find.byType(AlertDialog), findsNothing);
    final attempts = camera.starts;
    await tester.tap(find.text('카메라 허용'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(camera.starts, greaterThan(attempts));
    expect(find.text('설정 열기'), findsOneWidget);
    await tester.tap(find.text('설정 열기'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(openedSettings, 1);
    camera.denied = false;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('카메라 허용'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('스캔→코드 입력→오류→스캔은 같은 route에서 동작하며 중복 검증을 막는다', (tester) async {
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final original = MobileScannerPlatform.instance;
    final camera = FakeEntryCamera();
    MobileScannerPlatform.instance = camera;
    addTearDown(() {
      MobileScannerPlatform.instance = original;
      camera.captures.close();
    });
    final response = Completer<Object?>();
    var requests = 0;
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    const channel = BasicMessageChannel<Object?>(
      'dev.flutter.pigeon.cloud_functions_platform_interface.CloudFunctionsHostApi.call',
      StandardMessageCodec(),
    );
    messenger.setMockDecodedMessageHandler(channel, (call) {
      requests++;
      expect(((call as List).first as Map)['parameters'], {
        'roomCode': 'K7Q2M',
        'presenceProtocol': 2,
      });
      return response.future;
    });
    addTearDown(() => messenger.setMockDecodedMessageHandler(channel, null));
    final observer = _Observer();
    await tester.pumpWidget(
      MaterialApp(
        navigatorObservers: [observer],
        home: const PhoneRoomJoin(gameCatalog: EmptyGameCatalog()),
      ),
    );
    await tester.pumpAndSettle();
    expect(camera.starts, 1);
    expect(find.text('어느 방에 들어갈까요?'), findsOneWidget);
    expect(find.byType(PhoneFlowContentSwap), findsWidgets);
    await tester.tap(find.byType(TextField));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'k7q');
    await tester.pumpAndSettle();
    expect(find.byType(MobileScanner), findsNothing);
    expect(camera.stops, greaterThan(0));
    expect(find.text('2글자 더 입력해 주세요'), findsOneWidget);
    expect(find.byType(MosiButton), findsNothing);
    // 기기 키보드 대신 전용 자판으로 나머지 두 글자를 넣고 지웠다 다시 넣습니다.
    final keyboard = find.byKey(const ValueKey('room-code-keyboard'));
    expect(keyboard, findsOneWidget);
    expect(
      tester.widget<TextField>(find.byType(TextField)).keyboardType,
      TextInputType.none,
    );
    expect(find.text('3 / 5'), findsOneWidget);
    await tester.tap(find.descendant(of: keyboard, matching: find.text('2')));
    await tester.tap(find.descendant(of: keyboard, matching: find.text('X')));
    await tester.pump();
    expect(find.text('5 / 5'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('지우기'));
    await tester.pump();
    expect(find.text('4 / 5'), findsOneWidget);
    await tester.tap(find.descendant(of: keyboard, matching: find.text('M')));
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      'K7Q2M',
    );
    expect(
      tester.getRect(find.byType(MosiButton)).bottom,
      lessThanOrEqualTo(tester.getRect(keyboard).top),
    );
    expect(tester.getRect(keyboard).bottom, 700);
    await tester.tap(find.byType(MosiButton));
    await tester.pump();
    expect(requests, 0);
    await tester.pump(const Duration(milliseconds: 120));
    expect(find.byKey(const ValueKey('room-code-keyboard')), findsNothing);
    expect(find.text('방 코드 입력'), findsOneWidget);
    expect(requests, 0);
    await tester.tap(find.byType(MosiButton));
    await tester.pump(const Duration(milliseconds: 160));
    expect(requests, 1);
    response.complete(['not-found', '존재하지 않는 방입니다.', null]);
    await tester.pumpAndSettle();
    expect(find.text('존재하지 않는 참여 코드입니다.'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'A');
    await tester.pumpAndSettle();
    expect(find.text('존재하지 않는 참여 코드입니다.'), findsNothing);
    await tester.tap(find.text('QR로 찍기'));
    tester.view.resetViewInsets();
    await tester.pumpAndSettle();
    expect(find.byType(MobileScanner), findsOneWidget);
    expect(camera.starts, 2);
    expect(observer.pushes, 1);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  });

  testWidgets('카메라 거절 후에도 수동 입력이 가능하고 영문·숫자만 입력된다', (tester) async {
    final original = MobileScannerPlatform.instance;
    final camera = FakeEntryCamera()..denied = true;
    MobileScannerPlatform.instance = camera;
    addTearDown(() {
      MobileScannerPlatform.instance = original;
      camera.captures.close();
    });
    await tester.pumpWidget(
      const MaterialApp(home: PhoneRoomJoin(gameCatalog: EmptyGameCatalog())),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('카메라를 사용할 수 없어요'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'ab-12가3');
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      'AB123',
    );
    expect(find.text('입력 완료'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  });
}

class _Observer extends NavigatorObserver {
  int pushes = 0;
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) => pushes++;
}

class FakeEntryCamera extends MobileScannerPlatform {
  int starts = 0;
  int stops = 0;
  bool denied = false;
  final captures = StreamController<BarcodeCapture?>.broadcast();
  @override
  Stream<BarcodeCapture?> get barcodesStream => captures.stream;
  @override
  Stream<TorchState> get torchStateStream => const Stream.empty();
  @override
  Stream<double> get zoomScaleStateStream => const Stream.empty();
  @override
  Widget buildCameraView() => const ColoredBox(color: MosiColors.navy);
  @override
  Future<MobileScannerViewAttributes> start(StartOptions options) async {
    starts++;
    if (denied) {
      throw const MobileScannerException(
        errorCode: MobileScannerErrorCode.permissionDenied,
      );
    }
    return const MobileScannerViewAttributes(
      cameraDirection: CameraFacing.back,
      currentTorchMode: TorchState.off,
      size: Size(300, 300),
    );
  }

  @override
  Future<void> stop() async {
    stops++;
  }

  @override
  Future<void> dispose() async {}
  @override
  Future<void> updateScanWindow(Rect? window) async {}
}

class _DirectJoinProvider extends RoomProvider {
  _DirectJoinProvider() : super(gameCatalog: const EmptyGameCatalog());

  final _result = Completer<bool>();
  int validations = 0;
  int joins = 0;
  String? nickname;
  String? characterId;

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
