import 'package:project00/platform/theme/platform_ui_effects.dart';
import 'package:project00/platform/theme/platform_ui_dimensions.dart';
import 'package:project00/platform/theme/platform_paints.dart';
import 'package:project00/platform/home/tablet/widgets/detail/game_presentation.dart';
import 'package:project00/platform/localization/platform_localizations.dart';
import 'package:project00/platform/theme/seasonal_theme_art.dart';
import 'package:project00/platform/theme/special_day_theme_widgets.dart';

import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:project00/platform/home/store/store_motion.dart';
import 'package:project00/platform/home/gamelist/provider/game_list_provider.dart';
import 'package:project00/platform/home/gamelist/models/game_info.dart';
import 'package:project00/platform/home/store/models/game_bundle.dart';
import 'package:project00/platform/home/store/services/game_purchase_gateway.dart';
import 'package:project00/platform/home/store/screens/tablet_store_game_detail.dart';

import 'package:flutter/material.dart';
import 'package:game_kit/core/constants/room_character.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:game_kit/mosi_ui/mosi_game_art.dart';
import 'package:game_kit/localization/game_locale.dart';

//=======================게임 상점 (UI만)==============================
// 시안 '모시 서점(신간 매대)'입니다. 매대에는 Firestore `games`에서
// `storeVisible`이 true인 게임과 공개 번들만 진열합니다. 윷놀이 3종은 상품 상세의
// 플레이 미리보기·구성품 탭을 제공하며, 번들 상세는 구성 게임과 개별 보유 상태를
// 보여줍니다. 결제·구매 복원은 [GamePurchaseGateway] 기본 구현이 비활성입니다.

const _canvas = Size(1194, 834);

Color _storeTheme(
  Color color, {
  MosiColorTheme mosiTheme = MosiColorTheme.base,
}) => mosiTheme.resolve(color);

void _notReady(BuildContext context, [String? message]) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(content: Text(message ?? context.l10n.purchaseNotice)),
    );
}

/// 시안 크기(1194×834)로 그린 화면을 기기 크기에 맞춰 줄이고 남는 곳은 [color]로 채웁니다.
class _DesignCanvas extends StatelessWidget {
  const _DesignCanvas({required this.color, required this.child});

  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: color,
      body: SafeArea(
        child: Center(
          child: FittedBox(
            fit: BoxFit.contain,
            child: SizedBox.fromSize(size: _canvas, child: child),
          ),
        ),
      ),
    );
  }
}

/// 매대 쪽지와 계산대 카드 문구입니다.
class _StoreCopy {
  const _StoreCopy({
    this.note = '',
    this.sub = '',
    this.meta = '',
    this.description = '',
    this.tilt = 0,
    this.spineShade = .2,
  });

  final String note;
  final String sub;
  final String meta;

  /// 게임 문서는 항상 Firestore 소개를 쓰고, 곧 나올 게임만 이 값을 씁니다.
  final String description;

  /// 손글씨 쪽지가 기울어진 각도(도)입니다.
  final double tilt;
  final double spineShade;
}

/// 쪽지 문구와 책 기울기는 시각 연출입니다. 게임 소개는 Firestore에서 읽습니다.
const _knownCopy = {
  'liars_poker': _StoreCopy(tilt: -2, spineShade: .22),
  'mafia': _StoreCopy(tilt: 1.5, spineShade: .3),
  'final_call': _StoreCopy(tilt: -1, spineShade: .1),
  'holdem': _StoreCopy(tilt: 1, spineShade: .18),
  'yut': _StoreCopy(tilt: -1.5, spineShade: .26),
  'strategy_yut': _StoreCopy(tilt: 1, spineShade: .16),
  'strategy_yut_edition': _StoreCopy(tilt: -1.2, spineShade: .12),
};

/// 매대 맨 끝 '곧 나올 게임' 자리 문구입니다.
_StoreCopy get _comingSoonCopy => _StoreCopy(
  note: GameLocale.select(
    ko: '새 게임이 곧 진열돼요',
    en: 'A new game is coming',
    zhHans: '新游戏即将上架',
    zhHant: '新遊戲即將上架',
  ),
  sub: '곧 나올 게임'.localized,
  meta: GameLocale.select(
    ko: '다음 신간',
    en: 'Next release',
    zhHans: '下款新作',
    zhHant: '下款新作',
  ),
  description: GameLocale.select(
    ko: '곧 새로운 게임이 이 매대에 진열될 거예요. 조금만 기다려 주세요!',
    en: 'A new game will arrive on this shelf soon. Stay tuned!',
    zhHans: '新游戏即将上架，敬请期待！',
    zhHant: '新遊戲即將上架，敬請期待！',
  ),
  tilt: 2,
  spineShade: .12,
);

/// 매대에 놓이는 게임·번들·'곧 나올 게임' 항목입니다.
class _StoreEntry {
  const _StoreEntry({
    required this.id,
    required this.game,
    required this.copy,
    this.bundle,
    this.bundleGames = const [],
    this.order = 0,
  });

  /// 책 키(`store-book-<id>`)에 쓰는 값입니다. 게임·번들 ID 또는 `soon`입니다.
  final String id;
  final GameInfo? game;
  final GameBundle? bundle;
  final List<GameInfo> bundleGames;
  final int order;
  final _StoreCopy copy;

  String name(Locale? locale) {
    final bundle = this.bundle;
    if (bundle != null) {
      return bundle.localizedName(locale ?? const Locale('ko'));
    }
    final game = this.game;
    if (game == null) return '곧 나올 게임'.localized;
    return game.localizedName(locale ?? const Locale('ko'));
  }

  String description(Locale locale) {
    final bundle = this.bundle;
    if (bundle != null) return bundle.localizedDescription(locale);
    final game = this.game;
    if (game == null) return copy.description;
    return game.effectiveTabletDescriptionFor(locale);
  }

  String meta(Locale locale) {
    if (bundle != null) {
      return GameLocale.select(
        ko: '${bundleGames.length}종 게임 묶음',
        en: '${bundleGames.length}-GAME BUNDLE',
        zhHans: '${bundleGames.length}款游戏组合',
        zhHant: '${bundleGames.length}款遊戲組合',
      );
    }
    final game = this.game;
    if (game == null) return copy.meta;
    return game.localizedGenresText(locale, separator: ' · ');
  }

  String note(Locale locale) {
    if (bundle != null) {
      return GameLocale.select(
        ko: '묶음 상품',
        en: 'BUNDLE',
        zhHans: '组合',
        zhHant: '組合',
      );
    }
    final game = this.game;
    if (game == null) return copy.note;
    final genres = game.localizedGenresFor(locale);
    return genres.isEmpty ? '' : genres.first;
  }

  String sub(Locale locale) {
    if (bundle != null) {
      return bundleGames.map((game) => game.localizedName(locale)).join(' · ');
    }
    final game = this.game;
    if (game == null) return copy.sub;
    return game.localizedGenresFor(locale).skip(1).join(' · ');
  }

  bool get canPlay {
    if (bundle != null) return false;
    final game = this.game;
    return game != null && game.enabled && game.isAccessible;
  }

  bool get bundleOwned =>
      bundle != null &&
      bundle!.gameIds.every(
        (id) => bundleGames.any((game) => game.id == id && game.isOwned),
      );
}

_StoreCopy _copyFor(GameInfo game, int index) =>
    _knownCopy[game.id] ?? _StoreCopy(tilt: index.isEven ? -1.5 : 1.5);

bool _hasYutStoreDetail(String gameId) =>
    GamePresentationCatalog.find(gameId)?.yutStoreDetail ?? false;

class TabletStoreScreen extends StatefulWidget {
  const TabletStoreScreen({
    super.key,
    required this.gameProvider,
    this.purchaseGateway = const DisabledGamePurchaseGateway(),
    this.onEntitlementsChanged,
  });
  final GameProvider gameProvider;
  final GamePurchaseGateway purchaseGateway;
  final Future<void> Function()? onEntitlementsChanged;

  @override
  State<TabletStoreScreen> createState() => _TabletStoreScreenState();
}

class _TabletStoreScreenState extends State<TabletStoreScreen> {
  /// 고른 책(`_StoreEntry.id`)입니다. 없으면 매대의 첫 책을 고릅니다.
  String? _selectedId;
  bool _purchaseBusy = false;
  int _pageStart = 0;
  @override
  void initState() {
    super.initState();
    widget.gameProvider.addListener(_catalogChanged);
    if (widget.gameProvider.games.isEmpty && !widget.gameProvider.isLoading) {
      widget.gameProvider.fetchGames();
    }
    if (widget.gameProvider.bundles.isEmpty) {
      widget.gameProvider.fetchStoreBundles();
    }
  }

  void _catalogChanged() {
    if (mounted) {
      setState(() {
        final maxPageStart = ((_entries.length - 1) ~/ 4) * 4;
        _pageStart = math.min(_pageStart, maxPageStart);
      });
    }
  }

  @override
  void dispose() {
    widget.gameProvider.removeListener(_catalogChanged);
    super.dispose();
  }

  /// Firestore `storeVisible`이 true인 게임만 `order` 순서로 진열하고,
  /// 맨 끝에 '곧 나올 게임' 자리를 둡니다.
  List<_StoreEntry> get _entries {
    final games =
        widget.gameProvider.games.where((game) => game.storeVisible).toList()
          ..sort((a, b) => a.order.compareTo(b.order));
    final entries = <_StoreEntry>[
      for (final (index, game) in games.indexed)
        _StoreEntry(
          id: game.id,
          game: game,
          copy: _copyFor(game, index),
          order: game.order,
        ),
      for (final bundle in widget.gameProvider.bundles.where(
        (bundle) =>
            bundle.gameIds.every((id) => games.any((game) => game.id == id)),
      ))
        _StoreEntry(
          id: 'bundle:${bundle.id}',
          game: null,
          bundle: bundle,
          bundleGames: games
              .where((game) => bundle.gameIds.contains(game.id))
              .toList(growable: false),
          copy: _StoreCopy(tilt: -1, spineShade: .14),
          order: bundle.order,
        ),
    ]..sort((left, right) => left.order.compareTo(right.order));
    entries.add(
      _StoreEntry(
        id: 'soon',
        game: null,
        copy: _comingSoonCopy,
        order: 1 << 30,
      ),
    );
    return entries;
  }

  _StoreEntry _current(List<_StoreEntry> entries) => entries.firstWhere(
    (entry) => entry.id == _selectedId,
    orElse: () => entries.first,
  );

  String _status(_StoreEntry entry) {
    if (entry.bundle != null) {
      if (widget.gameProvider.bundleErrorMessage != null) {
        return context.l10n.checkFailed;
      }
      if (widget.gameProvider.isLoading) return context.l10n.checking;
      if (entry.bundleOwned) return context.l10n.owned;
      final ownedCount = entry.bundleGames.where((game) => game.isOwned).length;
      return GameLocale.select(
        ko: ownedCount == 0 ? '구매 준비 중' : '$ownedCount종 보유',
        en: ownedCount == 0 ? 'COMING SOON' : '$ownedCount OWNED',
        zhHans: ownedCount == 0 ? '即将推出' : '已拥有$ownedCount款',
        zhHant: ownedCount == 0 ? '即將推出' : '已擁有$ownedCount款',
      );
    }
    final game = entry.game;
    if (game == null) return context.l10n.comingSoon;
    if (widget.gameProvider.isLoading) return context.l10n.checking;
    if (widget.gameProvider.errorMessage != null) {
      return context.l10n.checkFailed;
    }
    if (!game.enabled) return context.l10n.comingSoon;
    return game.isOwned
        ? context.l10n.owned
        : game.isFree
        ? context.l10n.free
        : context.l10n.purchaseSoon;
  }

