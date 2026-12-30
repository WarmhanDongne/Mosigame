import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:game_kit/firebase/firebase_backend.dart';
import 'package:game_kit/core/time/server_clock.dart';
import 'package:project00/platform/theme/seasonal_theme_schedule.dart';
import 'package:project00/platform/theme/special_day_theme.dart';

typedef SpecialDayThemeDocumentReader =
    Future<Map<String, dynamic>?> Function();

/// 앱 셸이 한 번 구독하여 전체 화면에 같은 특별일 설정을 전달합니다.
/// 설정 변경과 행사 시작/종료 시각을 반영하며, 화면마다 구독하지 않습니다.
class SpecialDayThemeService {
  SpecialDayThemeService({
    this.firestore,
    this.readDocument,
    this.watchDocument,
    DateTime Function()? clock,
    this.timeout = const Duration(seconds: 3),
  }) : clock = clock ?? _serverNow;

  final FirebaseFirestore? firestore;
  final SpecialDayThemeDocumentReader? readDocument;
  final Stream<Map<String, dynamic>?> Function()? watchDocument;
  final DateTime Function() clock;
  final Duration timeout;

  static DateTime _serverNow() =>
      DateTime.fromMillisecondsSinceEpoch(ServerClock.nowMillis(), isUtc: true);

  bool get _clockReady =>
      readDocument != null || watchDocument != null || ServerClock.hasSynced;

  Future<SpecialDayThemeData> load({DateTime? now, String? device}) async {
    try {
      final data = await (readDocument ?? _readFromFirestore)().timeout(
        timeout,
      );
      if (now == null && !_clockReady) {
        final deadline = DateTime.now().add(timeout);
        while (!_clockReady && DateTime.now().isBefore(deadline)) {
          await Future<void>.delayed(const Duration(milliseconds: 100));
        }
      }
      if (now == null && !_clockReady) return SpecialDayThemeData.none;
      if (data?['themes'] is Map) {
        return SeasonalThemeSchedule.activeTheme(
          data,
          now ?? clock(),
          device: device,
        );
      }
      return SpecialDayThemeData.fromMap(
        data,
      ).activeAt(now ?? clock(), device: device);
    } catch (_) {
      return SpecialDayThemeData.none;
    }
  }

  /// initial loader를 주입한 테스트/Preview는 Firebase 구독 없이 동작합니다.
  Stream<SpecialDayThemeData> watch({String? device}) {
    if (readDocument != null) return Stream.fromFuture(load(device: device));
    return Stream<SpecialDayThemeData>.multi((controller) {
      Timer? boundary;
      var closed = false;
      Map<String, dynamic>? current;
      void publish(Map<String, dynamic>? data) {
        if (closed) return;
        current = data;
        boundary?.cancel();
        if (!_clockReady) {
          controller.add(SpecialDayThemeData.none);
          boundary = Timer(
            const Duration(milliseconds: 200),
            () => publish(current),
          );
          return;
        }
        final now = clock();
        if (data?['themes'] is Map) {
          controller.add(
            SeasonalThemeSchedule.activeTheme(data, now, device: device),
          );
          final next = SeasonalThemeSchedule.nextBoundary(data, now);
          if (next != null) {
            boundary = Timer(next.difference(now), () => publish(current));
          }
          return;
        }
        final config = SpecialDayThemeData.fromMap(data);
        controller.add(config.activeAt(now, device: device));
        final next =
            [config.startsAt, config.endsAt]
                .whereType<DateTime>()
                .where((time) => time.isAfter(now))
                .toList()
              ..sort();
        if (next.isNotEmpty) {
          boundary = Timer(next.first.difference(now), () => publish(current));
        }
      }

      final source =
          watchDocument?.call() ??
          (firestore ?? FirebaseBackend.firestore)
              .collection('appConfig')
              .doc('seasonalThemes')
              .snapshots()
              .map((event) => event.data());
      final subscription = source.listen(
        publish,
        onError: (Object _) => publish(null),
      );
      controller.onCancel = () async {
        closed = true;
        boundary?.cancel();
        await subscription.cancel();
      };
    });
  }

  Future<Map<String, dynamic>?> _readFromFirestore() async {
    final database = firestore ?? FirebaseBackend.firestore;
    final snapshot = await database
        .collection('appConfig')
        .doc('seasonalThemes')
        .get();
    return snapshot.data();
  }
}
