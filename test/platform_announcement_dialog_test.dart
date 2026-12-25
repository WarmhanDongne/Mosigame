import 'package:project00/platform/theme/platform_theme.dart';
import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project00/platform/announcements/models/platform_announcement.dart';
import 'package:project00/platform/announcements/widgets/platform_announcement_dialog.dart';

void main() {
  const surfaceKey = Key('platform-announcement-test-surface');
  const notice = PlatformAnnouncement(
    kind: PlatformAnnouncementKind.notice,
    active: true,
    localized: {
      'ko': PlatformAnnouncementCopy(title: '새 소식', body: '상점에서 확인하세요.'),
    },
  );
  const maintenance = PlatformAnnouncement(
    kind: PlatformAnnouncementKind.maintenance,
    active: true,
    localized: {
      'ko': PlatformAnnouncementCopy(title: '점검 안내', body: '잠시 뒤 만나요.'),
    },
    maintenancePeriod: '15:00 - 16:00',
  );
  const noticeWithoutStore = PlatformAnnouncement(
    kind: PlatformAnnouncementKind.notice,
    active: true,
    showStoreButton: false,
    localized: {
      'ko': PlatformAnnouncementCopy(title: '새 소식', body: '공지 내용입니다.'),
    },
  );

  Future<void> openDialog(
    WidgetTester tester, {
    required Size size,
    required PlatformAnnouncement announcement,
    VoidCallback? onOpenStore,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    late BuildContext hostContext;
    await tester.pumpWidget(
      RepaintBoundary(
        key: surfaceKey,
        child: MaterialApp(
          theme: PlatformTheme.light(),
          home: Builder(
            builder: (context) {
              hostContext = context;
              return const SizedBox.expand();
            },
          ),
        ),
      ),
    );
    unawaited(
      showPlatformAnnouncementDialog(
        context: hostContext,
        announcement: announcement,
        onOpenStore: onOpenStore,
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('태블릿 공지는 닫기와 상점으로 버튼 폭이 같다', (tester) async {
    var storeOpened = false;
    await openDialog(
      tester,
      size: const Size(1024, 768),
      announcement: notice,
      onOpenStore: () => storeOpened = true,
    );

    final close = find.byKey(const Key('platform-announcement-close'));
    final store = find.byKey(const Key('platform-announcement-store'));
    expect(close, findsOneWidget);
    expect(store, findsOneWidget);
    expect(find.text('상점으로'), findsOneWidget);
    expect(tester.getSize(close).width, tester.getSize(store).width);

    await tester.tap(store);
    await tester.pumpAndSettle();
    expect(storeOpened, isTrue);
    expect(find.text('새 소식'), findsNothing);
  });

  testWidgets('휴대폰 공지는 상점 이동 콜백이 있어도 닫기만 표시한다', (tester) async {
    var storeOpened = false;
    await openDialog(
      tester,
      size: const Size(390, 844),
      announcement: notice,
      onOpenStore: () => storeOpened = true,
    );

    final close = find.byKey(const Key('platform-announcement-close'));
    expect(close, findsOneWidget);
    expect(find.text('상점으로'), findsNothing);
    expect(tester.getSize(close).width, greaterThan(270));
    expect(
      find.byKey(const Key('platform-announcement-badge-notice')),
      findsOneWidget,
    );
    expect(find.byIcon(Icons.campaign_outlined), findsOneWidget);
    await tester.tap(close);
    await tester.pumpAndSettle();
    expect(storeOpened, isFalse);
  });

  testWidgets('상점 버튼을 끈 태블릿 공지는 긴 닫기 버튼 하나만 표시한다', (tester) async {
    await openDialog(
      tester,
      size: const Size(1024, 768),
      announcement: noticeWithoutStore,
      onOpenStore: () {},
    );

    final close = find.byKey(const Key('platform-announcement-close'));
    expect(close, findsOneWidget);
    expect(find.text('상점으로'), findsNothing);
    final card = tester.getSize(find.byKey(const Key('lobby-modal-card')));
    // 긴 버튼 하나는 카드 안쪽 폭을 모두 씁니다.
    expect(tester.getSize(close).width, greaterThan(card.width * .8));
  });

  testWidgets('상점 버튼을 끈 휴대폰 공지는 긴 닫기 버튼 하나만 표시한다', (tester) async {
    await openDialog(
      tester,
      size: const Size(390, 844),
      announcement: noticeWithoutStore,
      onOpenStore: () {},
    );

    final close = find.byKey(const Key('platform-announcement-close'));
    expect(close, findsOneWidget);
    expect(find.text('상점으로'), findsNothing);
    expect(tester.getSize(close).width, greaterThan(270));
  });

  testWidgets('점검 모달은 버튼이 없고 바깥 터치와 뒤로가기로 닫히지 않는다', (tester) async {
    await openDialog(
      tester,
      size: const Size(390, 844),
      announcement: maintenance,
    );

    expect(find.byKey(const Key('platform-announcement-close')), findsNothing);
    expect(
      find.byKey(const Key('platform-announcement-badge-maintenance')),
      findsOneWidget,
    );
    expect(find.text('15:00 - 16:00'), findsOneWidget);
    expect(find.text('점검 시간'), findsOneWidget);

    await tester.tapAt(const Offset(8, 8));
    await tester.pumpAndSettle();
    expect(find.text('점검 안내'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('점검 안내'), findsOneWidget);
  });

  testWidgets('공지와 점검 카드는 새 로비 팝업 모양을 쓴다', (tester) async {
    for (final announcement in [notice, maintenance]) {
      // 앞에서 연 팝업이 남아 카드가 두 장이 되지 않게 화면을 비웁니다.
      await tester.pumpWidget(const SizedBox.shrink());
      await openDialog(
        tester,
        size: const Size(390, 844),
        announcement: announcement,
      );

      final frame = tester.widget<Container>(
        find.byKey(const Key('lobby-modal-card')),
      );
      final decoration = frame.decoration! as BoxDecoration;
      // 검정 테두리·각진 그림자 대신 연보라 테두리와 흐린 그림자입니다.
      expect(decoration.border, isNotNull);
      expect(decoration.boxShadow!.single.blurRadius, greaterThan(0));
      expect(
        find.byKey(const Key('platform-announcement-frame')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('공지 모달 상단 안쪽에는 검정 가로선 픽셀이 없다', (tester) async {
    await openDialog(tester, size: const Size(390, 844), announcement: notice);

    final frameRect = tester.getRect(find.byKey(const Key('lobby-modal-card')));
    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(surfaceKey),
    );
    final capture = await tester.runAsync(() async {
      final image = await boundary.toImage();
      final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
      final result = (
        bytes: data!.buffer.asUint8List(),
        imageWidth: image.width,
      );
      image.dispose();
      return result;
    });
    expect(capture, isNotNull);
    final (:bytes, :imageWidth) = capture!;
    final y = frameRect.top.round() + 3;

    for (final x in [
      frameRect.left.round() + 80,
      frameRect.right.round() - 80,
    ]) {
      final offset = (y * imageWidth + x) * 4;
      expect(bytes[offset], greaterThan(230));
      expect(bytes[offset + 1], greaterThan(230));
      expect(bytes[offset + 2], greaterThan(230));
    }
  });
}