  void _select(_StoreEntry entry) => setState(() => _selectedId = entry.id);

  void _openDetails(_StoreEntry entry) {
    final game = entry.game;
    final bundle = entry.bundle;
    if (game == null && bundle == null) return;
    Navigator.of(context).push<void>(
      MosiPageRoute<void>(
        builder: (_) => game != null
            ? TabletStoreGameDetail(game: game)
            : TabletStoreBundleDetail(
                bundle: bundle!,
                games: entry.bundleGames,
              ),
      ),
    );
  }

  Future<void> _act(_StoreEntry entry) async {
    if (_purchaseBusy) return;
    if (entry.id == 'soon' && widget.gameProvider.bundleErrorMessage != null) {
      widget.gameProvider.fetchStoreBundles();
      _notReady(context, context.l10n.checking);
      return;
    }
    if (entry.bundle != null) {
      if (widget.gameProvider.bundleErrorMessage != null) {
        widget.gameProvider.fetchStoreBundles();
      } else {
        _notReady(
          context,
          GameLocale.select(
            ko: '묶음 상품 구매는 준비 중입니다. 구매가 열리면 포함된 게임별 소유권을 각각 지급합니다.',
            en: 'Bundle purchases are coming soon. Each included game will receive separate ownership.',
            zhHans: '组合购买即将推出。购买后将分别获得组合内各款游戏的所有权。',
            zhHant: '組合購買即將推出。購買後將分別取得組合內各款遊戲的所有權。',
          ),
        );
      }
      return;
    }
    if (widget.gameProvider.errorMessage != null) {
      widget.gameProvider.fetchGames();
      return;
    }
    if (entry.canPlay) {
      Navigator.of(context).pop(entry.game!.id);
      return;
    }
    final game = entry.game;
    if (game != null && game.enabled && !game.isFree && !game.isOwned) {
      setState(() => _purchaseBusy = true);
      try {
        final result = await widget.purchaseGateway.purchase(game);
        if (!mounted) return;
        if (result == GamePurchaseResult.entitlementsChanged) {
          await widget.gameProvider.fetchGames();
          await widget.onEntitlementsChanged?.call();
        } else {
          _notReady(context, context.l10n.purchaseNotice);
        }
      } catch (_) {
        if (mounted) _notReady(context, context.l10n.purchaseNotice);
      } finally {
        if (mounted) setState(() => _purchaseBusy = false);
      }
      return;
    }
    _notReady(
      context,
      entry.game == null
          ? '새 게임 소식은 상점에서 확인해 주세요. 알림 신청은 준비 중이에요.'.localized
          : context.l10n.purchaseNotice,
    );
  }

