import 'package:aves/model/filters/container/album_group.dart';
import 'package:aves/model/filters/covered/stored_album.dart';
import 'package:aves/model/filters/trash.dart';
import 'package:aves/model/settings/settings.dart';
import 'package:aves/model/source/album.dart';
import 'package:aves/model/source/collection_lens.dart';
import 'package:aves/model/source/collection_source.dart';
import 'package:aves/model/source/location/country.dart';
import 'package:aves/model/source/location/place.dart';
import 'package:aves/model/source/tag.dart';
import 'package:aves/services/common/services.dart';
import 'package:aves/theme/durations.dart';
import 'package:aves/theme/icons.dart';
import 'package:aves/utils/android_file_utils.dart';
import 'package:aves/utils/file_utils.dart';
import 'package:aves/widgets/about/about_page.dart';
import 'package:aves/widgets/collection/collection_page.dart';
import 'package:aves/widgets/common/extensions/build_context.dart';
import 'package:aves/widgets/common/extensions/media_query.dart';
import 'package:aves/widgets/debug/app_debug_page.dart';
import 'package:aves/widgets/explorer/page.dart';
import 'package:aves/widgets/filter_grids/albums_page.dart';
import 'package:aves/widgets/filter_grids/countries_page.dart';
import 'package:aves/widgets/filter_grids/places_page.dart';
import 'package:aves/widgets/filter_grids/tags_page.dart';
import 'package:aves/widgets/home/home_page.dart';
import 'package:aves/widgets/navigation/drawer/collection_nav_tile.dart';
import 'package:aves/widgets/navigation/drawer/page_nav_tile.dart';
import 'package:aves/widgets/navigation/drawer/tile.dart';
import 'package:aves/widgets/navigation/nav_item.dart';
import 'package:aves/widgets/settings/settings_page.dart';
import 'package:aves_model/aves_model.dart';
import 'package:aves_utils/aves_utils.dart';
import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class const AppDrawer({
  super.key,
  final CollectionLens? currentCollection,
  final String? currentExplorerPath,
}) extends StatefulWidget {
  // collection loaded in the `CollectionPage`, if any
  // current path loaded in the `ExplorerPage`, if any
  @override
  State<AppDrawer> createState() => _AppDrawerState();

  static List<AlbumBaseFilter> _getDefaultAlbums(BuildContext context) {
    final source = context.read<CollectionSource>();
    final specialAlbums = source.rawAlbums.where((album) {
      final type = androidFileUtils.getAlbumType(album);
      return [AlbumType.camera, AlbumType.download, AlbumType.screenshots].contains(type);
    }).toList()..sort(source.compareAlbumsByName);
    return specialAlbums.map((v) => StoredAlbumFilter(v, source.getStoredAlbumDisplayName(context, v))).toList();
  }

  static List<AlbumBaseFilter>? _getCustomAlbums(BuildContext context) {
    final source = context.read<CollectionSource>();
    return settings.drawerAlbumBookmarks?.map((v) {
      if (v is StoredAlbumFilter) {
        final album = v.album;
        return StoredAlbumFilter(album, source.getStoredAlbumDisplayName(context, album));
      }
      return v;
    }).toList();
  }

  static List<AlbumBaseFilter> effectiveAlbumBookmarks(BuildContext context) {
    return _getCustomAlbums(context) ?? _getDefaultAlbums(context);
  }
}

class _AppDrawerState extends State<AppDrawer> with WidgetsBindingObserver {
  // using the default controller conflicts
  // with bottom nav bar primary scroll monitoring
  final ScrollController _scrollController = ScrollController();
  late Future<List<Object>> _profileSwitchFuture;
  bool _profileSwitchPermissionRequested = false;

  CollectionLens? get currentCollection => widget.currentCollection;

