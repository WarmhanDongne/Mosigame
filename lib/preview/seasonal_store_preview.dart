import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:project00/platform/home/gamelist/models/game_info.dart';
import 'package:project00/platform/home/gamelist/provider/game_list_provider.dart';
import 'package:project00/platform/home/gamelist/service/game_list_service.dart';
import 'package:project00/platform/home/store/screens/tablet_store_screen.dart';
import 'package:project00/platform/home/store/services/game_bundle_service.dart';
import 'package:project00/platform/theme/platform_theme.dart';
import 'package:project00/platform/theme/seasonal_theme_schedule.dart';
import 'package:project00/platform/theme/special_day_theme.dart';
import 'package:project00/platform/theme/special_day_theme_widgets.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  runApp(const SeasonalStorePreview());
}

/// 실제 상점을 네 테마로 동시에 보거나 한 테마를 전체 화면으로 확인합니다.
class SeasonalStorePreview extends StatefulWidget {
  const SeasonalStorePreview({
    super.key,
    this.initialSelectedId,
    this.showMenu = true,
    this.removeSafeAreaPadding = true,
  });

  final String? initialSelectedId;
  final bool showMenu;
  final bool removeSafeAreaPadding;

  @override
  State<SeasonalStorePreview> createState() => _SeasonalStorePreviewState();
}

class _SeasonalStorePreviewState extends State<SeasonalStorePreview> {
  static const options = <(String, String)>[
    ('none', '기본'),
    ('christmas', '크리스마스'),
    ('halloween', '할로윈'),
    ('new-year', '새해'),
  ];

  String? selectedId;
  late final _PreviewGames games = _PreviewGames();

  @override
  void initState() {
    super.initState();
    selectedId = widget.initialSelectedId;
  }

  @override
  void dispose() {
    games.dispose();
    super.dispose();
  }

  SpecialDayThemeData _themeFor(String id) => id == 'none'
      ? SpecialDayThemeData.none
      : SpecialDayThemeData.fromMap({
          'id': id,
          'enabled': true,
          'colors': SeasonalThemeSchedule.palette[id],
        });

  Widget _store(String id) {
    final theme = _themeFor(id);
    final store = SpecialDayThemeScope(
      data: theme,
      child: Theme(
        data: PlatformTheme.light(specialDayTheme: theme),
        child: TabletStoreScreen(
          key: ValueKey('preview-store-$id'),
          gameProvider: games,
        ),
      ),
    );
    return widget.removeSafeAreaPadding
        ? MediaQuery.removePadding(
            context: context,
            removeTop: true,
            removeBottom: true,
            child: store,
          )
        : store;
  }

  Widget _viewMenu() => PopupMenuButton<String>(
    key: const ValueKey('preview-view-menu'),
    tooltip: '미리보기 화면 선택',
    onSelected: (id) => setState(() => selectedId = id == 'all' ? null : id),
    itemBuilder: (_) => [
      const PopupMenuItem(value: 'all', child: Text('한눈에 보기')),
      for (final (id, label) in options)
        PopupMenuItem(value: id, child: Text('$label 전체 화면')),
    ],
    child: Material(
      color: Theme.of(context).colorScheme.surface,
      shape: const CircleBorder(),
      child: const SizedBox(
        width: 36,
        height: 36,
        child: Center(child: Text('≡')),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: PlatformTheme.light(),
    home: Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: selectedId == null
                ? ColoredBox(
                    color: Theme.of(context).colorScheme.surface,
                    child: Padding(
                      padding: const EdgeInsets.all(8),
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final gap = 8.0;
                          return GridView.builder(
                            physics: const NeverScrollableScrollPhysics(),
                            gridDelegate:
                                SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: 2,
                                  mainAxisSpacing: gap,
                                  crossAxisSpacing: gap,
                                  childAspectRatio:
                                      (constraints.maxWidth - gap) /
                                      (constraints.maxHeight - gap),
                                ),
                            itemCount: options.length,
                            itemBuilder: (context, index) {
                              final (id, _) = options[index];
                              return GestureDetector(
                                key: ValueKey('preview-tile-$id'),
                                onTap: () => setState(() => selectedId = id),
                                child: ClipRect(
                                  child: FittedBox(
                                    fit: BoxFit.contain,
                                    child: SizedBox(
                                      width: 640,
                                      height: 400,
                                      child: _store(id),
                                    ),
                                  ),
                                ),
                              );
                            },
                          );
                        },
                      ),
                    ),
                  )
                : _store(selectedId!),
          ),
          if (widget.showMenu && selectedId == null)
            Positioned(
              left: 0,
              right: 0,
              top: 8,
              child: Center(child: _viewMenu()),
            )
          else if (widget.showMenu)
            Positioned(right: 8, top: 80, child: _viewMenu()),
        ],
      ),
    ),
  );
}

class _PreviewGames extends GameProvider {
  _PreviewGames() : super(service: _Games(), bundleService: _Bundles()) {
    games = [
      for (final (id, name) in [
        ('russian_roulette', '러시안 룰렛'),
        ('final_call', '파이널콜'),
        ('liars_poker', '라이어스 포커'),
      ])
        GameInfo.fromJson({
          'id': id,
          'name': name,
          'enabled': true,
          'storeVisible': true,
          'minPlayers': 2,
          'maxPlayers': 8,
          'playTime': 15,
          'description': '게임 설명을 확인하세요.',
        }),
    ];
  }

  @override
  Future<void> fetchGames() async {}

  @override
  Future<void> fetchStoreBundles() async {}
}

class _Games implements GameService {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Bundles implements GameBundleService {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