  Future<void> _restorePurchases() async {
    if (_purchaseBusy) return;
    setState(() => _purchaseBusy = true);
    try {
      final result = await widget.purchaseGateway.restorePurchases();
      if (!mounted) return;
      if (result == GamePurchaseResult.entitlementsChanged) {
        await widget.gameProvider.fetchGames();
        await widget.onEntitlementsChanged?.call();
      } else {
        _notReady(context, context.l10n.restoreSoon);
      }
    } catch (_) {
      if (mounted) _notReady(context, context.l10n.restoreSoon);
    } finally {
      if (mounted) setState(() => _purchaseBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context);
    final allEntries = _entries;
    const pageSize = 4;
    final pageCount = (allEntries.length / pageSize).ceil();
    final pageIndex = (_pageStart ~/ pageSize).clamp(0, pageCount - 1).toInt();
    final pageStart = pageIndex * pageSize;
    final entries = allEntries.skip(pageStart).take(pageSize).toList();
    final current = _current(entries);
    final chip = _status(current);
    final buttonLabel = widget.gameProvider.isLoading || _purchaseBusy
        ? context.l10n.checkingProgress
        : widget.gameProvider.errorMessage != null
        ? context.l10n.checkAgain
        : current.canPlay
        ? context.l10n.playFromShelf
        : current.game != null && !current.game!.enabled
        ? context.l10n.releaseSoon
        : current.game == null
        ? context.l10n.releaseSoon
        : context.l10n.purchaseSoon;
    final seasonalTheme = SpecialDayThemeScope.of(context);
    final seasonalStore =
        seasonalTheme.enabled &&
        SeasonalThemeArt.asset(seasonalTheme.id, 'store') != null;
    final seasonalLayout = seasonalStore
        ? SeasonalThemeArt.storeLayouts[seasonalTheme.id]
        : null;
    // 보통 상점은 기존 행 폭을 유지합니다. 시즌 매대는 이미지와 같은
    // 1280×800 좌표계에서 각각의 칸 중심에 책을 놓습니다.
    final bookRow = Size(
      math.max(_bookRow.width, entries.length * 268.5),
      _bookRow.height,
    );
    Widget reveal(Widget child) =>
        seasonalStore &&
            SeasonalThemeArt.storeOffImages.containsKey(seasonalTheme.id)
        ? SeasonalStoreReveal(child: child)
        : child;
    final defaultBackground = _storeTheme(
      PlatformPaints.resolve(MosiColorTheme.of(context), MosiColors.cream),
      mosiTheme: MosiColorTheme.of(context),
    );
    final storeBackground = seasonalStore
        ? SeasonalThemeArt.baseColors[seasonalTheme.id] ?? defaultBackground
        : defaultBackground;
    return Scaffold(
      backgroundColor: storeBackground,
      body: Stack(
        children: [
          if (seasonalStore)
            Positioned.fill(
              child: ImageFiltered(
                imageFilter: ui.ImageFilter.blur(
                  sigmaX: SeasonalThemeArt.storeNarrowBackdropBlur,
                  sigmaY: SeasonalThemeArt.storeNarrowBackdropBlur,
                ),
                child: Image.asset(
                  SeasonalThemeArt.asset(seasonalTheme.id, 'store')!,
                  fit: BoxFit.cover,
                ),
              ),
            ),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final width = constraints.maxWidth;
                final height = constraints.maxHeight;
                final compact = width < 1000;
                final inset = compact ? 16.0 : 32.0;
                // 시안의 헤더(간판 포함)·계산대 높이입니다. 매대 위 책 영역은 남은 높이에 맞춰 줄입니다.
                final headerHeight = compact ? 84.0 : 96.0;
                const counterHeight = 168.0;
                final displayTop = seasonalStore
                    ? height * .344
                    : inset + headerHeight;
                final displayHeight = math.max(
                  0.0,
                  height -
                      (seasonalStore ? height * .306 : counterHeight) -
                      displayTop,
                );
                final scale = math.min(
                  (width - inset * 2) / bookRow.width,
                  displayHeight / bookRow.height,
                );
                final tableHeight = 78 * scale;
                final wallBottom =
                    counterHeight + _wallBottomRatio * 506 * scale;
                final wallTop = math.max(
                  inset + 40,
                  height - wallBottom - 272 * scale,
                );
                return ColoredBox(
                  color: seasonalStore ? Colors.transparent : storeBackground,
                  child: Stack(
                    children: [
                      if (seasonalStore)
                        const Positioned.fill(child: SeasonalStoreBackdrop()),
                      // 뒷벽 책장
                      if (!seasonalStore)
                        Positioned(
                          left: 0,
                          right: 0,
                          top: wallTop,
                          bottom: wallBottom,
                          child: RepaintBoundary(
                            child: CustomPaint(
                              painter: _BackShelfPainter(
                                mosiTheme: MosiColorTheme.of(context),
                              ),
                            ),
                          ),
                        ),
                      // 매대
                      if (!seasonalStore)
                        Positioned(
                          left: 0,
                          right: 0,
                          bottom: counterHeight,
                          height: tableHeight,
                          child: _DisplayTable(scale: scale),
                        ),
                      // 계산대
                      if (!seasonalStore)
                        Positioned(
                          left: 0,
                          right: 0,
                          bottom: 0,
                          height: counterHeight,
                          child: Container(
                            decoration: BoxDecoration(
                              color: _storeTheme(
                                PlatformPaints.resolve(
                                  MosiColorTheme.of(context),
                                  MosiColors.violet,
                                ),
                                mosiTheme: MosiColorTheme.of(context),
                              ),
                              border: Border(
                                top: BorderSide(
                                  color: _storeTheme(
                                    PlatformPaints.resolve(
                                      MosiColorTheme.of(context),
                                      MosiColors.ink,
                                    ),
                                    mosiTheme: MosiColorTheme.of(context),
                                  ),
                                  width: 4,
                                ),
                              ),
                            ),
                          ),
                        ),
                      // 시즌 원본 매대와 커버를 같은 좌표계에서 함께 확대합니다.
                      if (seasonalLayout != null)
                        Positioned.fill(
                          child: reveal(
                            SeasonalStoreCanvas(
                              child: Stack(
                                children: [
                                  for (final (i, entry) in entries.indexed)
                                    Positioned(
                                      left: seasonalLayout.bookCenters[i] - 110,
                                      top: seasonalLayout.bookTop,
                                      width: 220,
                                      child: Transform.scale(
                                        scale: seasonalLayout.bookScale,
                                        alignment: Alignment.topCenter,
                                        child: _StoreBook(
                                          key: ValueKey(
                                            'store-book-${entry.id}',
                                          ),
                                          entry: entry,
                                          owned:
                                              entry.game?.isOwned == true ||
                                              entry.bundleOwned,
                                          entranceIndex: i,
                                          selected: entry.id == current.id,
                                          seasonal: true,
                                          onTap: () => _select(entry),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      // 기본 상점의 신간 매대 위 책
                      if (!seasonalStore)
                        Positioned(
                          left: inset,
                          right: inset,
                          top: displayTop,
                          bottom: counterHeight,
                          child: reveal(
                            FittedBox(
                              fit: BoxFit.contain,
                              alignment: Alignment.bottomCenter,
                              child: SizedBox.fromSize(
                                size: bookRow,
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceAround,
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    for (final (i, entry) in entries.indexed)
                                      _StoreBook(
                                        key: ValueKey('store-book-${entry.id}'),
                                        entry: entry,
                                        owned:
                                            entry.game?.isOwned == true ||
                                            entry.bundleOwned,
                                        entranceIndex: i,
                                        selected: entry.id == current.id,
                                        seasonal: false,
                                        onTap: () => _select(entry),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      if (pageCount > 1) ...[
                        Positioned(
                          left: 4,
                          top: displayTop + displayHeight * .47,
                          child: reveal(
                            _StorePageArrow(
                              key: const ValueKey('store-page-previous'),
                              label: GameLocale.select(
                                ko: '이전 상품',
                                en: 'Previous products',
                                zhHans: '上一页商品',
                                zhHant: '上一頁商品',
                              ),
                              icon: Icons.chevron_left_rounded,
                              enabled: pageIndex > 0,
                              onPressed: () => setState(() {
                                _pageStart = math.max(0, _pageStart - pageSize);
                              }),
                            ),
                          ),
                        ),
                        Positioned(
                          right: 4,
                          top: displayTop + displayHeight * .47,
                          child: reveal(
                            _StorePageArrow(
                              key: const ValueKey('store-page-next'),
                              label: GameLocale.select(
                                ko: '다음 상품',
                                en: 'Next products',
                                zhHans: '下一页商品',
                                zhHant: '下一頁商品',
                              ),
                              icon: Icons.chevron_right_rounded,
                              enabled: pageIndex < pageCount - 1,
                              onPressed: () => setState(() {
                                _pageStart = math.min(
                                  (pageCount - 1) * pageSize,
                                  _pageStart + pageSize,
                                );
                              }),
                            ),
                          ),
                        ),
                      ],
                      // 헤더: 선반 · 간판 · 구매 내역 복원
                      Positioned(
                        left: inset,
                        right: inset,
                        top: 0,
                        height: inset + headerHeight,
                        child: reveal(
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Padding(
                                  padding: EdgeInsets.only(top: inset),
                                  child: StoreEntrance(
                                    start: .25,
                                    offset: const Offset(0, -30),
                                    child: Align(
                                      alignment: Alignment.topLeft,
                                      child: _StoreHeaderButton(
                                        label: context.l10n.shelf,
                                        icon: Icons.chevron_left_rounded,
                                        onPressed: () =>
                                            Navigator.of(context).pop(),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              if (!seasonalStore ||
                                  seasonalTheme.id != 'halloween')
                                StoreEntrance(
                                  end: .55,
                                  offset: const Offset(0, -110),
                                  child: _HangingSign(
                                    title: context.l10n.galleryTitle,
                                    stringLength: inset + 4,
                                    compact: compact,
                                    subtitle: seasonalStore
                                        ? SeasonalThemeArt
                                              .storeSignSubtitles[seasonalTheme
                                              .id]
                                        : null,
                                  ),
                                ),
                              Expanded(
                                child: Padding(
                                  padding: EdgeInsets.only(top: inset),
                                  child: StoreEntrance(
                                    start: .25,
                                    offset: const Offset(0, -30),
                                    child: Align(
                                      alignment: Alignment.topRight,
                                      child: _StoreHeaderButton(
                                        label: context.l10n.restorePurchases,
                                        onPressed: _purchaseBusy
                                            ? null
                                            : () => _restorePurchases(),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      // 계산대 위 정보 카드
                      Positioned(
                        left: inset,
                        right: inset,
                        bottom: seasonalStore ? 12 : math.max(inset - 8, 12),
                        height: seasonalStore
                            ? math.min(90, height * .11)
                            : counterHeight - 24 - math.max(inset - 8, 12),
                        child: reveal(
                          StoreEntrance(
                            start: .45,
                            offset: const Offset(0, 80),
                            child: _CounterCard(
                              name: current.name(locale),
                              status: chip,
                              meta: current.meta(locale),
                              description: current.description(locale),
                              hint: width >= 1100,
                              compact: compact,
                              buttonLabel: buttonLabel,
                              onPressed:
                                  widget.gameProvider.isLoading || _purchaseBusy
                                  ? null
                                  : () => _act(current),
                              locale: locale,
                              showDetails:
                                  current.bundle != null ||
                                  (current.game != null &&
                                      _hasYutStoreDetail(current.game!.id)),
                              onDetails:
                                  current.bundle != null ||
                                      (current.game != null &&
                                          _hasYutStoreDetail(current.game!.id))
                                  ? () => _openDetails(current)
                                  : null,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// 시안의 책 4권 영역(좌우 60px 여백을 뺀 1074×506)입니다.
const _bookRow = Size(1074, 506);

/// 뒷벽 책장 아래 끝이 책 영역 바닥에서 떨어진 비율입니다(시안 666-390=276).
const _wallBottomRatio = 276 / 506;

class _StoreHeaderButton extends StatelessWidget {
  const _StoreHeaderButton({
    required this.label,
    required this.onPressed,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: MosiButton(
        label: label,
        onPressed: onPressed,
        background: PlatformPaints.resolve(
          MosiColorTheme.of(context),
          MosiColors.white,
        ),
        foreground: PlatformPaints.resolve(
          MosiColorTheme.of(context),
          MosiColors.ink,
        ),
        shadowOffset: PlatformUiDimensions.buttonShadowOffset4,
        // 그림자 4px를 더해 로비 머리줄 버튼과 같은 44px입니다.
        height: PlatformUiDimensions.buttonHeight40,
        fontSize: PlatformUiDimensions.buttonFontSize16,
        radius: PlatformUiDimensions.buttonRadius10,
        padding: const EdgeInsets.symmetric(horizontal: 18),
        leading: icon == null ? null : Icon(icon),
      ),
    );
  }
}

class _StorePageArrow extends StatelessWidget {
  const _StorePageArrow({
    super.key,
    required this.label,
    required this.icon,
    required this.enabled,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final bool enabled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    enabled: enabled,
    label: label,
    child: Material(
      color: PlatformPaints.resolve(
        MosiColorTheme.of(context),
        MosiColors.white,
      ).withValues(alpha: enabled ? .95 : .48),
      shape: const CircleBorder(),
      child: MosiPressSink(
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: enabled ? onPressed : null,
          child: Container(
            width: 46,
            height: 46,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: PlatformPaints.resolve(
                  MosiColorTheme.of(context),
                  MosiColors.ink,
                ),
                width: 2,
              ),
              boxShadow: [
                BoxShadow(
                  color: PlatformPaints.resolve(
                    MosiColorTheme.of(context),
                    MosiColors.ink,
                  ),
                  offset: PlatformUiEffects.shadow2x2,
                ),
              ],
            ),
            child: Icon(
              icon,
              color: PlatformPaints.resolve(
                MosiColorTheme.of(context),
                MosiColors.navy,
              ),
              size: 30,
            ),
          ),
        ),
      ),
    ),
  );
}

class _HangingSign extends StatelessWidget {
  const _HangingSign({
    required this.title,
    required this.stringLength,
    required this.compact,
    this.subtitle,
  });

  final String title;
  final double stringLength;
  final bool compact;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.maybeLocaleOf(context);
    Widget string() => Container(
      width: 3,
      height: stringLength,
      color: PlatformPaints.resolve(MosiColorTheme.of(context), MosiColors.ink),
    );
    // 간판은 정해진 크기의 그림이라 기기 글자 크기를 따르지 않습니다.
    // 따르면 머리줄 높이를 넘어 간판 아래가 잘립니다.
    return MediaQuery.withNoTextScaling(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              string(),
              SizedBox(width: compact ? 90 : 120),
              string(),
            ],
          ),
          Container(
            padding: EdgeInsets.fromLTRB(
              compact ? 24 : 34,
              compact ? 6 : 10,
              compact ? 24 : 34,
              compact ? 8 : 12,
            ),
            decoration: BoxDecoration(
              color: PlatformPaints.resolve(
                MosiColorTheme.of(context),
                MosiColors.navy,
              ),
              border: Border.all(
                color: PlatformPaints.resolve(
                  MosiColorTheme.of(context),
                  MosiColors.ink,
                ),
                width: 3,
              ),
              borderRadius: BorderRadius.circular(6),
              boxShadow: [
                BoxShadow(
                  color: PlatformPaints.resolve(
                    MosiColorTheme.of(context),
                    MosiColors.ink,
                  ),
                  offset: PlatformUiEffects.shadow5x5,
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: MosiFonts.sans(
                    locale: locale,
                    size: compact ? 22 : 30,
                    weight: FontWeight.w700,
                    color: PlatformPaints.resolve(
                      MosiColorTheme.of(context),
                      MosiColors.cream,
                    ),
                    letterSpacing: 1,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle ?? 'NEW ARRIVALS · AUTUMN',
                  style: MosiFonts.grotesk(
                    locale: locale,
                    size: compact ? 9 : 11,
                    weight: FontWeight.w700,
                    color: PlatformPaints.resolve(
                      MosiColorTheme.of(context),
                      MosiColors.sun,
                    ),
                    letterSpacing: compact ? 3 : 5,
                    height: 1.2,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 뒷벽 책장: 칸 두 줄에 장식용 책등을 꽂고 아래에 나무 선반을 둡니다.
class _BackShelfPainter extends CustomPainter {
  final MosiColorTheme mosiTheme;

  const _BackShelfPainter({this.mosiTheme = MosiColorTheme.base});

  static const _wall = PlatformPaints.shelfWall;
  static const _wood = PlatformPaints.shelfWoodLight;
  static const _tones = [
    PlatformPaints.bookLavender,
    PlatformPaints.bookSand,
    PlatformPaints.bookGreen,
    PlatformPaints.bookPeach,
    PlatformPaints.bookNeutral,
    PlatformPaints.bookBlue,
    PlatformPaints.bookYellow,
    PlatformPaints.bookPink,
    PlatformPaints.bookCream,
  ];

  @override
  void paint(Canvas canvas, Size size) {
    // 시안 272px 기준 비율입니다.
    final k = size.height / 272;
    final ink = Paint()
      ..color = PlatformPaints.resolve(mosiTheme, MosiColors.ink);
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = PlatformPaints.resolve(mosiTheme, _wall),
    );
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, 3), ink);
    canvas.drawRect(Rect.fromLTWH(0, size.height - 3, size.width, 3), ink);

    final spineBorder = Paint()
      ..color = PlatformPaints.resolve(
        mosiTheme,
        MosiColors.ink,
      ).withValues(alpha: .45)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2 * k;
    for (final (row, seed) in [(0, 11), (1, 37)]) {
      final plankTop = (row == 0 ? 122 : 256) * k;
      var s = seed;
      var x = 12 * k;
      var i = 0;
      while (x < size.width) {
        s = (s * 9301 + 49297) % 233280;
        final w = (18 + (s / 233280 * 20).floor()) * k;
        final h = (74 + (((s * 7) % 233280) / 233280 * 36).floor()) * k;
        final rect = RRect.fromRectAndCorners(
          Rect.fromLTWH(x, plankTop - h, w, h),
          topLeft: Radius.circular(2 * k),
          topRight: Radius.circular(2 * k),
        );
        canvas.drawRRect(
          rect,
          Paint()
            ..color = PlatformPaints.resolve(
              mosiTheme,
              _tones[(i * 4 + seed) % 9],
            ),
        );
        canvas.drawRRect(rect.deflate(k), spineBorder);
        x += w + 3 * k;
        i++;
      }
      final plank = Rect.fromLTWH(0, plankTop, size.width, 12 * k);
      canvas.drawRect(
        plank,
        Paint()..color = PlatformPaints.resolve(mosiTheme, _wood),
      );
      canvas.drawRect(Rect.fromLTWH(0, plank.top, size.width, 3 * k), ink);
      if (row == 0) {
        canvas.drawRect(
          Rect.fromLTWH(0, plank.bottom - 3 * k, size.width, 3 * k),
          ink,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _BackShelfPainter oldDelegate) =>
      oldDelegate.mosiTheme != mosiTheme || (false);
}

class _DisplayTable extends StatelessWidget {
  const _DisplayTable({required this.scale});

  final double scale;

  @override
  Widget build(BuildContext context) {
    final border = BorderSide(
      color: PlatformPaints.resolve(MosiColorTheme.of(context), MosiColors.ink),
      width: 3 * scale,
    );
    return Column(
      children: [
        Container(
          height: 16 * scale,
          decoration: BoxDecoration(
            color: PlatformPaints.resolve(
              MosiColorTheme.of(context),
              PlatformPaints.shelfEdge,
            ),
            border: Border(top: border, bottom: border),
          ),
        ),
        Expanded(
          child: Container(
            color: PlatformPaints.resolve(
              MosiColorTheme.of(context),
              PlatformPaints.shelfWoodLight,
            ),
          ),
        ),
      ],
    );
  }
}

class _StoreBook extends StatelessWidget {
  const _StoreBook({
    super.key,
    required this.entry,
    required this.owned,
    required this.entranceIndex,
    required this.selected,
    required this.seasonal,
    required this.onTap,
  });

  final _StoreEntry entry;
  final bool owned;
  final int entranceIndex;
  final bool selected;
  final bool seasonal;
  final VoidCallback onTap;

  static const _coverSize = Size(180, 250);

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.maybeLocaleOf(context);
    final game = entry.game;
    final book = entry.copy;
    const radius = BorderRadius.only(
      topLeft: Radius.circular(2),
      bottomLeft: Radius.circular(2),
      topRight: Radius.circular(8),
      bottomRight: Radius.circular(8),
    );
    final cover = Container(
      width: _coverSize.width,
      height: _coverSize.height,
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: [
          // 책장 넘김면(흰 종이)과 그 테두리
          BoxShadow(
            color: PlatformPaints.resolve(
              MosiColorTheme.of(context),
              MosiColors.ink,
            ),
            offset: PlatformUiEffects.shadow5x4,
            spreadRadius: PlatformUiDimensions.shadowSpreadRadius1,
          ),
          BoxShadow(
            color: PlatformPaints.resolve(
              MosiColorTheme.of(context),
              PlatformPaints.storeHighlight,
            ),
            offset: PlatformUiEffects.shadow5x4,
            spreadRadius: -1,
          ),
        ],
      ),
      foregroundDecoration: BoxDecoration(
        borderRadius: radius,
        border: Border.all(
          color: PlatformPaints.resolve(
            MosiColorTheme.of(context),
            MosiColors.ink,
          ),
          width: 3,
        ),
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (entry.bundle != null)
              _BundleCover(entry: entry, locale: locale ?? const Locale('ko'))
            else if (game == null)
              const _ComingSoonCover()
            else
              FittedBox(
                fit: BoxFit.cover,
                child: MosiGameCover(
                  gameId: game.id,
                  width: 180,
                  shadow: 0,
                  fallbackName: game.name,
                  fallbackImageUrl: game.imageUrl,
                  displayName: game.localizedName(locale ?? const Locale('ko')),
                  englishName: game.englishName,
                ),
              ),
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              width: 12,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: PlatformPaints.resolve(
                    MosiColorTheme.of(context),
                    Colors.black,
                  ).withValues(alpha: book.spineShade),
                  border: Border(
                    right: BorderSide(
                      color: PlatformPaints.resolve(
                        MosiColorTheme.of(context),
                        MosiColors.ink,
                      ).withValues(alpha: .5),
                      width: 2,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );

    final bookBody = AnimatedScale(
      scale: selected ? 1.1 : 1,
      alignment: Alignment.bottomCenter,
      duration: MosiMotion.state,
      curve: MosiMotion.curve,
      child: AnimatedSlide(
        offset: Offset(0, selected ? -14 / 262 : 0),
        duration: MosiMotion.state,
        curve: MosiMotion.curve,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.topCenter,
          children: [
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedContainer(
                  duration: MosiMotion.state,
                  padding: const EdgeInsets.all(6),
                  margin: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: selected
                          ? PlatformPaints.resolve(
                              MosiColorTheme.of(context),
                              MosiColors.violet,
                            )
                          : Colors.transparent,
                      width: 4,
                    ),
                  ),
                  child: cover,
                ),
                if (!seasonal)
                  ClipPath(
                    clipper: _StandClipper(),
                    child: SizedBox(
                      width: 130,
                      height: 12,
                      child: ColoredBox(
                        color: PlatformPaints.resolve(
                          MosiColorTheme.of(context),
                          MosiColors.ink,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            if (owned) const Positioned(top: 0, right: 40, child: _Bookmark()),
          ],
        ),
      ),
    );

    return StoreEntrance(
      start: .15 + entranceIndex * .08,
      end: .7 + entranceIndex * .08,
      child: Semantics(
        button: true,
        selected: selected,
        label: entry.name(locale),
        onTap: onTap,
        excludeSemantics: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: SizedBox(
            width: 220,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                bookBody,
                const SizedBox(height: 18),
                _TapedNote(
                  note: entry.note(locale ?? const Locale('ko')),
                  sub: entry.sub(locale ?? const Locale('ko')),
                  tilt: book.tilt,
                  dashed: game == null && entry.bundle == null,
                  locale: locale,
                ),
                const SizedBox(height: 10),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BundleCover extends StatelessWidget {
  const _BundleCover({required this.entry, required this.locale});

  final _StoreEntry entry;
  final Locale locale;

  @override
  Widget build(BuildContext context) {
    final names = entry.bundleGames
        .map((game) => game.localizedName(locale))
        .toList(growable: false);
    return Container(
      color: PlatformPaints.resolve(
        MosiColorTheme.of(context),
        PlatformPaints.storeNavy,
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          CustomPaint(
            painter: _BundleCoverPainter(mosiTheme: MosiColorTheme.of(context)),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 24, 16, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  GameLocale.select(
                    ko: 'MOSIGAME  ·  묶음',
                    en: 'MOSIGAME  ·  BUNDLE',
                    zhHans: 'MOSIGAME  ·  套装',
                    zhHant: 'MOSIGAME  ·  套裝',
                  ),
                  style: MosiFonts.grotesk(
                    size: PlatformUiDimensions.text10,
                    weight: FontWeight.w700,
                    color: PlatformPaints.resolve(
                      MosiColorTheme.of(context),
                      PlatformPaints.shelfGold,
                    ),
                    letterSpacing: 1,
                  ),
                ),
                const Spacer(),
                for (final (index, name) in names.take(3).indexed)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      children: [
                        Container(
                          width: 18,
                          height: 3,
                          color: index == 0
                              ? PlatformPaints.resolve(
                                  MosiColorTheme.of(context),
                                  PlatformPaints.storeCoral,
                                )
                              : PlatformPaints.resolve(
                                  MosiColorTheme.of(context),
                                  PlatformPaints.shelfGold,
                                ),
                        ),
                        const SizedBox(width: 7),
                        Expanded(
                          child: Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: MosiFonts.sans(
                              size: PlatformUiDimensions.text13,
                              weight: FontWeight.w900,
                              color: PlatformPaints.resolve(
                                MosiColorTheme.of(context),
                                Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 8),
                Text(
                  entry.name(locale),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: MosiFonts.sans(
                    size: PlatformUiDimensions.text20,
                    weight: FontWeight.w900,
                    color: PlatformPaints.resolve(
                      MosiColorTheme.of(context),
                      PlatformPaints.shelfGold,
                    ),
                    height: 1.05,
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            right: 11,
            top: 11,
            child: Container(
              width: 28,
              height: 28,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: PlatformPaints.resolve(
                  MosiColorTheme.of(context),
                  PlatformPaints.shelfGold,
                ),
                shape: BoxShape.circle,
                border: Border.all(
                  color: PlatformPaints.resolve(
                    MosiColorTheme.of(context),
                    MosiColors.ink,
                  ),
                  width: 2,
                ),
              ),
              child: Text(
                '${names.length}',
                style: MosiFonts.grotesk(
                  size: PlatformUiDimensions.text12,
                  weight: FontWeight.w900,
                  color: PlatformPaints.resolve(
                    MosiColorTheme.of(context),
                    PlatformPaints.storeNavy,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BundleCoverPainter extends CustomPainter {
  final MosiColorTheme mosiTheme;
  const _BundleCoverPainter({this.mosiTheme = MosiColorTheme.base});

  @override
  void paint(Canvas canvas, Size size) {
    final gold = Paint()
      ..color = PlatformPaints.resolve(
        mosiTheme,
        PlatformPaints.shelfGoldAlpha55,
      )
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    for (var i = 0; i < 4; i++) {
      final rect = Rect.fromLTWH(
        -30 + i * 18,
        8 + i * 18,
        size.width - 20,
        size.height - 30,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(80)),
        gold,
      );
    }
    final flower = Paint()
      ..color = PlatformPaints.resolve(
        mosiTheme,
        PlatformPaints.storeCoralAlpha77,
      )
      ..style = PaintingStyle.fill;
    for (final point in [
      Offset(size.width - 22, size.height * .36),
      Offset(size.width * .28, 28),
    ]) {
      for (var petal = 0; petal < 5; petal++) {
        final angle = petal * math.pi * 2 / 5;
        canvas.drawCircle(
          point + Offset(math.cos(angle) * 9, math.sin(angle) * 9),
          5,
          flower,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) =>
      (oldDelegate as _BundleCoverPainter).mosiTheme != mosiTheme || (false);
}

class _StandClipper extends CustomClipper<Path> {
  const _StandClipper();

  @override
  Path getClip(Size size) => Path()
    ..moveTo(size.width * .08, 0)
    ..lineTo(size.width * .92, 0)
    ..lineTo(size.width, size.height)
    ..lineTo(0, size.height)
    ..close();

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

/// 소장 중인 게임 표지에 꽂힌 빨간 책갈피입니다.
class _Bookmark extends StatelessWidget {
  const _Bookmark({this.width = 16, this.height = 58});

  final double width;
  final double height;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size(width, height),
    painter: _BookmarkPainter(mosiTheme: MosiColorTheme.of(context)),
  );
}

class _BookmarkPainter extends CustomPainter {
  final MosiColorTheme mosiTheme;

  const _BookmarkPainter({this.mosiTheme = MosiColorTheme.base});

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width, size.height)
      ..lineTo(size.width / 2, size.height * .8)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(
      path,
      Paint()..color = PlatformPaints.resolve(mosiTheme, MosiColors.red),
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = PlatformPaints.resolve(mosiTheme, MosiColors.ink)
        ..style = PaintingStyle.stroke
        ..strokeWidth = size.width > 12 ? 2 : 1.5,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) =>
      (oldDelegate as _BookmarkPainter).mosiTheme != mosiTheme || (false);
}

/// 아직 공개되지 않은 게임 자리의 크라프트 상자 표지입니다.
class _ComingSoonCover extends StatelessWidget {
  const _ComingSoonCover();

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.maybeLocaleOf(context);
    final tape = PlatformPaints.resolve(
      MosiColorTheme.of(context),
      PlatformPaints.shelfWood,
    );
    return ColoredBox(
      color: PlatformPaints.resolve(
        MosiColorTheme.of(context),
        PlatformPaints.shelfWoodHighlight,
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned(
            left: 94,
            top: 0,
            bottom: 0,
            width: 3,
            child: ColoredBox(color: tape),
          ),
          Positioned(
            left: 0,
            right: 0,
            top: 118,
            height: 3,
            child: ColoredBox(color: tape),
          ),
          Positioned(
            left: 60,
            top: 84,
            child: Container(
              width: 72,
              height: 72,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: PlatformPaints.resolve(
                  MosiColorTheme.of(context),
                  MosiColors.cream,
                ),
                shape: BoxShape.circle,
                border: Border.all(
                  color: PlatformPaints.resolve(
                    MosiColorTheme.of(context),
                    MosiColors.ink,
                  ),
                  width: 2.5,
                ),
              ),
              child: Text(
                '입고\n예정'.localized,
                textAlign: TextAlign.center,
                style: MosiFonts.sans(
                  locale: locale,
                  size: PlatformUiDimensions.text15,
                  weight: FontWeight.w700,
                  color: PlatformPaints.resolve(
                    MosiColorTheme.of(context),
                    MosiColors.ink,
                  ),
                  height: 1.2,
                ),
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 14,
            child: Text(
              'NEXT TITLE',
              textAlign: TextAlign.center,
              style: MosiFonts.grotesk(
                locale: locale,
                size: PlatformUiDimensions.text9,
                weight: FontWeight.w700,
                color: PlatformPaints.resolve(
                  MosiColorTheme.of(context),
                  PlatformPaints.shelfWoodDeep,
                ),
                letterSpacing: 3,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 책 아래 테이프로 붙인 점원 추천 쪽지입니다.
class _TapedNote extends StatelessWidget {
  const _TapedNote({
    required this.note,
    required this.sub,
    required this.tilt,
    required this.dashed,
    required this.locale,
  });

  final String note;
  final String sub;
  final double tilt;
  final bool dashed;
  final Locale? locale;

  @override
  Widget build(BuildContext context) {
    final body = Container(
      width: 170,
      padding: const EdgeInsets.fromLTRB(10, 7, 10, 7),
      decoration: BoxDecoration(
        color: PlatformPaints.resolve(
          MosiColorTheme.of(context),
          MosiColors.white,
        ),
        border: dashed
            ? null
            : Border.all(
                color: PlatformPaints.resolve(
                  MosiColorTheme.of(context),
                  MosiColors.ink,
                ),
                width: 2,
              ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // 시안의 손글씨(Nanum Pen Script)는 번들하지 않아 굵은 본문체로 대신합니다.
          // 글꼴·언어에 따라 쪽지보다 길어지면 자르지 않고 살짝 줄입니다.
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              note,
              maxLines: 1,
              style: MosiFonts.sans(
                locale: locale,
                size: PlatformUiDimensions.text15,
                weight: FontWeight.w700,
                color: PlatformPaints.resolve(
                  MosiColorTheme.of(context),
                  MosiColors.ink,
                ),
                height: 1.25,
              ),
            ),
          ),
          Text(
            sub,
            style: MosiFonts.sans(
              locale: locale,
              size: PlatformUiDimensions.text11,
              color: PlatformPaints.resolve(
                MosiColorTheme.of(context),
                MosiColors.muted,
              ),
              height: 1.3,
            ),
          ),
        ],
      ),
    );
    return Transform.rotate(
      angle: tilt * math.pi / 180,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.topCenter,
        children: [
          if (dashed)
            MosiDashedBorder(
              color: PlatformPaints.resolve(
                MosiColorTheme.of(context),
                MosiColors.ink,
              ),
              radius: 0,
              child: body,
            )
          else
            body,
          Positioned(
            top: -9,
            child: Container(
              width: 44,
              height: 14,
              color: PlatformPaints.resolve(
                MosiColorTheme.of(context),
                MosiColors.sun,
              ).withValues(alpha: .85),
            ),
          ),
        ],
      ),
    );
  }
}

class _CounterCard extends StatelessWidget {
  const _CounterCard({
    required this.name,
    required this.status,
    required this.meta,
    required this.description,
    required this.hint,
    required this.compact,
    required this.buttonLabel,
    required this.onPressed,
    required this.locale,
    this.showDetails = true,
    this.onDetails,
  });

  final String name;
  final String status;
  final String meta;
  final String description;
  final bool hint;
  final bool compact;
  final String buttonLabel;
  final VoidCallback? onPressed;
  final Locale? locale;

  /// 게임 상세 버튼을 둘지입니다.
  final bool showDetails;
  final VoidCallback? onDetails;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(compact ? 18 : 30, 0, compact ? 16 : 26, 0),
      decoration: BoxDecoration(
        color: PlatformPaints.resolve(
          MosiColorTheme.of(context),
          MosiColors.white,
        ),
        border: Border.all(
          color: PlatformPaints.resolve(
            MosiColorTheme.of(context),
            MosiColors.ink,
          ),
          width: 3,
        ),
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: PlatformPaints.resolve(
              MosiColorTheme.of(context),
              PlatformPaints.storeBrandDeep,
            ),
            offset: PlatformUiEffects.shadow8x8,
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            // 고른 책이 바뀌면 이전 설명은 위로 빠지고 새 설명이 아래에서
            // 올라옵니다(로비 연출 11번).
            child: AnimatedSwitcher(
              duration: MosiMotion.of(context, MosiMotion.fade),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              layoutBuilder: (current, previous) => Stack(
                alignment: Alignment.centerLeft,
                children: [...previous, ?current],
              ),
              transitionBuilder: (child, animation) {
                final entering = child.key == ValueKey(name);
                return FadeTransition(
                  opacity: animation,
                  child: SlideTransition(
                    position: Tween<Offset>(
                      begin: Offset(0, entering ? 0.35 : -0.35),
                      end: Offset.zero,
                    ).animate(animation),
                    child: child,
                  ),
                );
              },
              // 계산대 높이는 정해져 있어, 설명이 길거나 기기 글자가 크면
              // 자르지 않고 내용 전체를 살짝 줄입니다.
              child: MosiFitHeight(
                key: ValueKey(name),
                alignment: Alignment.centerLeft,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 이름·꼬리표·설명 줄은 넘치면 다음 줄로 넘어갑니다(말줄임 없음).
                    Wrap(
                      spacing: 12,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          name,
                          style: MosiFonts.sans(
                            locale: locale,
                            size: compact ? 22 : 30,
                            weight: FontWeight.w700,
                            color: PlatformPaints.resolve(
                              MosiColorTheme.of(context),
                              MosiColors.navy,
                            ),
                            height: 1.2,
                          ),
                        ),
                        _StatusTag(label: status, locale: locale),
                        if (!compact)
                          Text(
                            meta,
                            style: MosiFonts.sans(
                              locale: locale,
                              size: PlatformUiDimensions.text13,
                              color: PlatformPaints.resolve(
                                MosiColorTheme.of(context),
                                MosiColors.muted,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    MosiBalancedText(
                      description,
                      maxLines: 3,
                      style: MosiFonts.sans(
                        locale: locale,
                        size: compact ? 13 : 15,
                        color: PlatformPaints.resolve(
                          MosiColorTheme.of(context),
                          PlatformPaints.mutedStrong,
                        ),
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          SizedBox(width: compact ? 14 : 28),
          if (hint) ...[
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  context.l10n.chooseFrame,
                  style: MosiFonts.sans(
                    locale: locale,
                    size: PlatformUiDimensions.text14,
                    weight: FontWeight.w700,
                    color: PlatformPaints.resolve(
                      MosiColorTheme.of(context),
                      MosiColors.violet,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const _Bookmark(width: 10, height: 16),
                    const SizedBox(width: 8),
                    Text(
                      context.l10n.ownedDot,
                      style: MosiFonts.sans(
                        locale: locale,
                        size: PlatformUiDimensions.text13,
                        color: PlatformPaints.resolve(
                          MosiColorTheme.of(context),
                          MosiColors.muted,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(width: 28),
          ],
          if (showDetails) ...[
            MosiButton(
              label: context.l10n.details,
              background: PlatformPaints.resolve(
                MosiColorTheme.of(context),
                MosiColors.white,
              ),
              height: compact ? 54 : 62,
              radius: PlatformUiDimensions.buttonRadius10,
              shadowOffset: PlatformUiDimensions.buttonShadowOffset5,
              fontSize: compact ? 15 : 18,
              padding: EdgeInsets.symmetric(horizontal: compact ? 14 : 22),
              onPressed: onDetails,
            ),
            SizedBox(width: compact ? 10 : 14),
          ],
          // 번역 문구가 길면 버튼이 글자에 맞춰 넓어지고, 설명 칸이 줄어듭니다.
          ConstrainedBox(
            constraints: BoxConstraints(minWidth: compact ? 160 : 236),
            child: IntrinsicWidth(
              child: MosiButton(
                label: buttonLabel,
                background: PlatformPaints.resolve(
                  MosiColorTheme.of(context),
                  MosiColors.white,
                ),
                height: compact ? 54 : 62,
                radius: PlatformUiDimensions.buttonRadius10,
                shadowOffset: PlatformUiDimensions.buttonShadowOffset5,
                fontSize: compact ? 16 : 20,
                expand: true,
                onPressed: onPressed,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusTag extends StatelessWidget {
  const _StatusTag({required this.label, required this.locale});

  final String label;
  final Locale? locale;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 28,
      padding: const EdgeInsets.fromLTRB(10, 0, 12, 0),
      decoration: BoxDecoration(
        color: PlatformPaints.resolve(
          MosiColorTheme.of(context),
          MosiColors.sun,
        ),
        border: Border.all(
          color: PlatformPaints.resolve(
            MosiColorTheme.of(context),
            MosiColors.ink,
          ),
          width: 2,
        ),
        borderRadius: const BorderRadius.horizontal(
          left: Radius.circular(4),
          right: Radius.circular(14),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 9,
            height: 9,
            decoration: BoxDecoration(
              color: PlatformPaints.resolve(
                MosiColorTheme.of(context),
                MosiColors.white,
              ),
              shape: BoxShape.circle,
              border: Border.all(
                color: PlatformPaints.resolve(
                  MosiColorTheme.of(context),
                  MosiColors.ink,
                ),
                width: 2,
              ),
            ),
          ),
          const SizedBox(width: 7),
          Text(
            label,
            style: MosiFonts.sans(
              locale: locale,
              size: PlatformUiDimensions.text14,
              weight: FontWeight.w700,
              color: PlatformPaints.resolve(
                MosiColorTheme.of(context),
                MosiColors.ink,
              ),
              height: 1,
            ),
          ),
        ],
      ),
    );
  }
}

//=======================마피아 예고편 상세==============================
class TabletStoreMafiaDetail extends StatefulWidget {
  const TabletStoreMafiaDetail({super.key, this.game});
  final GameInfo? game;

  @override
  State<TabletStoreMafiaDetail> createState() => _TabletStoreMafiaDetailState();
}

class _TabletStoreMafiaDetailState extends State<TabletStoreMafiaDetail>
    with TickerProviderStateMixin {
  static const _bg = PlatformPaints.storeInk;
  static const _red = PlatformPaints.storeDanger;

  late final AnimationController _trailer = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 12),
  )..repeat();
  late final AnimationController _loop = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 12),
  )..repeat();

  @override
  void dispose() {
    _trailer.dispose();
    _loop.dispose();
    super.dispose();
  }

  String _face(int index) => roomCharacters[index % roomCharacters.length].id;

  @override
  Widget build(BuildContext context) {
    return _DesignCanvas(
      color: _storeTheme(
        PlatformPaints.resolve(MosiColorTheme.of(context), _bg),
        mosiTheme: MosiColorTheme.of(context),
      ),
      child: ColoredBox(
        color: _storeTheme(
          PlatformPaints.resolve(MosiColorTheme.of(context), _bg),
          mosiTheme: MosiColorTheme.of(context),
        ),
        child: Stack(
          children: [
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              height: 600,
              child: Image.asset(
                'assets/images/backgrounds/store_mafia_trailer.webp',
                fit: BoxFit.cover,
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              height: 600,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      PlatformPaints.resolve(
                        MosiColorTheme.of(context),
                        PlatformPaints.storeInkAlphaEB,
                      ),
                      PlatformPaints.resolve(
                        MosiColorTheme.of(context),
                        PlatformPaints.storeInkAlpha8C,
                      ),
                      PlatformPaints.resolve(
                        MosiColorTheme.of(context),
                        PlatformPaints.storeInkAlpha33,
                      ),
                    ],
                    stops: [0, 0.45, 1],
                  ),
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              height: 72,
              child: ColoredBox(
                color: PlatformPaints.resolve(
                  MosiColorTheme.of(context),
                  Colors.black,
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  child: Row(
                    children: [
                      _LetterboxButton(
                        label: '‹ ${context.l10n.gameStore}',
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                      const Spacer(),
                      Text(
                        GameLocale.select(
                          ko: 'NOW SHOWING · 예고편',
                          en: 'NOW SHOWING · TRAILER',
                          zhHans: '正在播放 · 预告片',
                          zhHant: '正在播放 · 預告片',
                        ),
                        style: TextStyle(
                          fontFamily: 'BebasNeue',
                          fontSize: PlatformUiDimensions.text22,
                          letterSpacing: 6,
                          color: PlatformPaints.resolve(
                            MosiColorTheme.of(context),
                            PlatformPaints.storePaper,
                          ),
                        ),
                      ),
                      const Spacer(),
                      _LetterboxButton(
                        label: context.l10n.restorePurchases,
                        onPressed: () =>
                            _notReady(context, context.l10n.restoreSoon),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              left: 56,
              top: 104,
              width: 384,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'MAFIA',
                    style: TextStyle(
                      fontFamily: 'BebasNeue',
                      fontSize: PlatformUiDimensions.text20,
                      letterSpacing: 8,
                      color: PlatformPaints.resolve(
                        MosiColorTheme.of(context),
                        _red,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    '마피아'.localized,
                    style: MosiFonts.sans(
                      locale: Localizations.maybeLocaleOf(context),
                      size: PlatformUiDimensions.text70,
                      weight: FontWeight.w700,
                      color: PlatformPaints.resolve(
                        MosiColorTheme.of(context),
                        MosiColors.white,
                      ),
                      letterSpacing: -3,
                      height: 1,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    '오늘 밤, 이 테이블 누군가는\n거짓말을 하고 있다.'.localized,
                    style: MosiFonts.sans(
                      locale: Localizations.maybeLocaleOf(context),
                      size: PlatformUiDimensions.text19,
                      weight: FontWeight.w600,
                      color: PlatformPaints.resolve(
                        MosiColorTheme.of(context),
                        PlatformPaints.storePaper,
                      ),
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    '밤에는 휴대폰으로 몰래 능력을 쓰고, 낮에는 토론한 뒤 비밀 투표로 한 명을 골라요. 사회는 태블릿이 봐요.'
                        .localized,
                    style: MosiFonts.sans(
                      locale: Localizations.maybeLocaleOf(context),
                      size: PlatformUiDimensions.text14,
                      color: PlatformPaints.resolve(
                        MosiColorTheme.of(context),
                        PlatformPaints.storeSoft,
                      ),
                      height: 1.65,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final tag in const ['4–8명', '역할 43종', '태블릿 사회자'])
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 11,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(
                              color: PlatformPaints.resolve(
                                MosiColorTheme.of(context),
                                PlatformPaints.whiteAlpha99,
                              ),
                              width: 1.5,
                            ),
                          ),
                          child: Text(
                            tag.localized,
                            style: MosiFonts.sans(
                              locale: Localizations.maybeLocaleOf(context),
                              size: PlatformUiDimensions.text13,
                              weight: FontWeight.w600,
                              color: PlatformPaints.resolve(
                                MosiColorTheme.of(context),
                                MosiColors.white,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            Positioned(
              left: 56,
              top: 470,
              width: 384,
              height: 84,
              child: _BgmCard(
                playing: false,
                animation: _loop,
                onToggle: () =>
                    _notReady(context, '예고편 음악은 준비 중이에요.'.localized),
              ),
            ),
            Positioned(
              left: 480,
              top: 104,
              width: 660,
              height: 440,
              child: Container(
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: PlatformPaints.resolve(
                    MosiColorTheme.of(context),
                    _bg,
                  ),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: PlatformPaints.resolve(
                      MosiColorTheme.of(context),
                      MosiColors.ink,
                    ),
                    width: 3,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: PlatformPaints.resolve(
                        MosiColorTheme.of(context),
                        PlatformPaints.blackAlpha99,
                      ),
                      blurRadius: PlatformUiDimensions.shadowBlurRadius60,
                      offset: PlatformUiEffects.shadow0x30,
                    ),
                  ],
                ),
                child: AnimatedBuilder(
                  animation: _trailer,
                  builder: (context, _) =>
                      _Trailer(pct: _trailer.value * 100, face: _face),
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: 250,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 40,
                  vertical: 26,
                ),
                decoration: BoxDecoration(
                  color: PlatformPaints.resolve(
                    MosiColorTheme.of(context),
                    MosiColors.white,
                  ),
                  borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
                  border: Border(
                    top: BorderSide(
                      color: PlatformPaints.resolve(
                        MosiColorTheme.of(context),
                        MosiColors.ink,
                      ),
                      width: 3,
                    ),
                  ),
                ),
                child: Row(
                  children: [
                    SizedBox(
                      width: 320,
                      child: Row(
                        children: [
                          const MosiGameCover(
                            gameId: 'mafia',
                            width: 120,
                            shadow: 6,
                          ),
                          const SizedBox(width: 18),
                          Expanded(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Text(
                                      '마피아'.localized,
                                      style: MosiFonts.sans(
                                        locale: Localizations.maybeLocaleOf(
                                          context,
                                        ),
                                        size: PlatformUiDimensions.text26,
                                        weight: FontWeight.w700,
                                        color: PlatformPaints.resolve(
                                          MosiColorTheme.of(context),
                                          MosiColors.navy,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    MosiPill(
                                      label: 'NEW',
                                      color: PlatformPaints.resolve(
                                        MosiColorTheme.of(context),
                                        MosiColors.white,
                                      ),
                                      background: PlatformPaints.resolve(
                                        MosiColorTheme.of(context),
                                        MosiColors.red,
                                      ),
                                      borderColor: PlatformPaints.resolve(
                                        MosiColorTheme.of(context),
                                        MosiColors.ink,
                                      ),
                                      fontSize: PlatformUiDimensions.text11,
                                      padding: EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 2,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  '밤에는 마피아가, 낮에는 시민이 움직여요. 태블릿이 사회자가 돼요.'
                                      .localized,
                                  style: MosiFonts.sans(
                                    locale: Localizations.maybeLocaleOf(
                                      context,
                                    ),
                                    size: PlatformUiDimensions.text13,
                                    color: PlatformPaints.resolve(
                                      MosiColorTheme.of(context),
                                      MosiColors.muted,
                                    ),
                                    height: 1.55,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 30),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 26),
                        decoration: BoxDecoration(
                          border: Border.symmetric(
                            vertical: BorderSide(
                              color: PlatformPaints.resolve(
                                MosiColorTheme.of(context),
                                PlatformPaints.divider,
                              ),
                              width: 2,
                            ),
                          ),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '구성품 · 역할 카드 43종'.localized,
                              style: MosiFonts.sans(
                                locale: Localizations.maybeLocaleOf(context),
                                size: PlatformUiDimensions.text14,
                                weight: FontWeight.w700,
                                color: PlatformPaints.resolve(
                                  MosiColorTheme.of(context),
                                  MosiColors.navy,
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                for (final (role, color) in [
                                  (
                                    '시민',
                                    PlatformPaints.resolve(
                                      MosiColorTheme.of(context),
                                      MosiColors.sky,
                                    ),
                                  ),
                                  (
                                    '경찰',
                                    PlatformPaints.resolve(
                                      MosiColorTheme.of(context),
                                      MosiColors.sky,
                                    ),
                                  ),
                                  (
                                    '의사',
                                    PlatformPaints.resolve(
                                      MosiColorTheme.of(context),
                                      MosiColors.sky,
                                    ),
                                  ),
                                  (
                                    '마피아',
                                    PlatformPaints.resolve(
                                      MosiColorTheme.of(context),
                                      PlatformPaints.saleRed,
                                    ),
                                  ),
                                  (
                                    '스파이',
                                    PlatformPaints.resolve(
                                      MosiColorTheme.of(context),
                                      PlatformPaints.saleRed,
                                    ),
                                  ),
                                  (
                                    '광대',
                                    PlatformPaints.resolve(
                                      MosiColorTheme.of(context),
                                      MosiColors.sun,
                                    ),
                                  ),
                                ]) ...[
                                  _RoleChip(name: role.localized, color: color),
                                  const SizedBox(width: 8),
                                ],
                                Text(
                                  '+37',
                                  style: MosiFonts.grotesk(
                                    locale: Localizations.maybeLocaleOf(
                                      context,
                                    ),
                                    size: PlatformUiDimensions.text16,
                                    color: PlatformPaints.resolve(
                                      MosiColorTheme.of(context),
                                      PlatformPaints.muted,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Text(
                              '시민 19 · 마피아 15 · 중립 9 · 비밀 투표 · 밤낮 진행'.localized,
                              style: MosiFonts.sans(
                                locale: Localizations.maybeLocaleOf(context),
                                size: PlatformUiDimensions.text12,
                                color: PlatformPaints.resolve(
                                  MosiColorTheme.of(context),
                                  MosiColors.muted,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 30),
                    SizedBox(
                      width: 250,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            widget.game?.isOwned == true
                                ? context.l10n.owned
                                : widget.game?.isFree == true
                                ? context.l10n.free
                                : context.l10n.purchaseSoon,
                            style: MosiFonts.grotesk(
                              locale: Localizations.maybeLocaleOf(context),
                              size: PlatformUiDimensions.text30,
                              color: PlatformPaints.resolve(
                                MosiColorTheme.of(context),
                                MosiColors.navy,
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          MosiButton(
                            label: widget.game?.isAccessible == true
                                ? context.l10n.playFromShelf
                                : context.l10n.purchaseSoon,
                            background: PlatformPaints.resolve(
                              MosiColorTheme.of(context),
                              MosiColors.red,
                            ),
                            foreground: PlatformPaints.resolve(
                              MosiColorTheme.of(context),
                              MosiColors.white,
                            ),
                            height: PlatformUiDimensions.buttonHeight60,
                            fontSize: PlatformUiDimensions.buttonFontSize18,
                            radius: PlatformUiDimensions.buttonRadius12,
                            shadowOffset:
                                PlatformUiDimensions.buttonShadowOffset5,
                            expand: true,
                            onPressed: () => widget.game?.isAccessible == true
                                ? Navigator.of(context).pop('mafia')
                                : _notReady(context),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            '구매·복원 기능은 준비 중이에요'.localized,
                            style: MosiFonts.sans(
                              locale: Localizations.maybeLocaleOf(context),
                              size: PlatformUiDimensions.text11,
                              color: PlatformPaints.resolve(
                                MosiColorTheme.of(context),
                                PlatformPaints.muted,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LetterboxButton extends StatelessWidget {
  const _LetterboxButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return MosiButton(
      label: label,
      onPressed: onPressed,
      variant: MosiButtonVariant.outline,
      foreground: PlatformPaints.resolve(
        MosiColorTheme.of(context),
        MosiColors.white,
      ),
      height: PlatformUiDimensions.buttonHeight42,
      fontSize: PlatformUiDimensions.buttonFontSize15,
      padding: const EdgeInsets.symmetric(horizontal: 16),
    );
  }
}

class _RoleChip extends StatelessWidget {
  const _RoleChip({required this.name, required this.color});

  final String name;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 52,
      height: 70,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: PlatformPaints.resolve(
          MosiColorTheme.of(context),
          MosiColors.white,
        ),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: PlatformPaints.resolve(
            MosiColorTheme.of(context),
            MosiColors.ink,
          ),
          width: 2.5,
        ),
      ),
      child: Column(
        children: [
          Container(height: 22, color: color),
          const Spacer(),
          Text(
            name,
            style: MosiFonts.sans(
              locale: Localizations.maybeLocaleOf(context),
              size: PlatformUiDimensions.text10,
              weight: FontWeight.w700,
              color: PlatformPaints.resolve(
                MosiColorTheme.of(context),
                MosiColors.ink,
              ),
            ),
          ),
          const SizedBox(height: 6),
        ],
      ),
    );
  }
}

class _BgmCard extends StatelessWidget {
  const _BgmCard({
    required this.playing,
    required this.animation,
    required this.onToggle,
  });

  final bool playing;
  final Animation<double> animation;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: PlatformPaints.resolve(
          MosiColorTheme.of(context),
          PlatformPaints.storeInkAlphaC7,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: PlatformPaints.resolve(
            MosiColorTheme.of(context),
            PlatformPaints.whiteAlpha38,
          ),
          width: 1.5,
        ),
      ),
      child: AnimatedBuilder(
        animation: animation,
        builder: (context, _) {
          final seconds = animation.value * 12;
          return Row(
            children: [
              Transform.rotate(
                angle: playing ? seconds / 4 * 2 * math.pi : 0,
                child: Container(
                  width: 54,
                  height: 54,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: PlatformPaints.resolve(
                        MosiColorTheme.of(context),
                        Colors.black,
                      ),
                      width: 2,
                    ),
                    gradient: RadialGradient(
                      colors: [
                        PlatformPaints.resolve(
                          MosiColorTheme.of(context),
                          PlatformPaints.ink,
                        ),
                        PlatformPaints.resolve(
                          MosiColorTheme.of(context),
                          PlatformPaints.storePanel,
                        ),
                        PlatformPaints.resolve(
                          MosiColorTheme.of(context),
                          PlatformPaints.ink,
                        ),
                        PlatformPaints.resolve(
                          MosiColorTheme.of(context),
                          PlatformPaints.storePanel,
                        ),
                        PlatformPaints.resolve(
                          MosiColorTheme.of(context),
                          PlatformPaints.ink,
                        ),
                      ],
                    ),
                  ),
                  alignment: Alignment.center,
                  child: Container(
                    width: 18,
                    height: 18,
                    decoration: BoxDecoration(
                      color: PlatformPaints.resolve(
                        MosiColorTheme.of(context),
                        PlatformPaints.storeDanger,
                      ),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: PlatformPaints.resolve(
                          MosiColorTheme.of(context),
                          MosiColors.ink,
                        ),
                        width: 2,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          (playing ? '배경 음악 · 재생 중' : '배경 음악 · 준비 중').localized,
                          style: MosiFonts.sans(
                            locale: Localizations.maybeLocaleOf(context),
                            size: PlatformUiDimensions.text11,
                            weight: FontWeight.w700,
                            color: playing
                                ? PlatformPaints.resolve(
                                    MosiColorTheme.of(context),
                                    MosiColors.lime,
                                  )
                                : PlatformPaints.resolve(
                                    MosiColorTheme.of(context),
                                    PlatformPaints.storeMuted,
                                  ),
                            letterSpacing: 1,
                          ),
                        ),
                        const SizedBox(width: 8),
                        SizedBox(
                          height: 12,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              for (final delay in const [
                                0.0,
                                0.2,
                                0.4,
                                0.1,
                                0.3,
                              ])
                                Padding(
                                  padding: const EdgeInsets.only(right: 2),
                                  child: Container(
                                    width: 3,
                                    height:
                                        12 *
                                        (playing
                                            ? 0.3 +
                                                  0.7 *
                                                      math
                                                          .sin(
                                                            ((seconds + delay) %
                                                                    1) *
                                                                math.pi,
                                                          )
                                                          .abs()
                                            : 0.3),
                                    decoration: BoxDecoration(
                                      color: PlatformPaints.resolve(
                                        MosiColorTheme.of(context),
                                        MosiColors.lime,
                                      ),
                                      borderRadius: BorderRadius.circular(2),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '밤의 골목 · 마피아 테마'.localized,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: MosiFonts.sans(
                        locale: Localizations.maybeLocaleOf(context),
                        size: PlatformUiDimensions.text15,
                        weight: FontWeight.w700,
                        color: PlatformPaints.resolve(
                          MosiColorTheme.of(context),
                          MosiColors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Semantics(
                button: true,
                toggled: playing,
                label: playing
                    ? GameLocale.select(
                        ko: '배경 음악 멈추기',
                        en: 'Pause background music',
                        zhHans: '暂停背景音乐',
                        zhHant: '暫停背景音樂',
                      )
                    : GameLocale.select(
                        ko: '배경 음악 켜기',
                        en: 'Play background music',
                        zhHans: '播放背景音乐',
                        zhHant: '播放背景音樂',
                      ),
                excludeSemantics: true,
                child: GestureDetector(
                  onTap: onToggle,
                  child: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: PlatformPaints.resolve(
                        MosiColorTheme.of(context),
                        MosiColors.white,
                      ),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: PlatformPaints.resolve(
                          MosiColorTheme.of(context),
                          MosiColors.ink,
                        ),
                        width: 2,
                      ),
                    ),
                    child: Icon(
                      playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                      color: PlatformPaints.resolve(
                        MosiColorTheme.of(context),
                        PlatformPaints.storeInk,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// 12초 예고편: 장면 네 개가 차례로 바뀝니다.
class _Trailer extends StatelessWidget {
  const _Trailer({required this.pct, required this.face});

  final double pct;
  final String Function(int index) face;

  double _kf(List<(double, double)> stops) {
    if (pct <= stops.first.$1) return stops.first.$2;
    for (var i = 1; i < stops.length; i++) {
      if (pct <= stops[i].$1) {
        final (p0, v0) = stops[i - 1];
        final (p1, v1) = stops[i];
        if (p1 == p0) return v1;
        return v0 + (v1 - v0) * Curves.ease.transform((pct - p0) / (p1 - p0));
      }
    }
    return stops.last.$2;
  }

  Widget _scene(double opacity, double scale, Widget child) => Positioned.fill(
    child: IgnorePointer(
      child: Opacity(
        opacity: opacity.clamp(0.0, 1.0),
        child: Transform.scale(scale: scale, child: child),
      ),
    ),
  );

  Widget _caption(BuildContext context, String text, {bool dark = false}) =>
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: dark
              ? PlatformPaints.resolve(
                  MosiColorTheme.of(context),
                  PlatformPaints.blackAlphaBF,
                )
              : PlatformPaints.resolve(
                  MosiColorTheme.of(context),
                  PlatformPaints.blackAlphaB3,
                ),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Text(
          text,
          style: MosiFonts.sans(
            locale: Localizations.maybeLocaleOf(context),
            size: PlatformUiDimensions.text17,
            weight: FontWeight.w600,
            color: PlatformPaints.resolve(
              MosiColorTheme.of(context),
              MosiColors.white,
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final f1o = _kf([(22, 1), (25, 0), (97, 0), (100, 1)]);
    final f1s = _kf([(22, 1), (25, 1.04), (97, 1.04), (100, 1)]);
    final f2o = _kf([(22, 0), (25, 1), (47, 1), (50, 0)]);
    final f2s = _kf([(22, 0.97), (25, 1), (47, 1), (50, 1.04)]);
    final f3o = _kf([(47, 0), (50, 1), (72, 1), (75, 0)]);
    final f3s = _kf([(47, 0.97), (50, 1), (72, 1), (75, 1.04)]);
    final f4o = _kf([(72, 0), (75, 1), (97, 1), (100, 0)]);
    final f4s = _kf([(72, 0.97), (75, 1)]);
    final aimPct = (pct * 12 / 3) % 1 * 100;
    final aimY = aimPct <= 30
        ? 0.0
        : aimPct >= 45
        ? 40.0
        : 40 * (aimPct - 30) / 15;
    final eyeOn = !(aimPct > 90 && aimPct < 98);

    return Stack(
      children: [
        _scene(
          f1o,
          f1s,
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: Alignment(0, -0.1),
                radius: 0.9,
                colors: [
                  PlatformPaints.resolve(
                    MosiColorTheme.of(context),
                    PlatformPaints.storePanelMuted,
                  ),
                  PlatformPaints.resolve(
                    MosiColorTheme.of(context),
                    PlatformPaints.storeInk,
                  ),
                ],
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 330,
                  height: 214,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: PlatformPaints.resolve(
                      MosiColorTheme.of(context),
                      MosiColors.ink,
                    ),
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: [
                      BoxShadow(
                        color: PlatformPaints.resolve(
                          MosiColorTheme.of(context),
                          PlatformPaints.storeGoldAlpha2E,
                        ),
                        blurRadius: PlatformUiDimensions.shadowBlurRadius60,
                      ),
                    ],
                  ),
                  child: Container(
                    decoration: BoxDecoration(
                      color: PlatformPaints.resolve(
                        MosiColorTheme.of(context),
                        PlatformPaints.storeRaised,
                      ),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const _Moon(size: 44),
                        const SizedBox(height: 8),
                        Text(
                          '밤이 되었습니다'.localized,
                          style: MosiFonts.sans(
                            locale: Localizations.maybeLocaleOf(context),
                            size: PlatformUiDimensions.text22,
                            weight: FontWeight.w700,
                            color: PlatformPaints.resolve(
                              MosiColorTheme.of(context),
                              MosiColors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                _caption(context, '"모두 고개를 숙여 주세요."'.localized),
              ],
            ),
          ),
        ),
        _scene(
          f2o,
          f2s,
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: Alignment(0, -0.1),
                radius: 0.9,
                colors: [
                  PlatformPaints.resolve(
                    MosiColorTheme.of(context),
                    PlatformPaints.storeDangerDeep,
                  ),
                  PlatformPaints.resolve(
                    MosiColorTheme.of(context),
                    PlatformPaints.storeInk,
                  ),
                ],
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 150,
                      height: 280,
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: PlatformPaints.resolve(
                          MosiColorTheme.of(context),
                          MosiColors.ink,
                        ),
                        borderRadius: BorderRadius.circular(26),
                      ),
                      child: Container(
                        padding: const EdgeInsets.only(top: 18),
                        decoration: BoxDecoration(
                          color: PlatformPaints.resolve(
                            MosiColorTheme.of(context),
                            PlatformPaints.storePanelBlue,
                          ),
                          borderRadius: BorderRadius.circular(19),
                        ),
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Column(
                              children: [
                                Text(
                                  '마피아 · 나만 보여요'.localized,
                                  style: MosiFonts.sans(
                                    locale: Localizations.maybeLocaleOf(
                                      context,
                                    ),
                                    size: PlatformUiDimensions.text11,
                                    weight: FontWeight.w700,
                                    color: PlatformPaints.resolve(
                                      MosiColorTheme.of(context),
                                      PlatformPaints.saleSoft,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  '누구를 고를까요?'.localized,
                                  style: MosiFonts.sans(
                                    locale: Localizations.maybeLocaleOf(
                                      context,
                                    ),
                                    size: PlatformUiDimensions.text13,
                                    weight: FontWeight.w700,
                                    color: PlatformPaints.resolve(
                                      MosiColorTheme.of(context),
                                      MosiColors.white,
                                    ),
                                  ),
                                ),
                                for (final (i, (who, name)) in const [
                                  (1, '사라'),
                                  (8, '민준'),
                                  (18, '하린'),
                                ].indexed) ...[
                                  const SizedBox(height: 8),
                                  Container(
                                    width: 112,
                                    height: 40,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                    ),
                                    decoration: BoxDecoration(
                                      color: i == 1
                                          ? PlatformPaints.resolve(
                                              MosiColorTheme.of(context),
                                              PlatformPaints.storeDangerAlpha40,
                                            )
                                          : PlatformPaints.resolve(
                                              MosiColorTheme.of(context),
                                              PlatformPaints.whiteAlpha14,
                                            ),
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                        color: i == 1
                                            ? PlatformPaints.resolve(
                                                MosiColorTheme.of(context),
                                                PlatformPaints.storeDanger,
                                              )
                                            : PlatformPaints.resolve(
                                                MosiColorTheme.of(context),
                                                PlatformPaints.whiteAlpha33,
                                              ),
                                        width: 2,
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        MosiFace(
                                          characterId: face(who),
                                          size: 24,
                                        ),
                                        const SizedBox(width: 6),
                                        Text(
                                          name,
                                          style: MosiFonts.sans(
                                            locale: Localizations.maybeLocaleOf(
                                              context,
                                            ),
                                            size: PlatformUiDimensions.text12,
                                            weight: FontWeight.w700,
                                            color: PlatformPaints.resolve(
                                              MosiColorTheme.of(context),
                                              MosiColors.white,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            Positioned(
                              right: 6,
                              top: 70 + aimY,
                              child: Icon(
                                Icons.gps_fixed_rounded,
                                size: 34,
                                color: PlatformPaints.resolve(
                                  MosiColorTheme.of(context),
                                  PlatformPaints.storeDanger,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 30),
                    Opacity(
                      opacity: eyeOn ? 1 : 0,
                      child: Row(
                        children: [
                          for (var i = 0; i < 2; i++) ...[
                            if (i > 0) const SizedBox(width: 14),
                            Container(
                              width: 26,
                              height: 12,
                              decoration: BoxDecoration(
                                color: PlatformPaints.resolve(
                                  MosiColorTheme.of(context),
                                  PlatformPaints.saleRed,
                                ),
                                borderRadius: BorderRadius.all(
                                  Radius.elliptical(13, 6),
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: PlatformPaints.resolve(
                                      MosiColorTheme.of(context),
                                      PlatformPaints.saleRed,
                                    ),
                                    blurRadius:
                                        PlatformUiDimensions.shadowBlurRadius18,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                _caption(context, '"내 역할은 내 휴대폰에만."'.localized),
              ],
            ),
          ),
        ),
        _scene(
          f3o,
          f3s,
          ColoredBox(
            color: PlatformPaints.resolve(
              MosiColorTheme.of(context),
              PlatformPaints.storeGold,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'DAY 2',
                  style: TextStyle(
                    fontFamily: 'BebasNeue',
                    fontSize: PlatformUiDimensions.text26,
                    letterSpacing: 8,
                    color: PlatformPaints.resolve(
                      MosiColorTheme.of(context),
                      MosiColors.ink,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  '아침이 밝았어요'.localized,
                  style: MosiFonts.sans(
                    locale: Localizations.maybeLocaleOf(context),
                    size: PlatformUiDimensions.text34,
                    weight: FontWeight.w700,
                    color: PlatformPaints.resolve(
                      MosiColorTheme.of(context),
                      MosiColors.ink,
                    ),
                    letterSpacing: -1,
                  ),
                ),
                const SizedBox(height: 16),
                MosiBox(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 10,
                  ),
                  radius: 12,
                  shadowOffset: 5,
                  shadowColor: PlatformPaints.resolve(
                    MosiColorTheme.of(context),
                    MosiColors.ink,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Opacity(
                        opacity: 0.55,
                        child: ColorFiltered(
                          colorFilter: const ColorFilter.matrix([
                            0.2126,
                            0.7152,
                            0.0722,
                            0,
                            0,
                            0.2126,
                            0.7152,
                            0.0722,
                            0,
                            0,
                            0.2126,
                            0.7152,
                            0.0722,
                            0,
                            0,
                            0,
                            0,
                            0,
                            1,
                            0,
                          ]),
                          child: MosiFace(characterId: face(8), size: 40),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        GameLocale.select(
                          ko: '민준 님이 밤사이 사라졌어요',
                          en: 'Minjun disappeared during the night',
                          zhHans: '敏俊在夜里消失了',
                          zhHant: '敏俊在夜裡消失了',
                        ),
                        style: MosiFonts.sans(
                          locale: Localizations.maybeLocaleOf(context),
                          size: PlatformUiDimensions.text16,
                          weight: FontWeight.w700,
                          color: PlatformPaints.resolve(
                            MosiColorTheme.of(context),
                            MosiColors.ink,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                _caption(context, '"자, 누가 거짓말을 하고 있죠?"'.localized, dark: true),
              ],
            ),
          ),
        ),
        _scene(
          f4o,
          f4s,
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: Alignment(0, -0.2),
                radius: 0.95,
                colors: [
                  PlatformPaints.resolve(
                    MosiColorTheme.of(context),
                    PlatformPaints.storeSlate,
                  ),
                  PlatformPaints.resolve(
                    MosiColorTheme.of(context),
                    PlatformPaints.storeInk,
                  ),
                ],
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'SECRET VOTE',
                  style: TextStyle(
                    fontFamily: 'BebasNeue',
                    fontSize: PlatformUiDimensions.text24,
                    letterSpacing: 8,
                    color: PlatformPaints.resolve(
                      MosiColorTheme.of(context),
                      PlatformPaints.storePaper,
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final (i, (who, name, votes)) in const [
                      (1, '사라', 0),
                      (18, '하린', 3),
                      (0, '지우', 1),
                      (2, '도윤', 0),
                    ].indexed) ...[
                      if (i > 0) const SizedBox(width: 18),
                      MosiBox(
                        width: 96,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 14,
                        ),
                        color: votes == 3
                            ? PlatformPaints.resolve(
                                MosiColorTheme.of(context),
                                PlatformPaints.storeDanger,
                              )
                            : PlatformPaints.resolve(
                                MosiColorTheme.of(context),
                                MosiColors.cream,
                              ),
                        radius: 12,
                        shadowOffset: 4,
                        shadowColor: PlatformPaints.resolve(
                          MosiColorTheme.of(context),
                          Colors.black,
                        ),
                        child: Column(
                          children: [
                            MosiFace(characterId: face(who), size: 52),
                            const SizedBox(height: 8),
                            Text(
                              name.localized,
                              style: MosiFonts.sans(
                                locale: Localizations.maybeLocaleOf(context),
                                size: PlatformUiDimensions.text14,
                                weight: FontWeight.w700,
                                color: votes == 3
                                    ? PlatformPaints.resolve(
                                        MosiColorTheme.of(context),
                                        MosiColors.white,
                                      )
                                    : PlatformPaints.resolve(
                                        MosiColorTheme.of(context),
                                        MosiColors.navy,
                                      ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              GameLocale.select(
                                ko: '$votes표',
                                en: '$votes votes',
                                zhHans: '$votes票',
                                zhHant: '$votes票',
                              ),
                              style: MosiFonts.grotesk(
                                locale: Localizations.maybeLocaleOf(context),
                                size: PlatformUiDimensions.text18,
                                color: votes == 3
                                    ? PlatformPaints.resolve(
                                        MosiColorTheme.of(context),
                                        MosiColors.white,
                                      )
                                    : PlatformPaints.resolve(
                                        MosiColorTheme.of(context),
                                        MosiColors.navy,
                                      ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 22),
                _caption(context, '"과연, 하린은 마피아였을까요?"'.localized),
              ],
            ),
          ),
        ),
        // 진행 막대
        Positioned(
          left: 16,
          right: 16,
          top: 14,
          child: Row(
            children: [
              for (var i = 0; i < 4; i++) ...[
                if (i > 0) const SizedBox(width: 6),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(2),
                    child: Container(
                      height: 4,
                      color: PlatformPaints.resolve(
                        MosiColorTheme.of(context),
                        PlatformPaints.whiteAlpha40,
                      ),
                      alignment: Alignment.centerLeft,
                      child: FractionallySizedBox(
                        widthFactor: ((pct - i * 25) / 25).clamp(0.0, 1.0),
                        child: Container(
                          color: PlatformPaints.resolve(
                            MosiColorTheme.of(context),
                            MosiColors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _Moon extends StatelessWidget {
  const _Moon({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _MoonPainter(mosiTheme: MosiColorTheme.of(context)),
      ),
    );
  }
}

class _MoonPainter extends CustomPainter {
  final MosiColorTheme mosiTheme;
  const _MoonPainter({this.mosiTheme = MosiColorTheme.base});

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 34;
    canvas.drawCircle(
      Offset(17 * s, 17 * s),
      13 * s,
      Paint()
        ..color = PlatformPaints.resolve(mosiTheme, PlatformPaints.storeGold),
    );
    canvas.drawCircle(
      Offset(23 * s, 12 * s),
      12 * s,
      Paint()
        ..color = PlatformPaints.resolve(mosiTheme, PlatformPaints.storeRaised),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) =>
      (oldDelegate as _MoonPainter).mosiTheme != mosiTheme || (false);
}
