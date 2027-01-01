import 'package:flutter/material.dart';
import 'package:game_kit/core/time/request_deadline.dart';
import 'package:project00/platform/home/gamelist/service/game_list_service.dart';
import 'package:project00/platform/home/gamelist/models/game_info.dart';
import 'package:project00/platform/home/store/models/game_bundle.dart';
import 'package:project00/platform/home/store/services/game_bundle_service.dart';

enum GameListScope { library, store }

class GameProvider extends ChangeNotifier {
  GameProvider({
    GameService? service,
    GameBundleService? bundleService,
    this.scope = GameListScope.library,
  }) : _service = service ?? GameService(),
       _bundleService = bundleService ?? GameBundleService();

  final GameService _service;
  final GameBundleService _bundleService;
  final GameListScope scope;

  @visibleForTesting
  GameService get service => _service;

  List<GameInfo> games = [];
  List<GameBundle> bundles = [];
  bool isLoading = false;
  String? errorMessage;
  String? bundleErrorMessage;

  bool _isDisposed = false;
  final RequestDeadline _deadline = RequestDeadline();
  Future<void>? _fetchInFlight;
  Future<void>? _fetchBundlesInFlight;

  @override
  void notifyListeners() {
    if (!_isDisposed) {
      super.notifyListeners();
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    _deadline.cancel();
    super.dispose();
  }

  Future<void> fetchGames() {
    if (_isDisposed) return Future.value();
    return _fetchInFlight ??= Future<void>.microtask(_fetchGames).whenComplete(
      () {
        _fetchInFlight = null;
      },
    );
  }

  Future<void> _fetchGames() async {
    if (_isDisposed) return;
    try {
      isLoading = true;
      errorMessage = null;
      notifyListeners();

      final result = await _deadline.wait(switch (scope) {
        GameListScope.library => _service.fetchGames(),
        GameListScope.store => _service.fetchStoreGames(),
      }, const Duration(seconds: 12));
      if (!_isDisposed) games = result;
    } catch (_) {
      // Keep a stable source message here. The UI localizes it at render time,
      // so an open lobby also updates when the display language changes.
      errorMessage = '게임 목록을 불러오지 못했습니다.';
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> fetchStoreBundles() {
    if (_isDisposed || scope != GameListScope.store) return Future.value();
    return _fetchBundlesInFlight ??=
        Future<void>.microtask(() async {
          try {
            bundleErrorMessage = null;
            bundles = await _bundleService.fetchStoreBundles();
          } catch (_) {
            bundleErrorMessage = '게임 목록을 불러오지 못했습니다.';
          } finally {
            notifyListeners();
          }
        }).whenComplete(() {
          _fetchBundlesInFlight = null;
        });
  }
}