  @override
  void initState() {
    super.initState();
    _initProfileSwitchFuture();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _scrollController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == .resumed && _profileSwitchPermissionRequested) {
      _profileSwitchPermissionRequested = false;
      _initProfileSwitchFuture();
      setState(() {});
    }
  }

  void _initProfileSwitchFuture() {
    _profileSwitchFuture = Future.wait([
      appProfileService.canRequestInteractAcrossProfiles(),
      appProfileService.canInteractAcrossProfiles(),
      appProfileService.getProfileSwitchingLabel(),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final drawerItems = <Widget>[
      _buildHeader(context),
      _buildHomeLink(),
      ..._buildTypeLinks(),
      _buildAlbumLinks(context),
      ..._buildPageLinks(context),
      ..._buildAppLinks(context),
      if (settings.enableBin) ...[
        const Divider(),
        binTile(context),
      ],
      if (!kReleaseMode) ...[
        const Divider(),
        debugTile,
      ],
    ];

    return Drawer(
      child: ListTileTheme.merge(
        selectedColor: Theme.of(context).colorScheme.primary,
        horizontalTitleGap: 20,
        visualDensity: VisualDensity.comfortable,
        child: Selector<MediaQueryData, double>(
          selector: (context, mq) => mq.safeBottomPadding,
          builder: (context, safeBottomPadding, child) {
            final textScaler = MediaQuery.textScalerOf(context);
            final iconTheme = IconTheme.of(context);
            return SingleChildScrollView(
              controller: _scrollController,
              // key is expected by test driver
              key: const Key('drawer-scrollview'),
              padding: EdgeInsets.only(bottom: safeBottomPadding),
              child: IconTheme(
                data: iconTheme.copyWith(
                  size: textScaler.scale(iconTheme.size!),
                ),
                child: Column(
                  children: drawerItems,
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Future<void> _goTo(String routeName, WidgetBuilder pageBuilder) async {
    Navigator.maybeOf(context)?.pop();
    await Future.pause(ADurations.drawerTransitionLoose);
    await Navigator.maybeOf(context)?.push(
      MaterialPageRoute(
        settings: RouteSettings(name: routeName),
        builder: pageBuilder,
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    // Snoop Gallery: compact header, only the app artwork (the name is part of it).
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.primary,
        image: const DecorationImage(
          image: AssetImage('assets/snoop_drawer_bg.jpg'),
          fit: BoxFit.cover,
          alignment: Alignment.topCenter,
        ),
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.black.withValues(alpha: .16),
              Colors.black.withValues(alpha: 0),
              Colors.black.withValues(alpha: .40),
            ],
            stops: const [0, .5, 1],
          ),
        ),
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsetsDirectional.only(top: 2, bottom: 12),
            child: Center(
              child: Image.asset(
                'assets/snoop_logo.png',
                height: 140,
                filterQuality: FilterQuality.high,
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _buildAppLinks(BuildContext context) {
    final l10n = context.l10n;
    return [
      const Divider(),
      ListTile(
        // key is expected by test driver
        key: const Key('drawer-about-button'),
        leading: const Icon(AIcons.info),
        title: Text(l10n.drawerAboutButton),
        onTap: () => _goTo(AboutPage.routeName, (_) => const AboutPage()),
      ),
      ListTile(
        // key is expected by test driver
        key: const Key('drawer-settings-button'),
        leading: const Icon(AIcons.settings),
        title: Text(l10n.drawerSettingsButton),
        onTap: () => _goTo(SettingsPage.routeName, (_) => const SettingsPage()),
      ),
      FutureBuilder<List<Object>>(
        future: _profileSwitchFuture,
        builder: (context, snapshot) {
          final flags = snapshot.data;
          if (flags == null) return const SizedBox();

          final canRequestInteractAcrossProfiles = flags[0] as bool;
          final canSwitchProfile = flags[1] as bool;
          final profileSwitchingLabel = flags[2] as String;
          if ((!canRequestInteractAcrossProfiles && !canSwitchProfile) || profileSwitchingLabel.isEmpty) return const SizedBox();

          return ListTile(
            leading: const Icon(AIcons.info),
            title: Text(profileSwitchingLabel),
            onTap: () async {
              if (canSwitchProfile) {
                await appProfileService.switchProfile();
              } else {
                _profileSwitchPermissionRequested = await appProfileService.requestInteractAcrossProfiles();
              }
            },
          );
        },
      ),
    ];
  }

  Widget _buildHomeLink() {
    // route name used for display purposes, no actual routing
    const displayRoute = HomePage.routeName;
    const leading = DrawerPageIcon(route: displayRoute);
    const title = DrawerPageTitle(route: displayRoute);

    switch (settings.homeNavItem.route) {
      case CollectionPage.routeName:
        final filters = settings.homeCustomCollection;
        if (filters.isNotEmpty) {
          return CollectionNavTile(
            leading: leading,
            title: title,
            filters: filters,
            isSelected: () => setEquals(currentCollection?.filters, filters),
          );
        }
      case ExplorerPage.routeName:
        final path = settings.homeCustomExplorerPath;
        if (path != null) {
          return PageNavTile(
            leading: leading,
            title: title,
            navItem: AvesNavItem(route: ExplorerPage.routeName, path: path),
            isSelected: () => widget.currentExplorerPath == path,
          );
        }
    }
    return const SizedBox();
  }

  List<Widget> _buildTypeLinks() {
    final hiddenFilters = settings.hiddenFilters;
    final typeBookmarks = settings.drawerTypeBookmarks;
    final currentFilters = currentCollection?.filters;
    final tiles = typeBookmarks
        .where((filter) => !hiddenFilters.contains(filter))
        .map(
          (filter) => CollectionNavTile(
            // key is expected by test driver
            key: Key('drawer-type-${filter?.key}'),
            leading: DrawerFilterIcon(filter: filter),
            title: DrawerFilterTitle(filter: filter),
            filters: {filter},
            isSelected: () {
              if (currentFilters == null || currentFilters.length > 1) return false;
              return currentFilters.firstOrNull == filter;
            },
          ),
        )
        .toList();
    return [
      if (tiles.isNotEmpty) const SizedBox(height: 8),
      ...tiles,
    ];
  }

  Widget _buildAlbumLinks(BuildContext context) {
    final source = context.read<CollectionSource>();
    final currentFilters = currentCollection?.filters;
    return StreamBuilder<AlbumsChangedEvent>(
      stream: source.eventBus.on<AlbumsChangedEvent>(),
      builder: (context, _) {
        final albums = AppDrawer.effectiveAlbumBookmarks(context);
        if (albums.isEmpty) return const SizedBox();
        return Column(
          children: [
            const Divider(),
            ...albums.map(
              (filter) => AlbumNavTile(
                filter: filter,
                isSelected: () {
                  if (currentFilters == null || currentFilters.length != 1) return false;
                  return currentFilters.firstOrNull == filter;
                },
              ),
            ),
          ],
        );
      },
    );
  }

  List<Widget> _buildPageLinks(BuildContext context) {
    final pageBookmarks = settings.drawerPageBookmarks;
    if (pageBookmarks.isEmpty) return [];

    final source = context.read<CollectionSource>();
    final itemCountFormatter = settings.avesLocale.decimalNumberFormat();
    return [
      const Divider(),
      ...pageBookmarks.map((route) {
        Widget? trailing;
        switch (route) {
          case AlbumListPage.routeName:
            trailing = StreamBuilder<AlbumsChangedEvent>(
              stream: source.eventBus.on<AlbumsChangedEvent>(),
              builder: (context, _) => Text(itemCountFormatter.format(source.rawAlbums.length)),
            );
          case CountryListPage.routeName:
            trailing = StreamBuilder<CountriesChangedEvent>(
              stream: source.eventBus.on<CountriesChangedEvent>(),
              builder: (context, _) => Text(itemCountFormatter.format(source.sortedCountries.length)),
            );
          case PlaceListPage.routeName:
            trailing = StreamBuilder<PlacesChangedEvent>(
              stream: source.eventBus.on<PlacesChangedEvent>(),
              builder: (context, _) => Text(itemCountFormatter.format(source.sortedPlaces.length)),
            );
          case TagListPage.routeName:
            trailing = StreamBuilder<TagsChangedEvent>(
              stream: source.eventBus.on<TagsChangedEvent>(),
              builder: (context, _) => Text(itemCountFormatter.format(source.sortedTags.length)),
            );
        }

        return PageNavTile(
          // key is expected by test driver
          key: Key('drawer-page-$route'),
          trailing: trailing,
          navItem: AvesNavItem(route: route),
        );
      }),
    ];
  }

  Widget binTile(BuildContext context) {
    final source = context.read<CollectionSource>();
    final trashSize = source.trashedEntries.map((entry) => entry.sizeBytes).sum;

    const filter = TrashFilter.instance;
    return CollectionNavTile(
      leading: const DrawerFilterIcon(filter: filter),
      title: const DrawerFilterTitle(filter: filter),
      trailing: Text(formatFileSize(settings.avesLocale, trashSize, round: 0)),
      filters: {filter},
      isSelected: () => currentCollection?.filters.contains(filter) ?? false,
    );
  }

  Widget get debugTile => const PageNavTile(
    // key is expected by test driver
    key: Key('drawer-debug'),
    navItem: AvesNavItem(route: AppDebugPage.routeName),
  );
}
