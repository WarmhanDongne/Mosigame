import 'package:flutter/material.dart';
import 'package:project00/platform/home/store/screens/tablet_store_screen.dart';
import 'package:project00/platform/home/gamelist/provider/game_list_provider.dart';
import 'package:project00/platform/home/gamelist/service/game_list_service.dart';
import 'package:project00/platform/home/gamelist/models/game_info.dart';
import 'package:project00/platform/home/store/services/game_bundle_service.dart';
import 'support/palette_preview_app.dart';

void main() => runApp(buildPlatformStoreThemePreview());
Widget buildPlatformStoreThemePreview() =>
    PalettePreviewApp(title: '플랫폼 상점', builder: (_) => const _Store());

class _Store extends StatefulWidget {
  const _Store();
  @override
  State<_Store> createState() => _StoreState();
}

class _StoreState extends State<_Store> {
  late final provider = _Provider();
  @override
  void dispose() {
    provider.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Wrap(
        children: [
          for (final mode in ['기본', '빈 목록', '로딩', '오류'])
            TextButton(
              onPressed: () => setState(() => provider.mode(mode)),
              child: Text(mode),
            ),
        ],
      ),
      Expanded(child: TabletStoreScreen(gameProvider: provider)),
    ],
  );
}

class _Provider extends GameProvider {
  _Provider() : super(service: _Games(), bundleService: _Bundles()) {
    mode('기본');
  }
  void mode(String state) {
    games = state == '빈 목록'
        ? []
        : [
            for (final id in ['liars_poker', 'final_call', 'russian_roulette'])
              GameInfo.fromJson({
                'id': id,
                'name': id,
                'enabled': true,
                'storeVisible': true,
                'minPlayers': 2,
                'maxPlayers': 8,
                'playTime': 15,
                'description': '게임 설명을 확인하세요.',
              }),
          ];
    isLoading = state == '로딩';
    errorMessage = state == '오류' ? '목록을 불러오지 못했습니다.' : null;
    notifyListeners();
  }

  @override
  Future<void> fetchGames() async {}
  @override
  Future<void> fetchStoreBundles() async {}
}

class _Games implements GameService {
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _Bundles implements GameBundleService {
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}
