import 'package:flutter/widgets.dart';
import 'package:typed_router/src/page/level_pages.dart';
import 'package:typed_router/src/page/navigator_hero_controller.dart';
import 'package:typed_router/src/page/navigator_observers.dart';
import 'package:typed_router/src/page/on_screen_level.dart';
import 'package:typed_router/src/page/route_pages.dart';
import 'package:typed_router/src/split/split_column_pages.dart';
import 'package:typed_router/src/state/navigation_entry.dart';
import 'package:typed_router/src/state/shell_level.dart';
import 'package:typed_router/src/state/stack_parts.dart';
import 'package:typed_router/src/state/typed_router_state.dart';

/// One build of the navigators for [_state]: the pages of every
/// navigator, each nested navigator inside the page of its level.
class NavigatorBuild {
  /// Creates one build of the navigators for [_state].
  NavigatorBuild({
    required this._routePages,
    required this._levelPages,
    required this._state,
    required this._onDidRemovePage,
    required this._observers,
  });

  final RoutePages _routePages;
  final LevelPages _levelPages;
  final TypedRouterState _state;
  final void Function(Page<Object?> page) _onDidRemovePage;
  final NavigatorObservers _observers;
  final StackParts _parts = const StackParts();

  /// The pages of the navigator holding [entries], whose levels above
  /// [depth] are shared.
  List<Page<Object?>> pagesAt(List<NavigationEntry> entries, int depth) => [
    for (final part in _parts.of(entries, depth)) _pageOf(part, depth),
  ];

  Page<Object?> _pageOf(StackPart part, int depth) => switch (part) {
    RoutePart(:final entry) => _routePages.pageFor(entry),
    LevelPart(:final level, :final entries) => switch (level) {
      ShellEntry() => _levelPages.shellPage(
        level,
        _state,
        _navigator(level, pagesAt(entries, depth + 1), isActive: true),
      ),
      SplitEntry() => _splitPage(level, entries, depth + 1),
      BranchEntry() => _levelPages.tabsPage(
        level,
        _state,
        _branchNavigators(level, entries, depth + 1),
      ),
    },
  };

  /// The page of [split]: a stack of its pages, or its columns, each in a
  /// navigator of its own.
  Page<Object?> _splitPage(
    SplitEntry split,
    List<NavigationEntry> entries,
    int depth,
  ) {
    final parts = _parts.of(entries, depth);
    final columns = SplitColumnPages(
      parts,
      split: split.node,
      routePages: _routePages,
      pageOf: (part) => _pageOf(part, depth),
    );
    return _levelPages.splitPage(
      split,
      _state,
      stackNavigator: _navigator(split, [
        for (final part in parts)
          switch (part) {
            RoutePart(:final entry) => _routePages.stackPageFor(entry),
            LevelPart() => _pageOf(part, depth),
          },
      ], isActive: true),
      items: columns.items,
      heads: columns.heads,
      columnKeyOf: columns.keyOf,
      columnNavigatorOf: (head, {required isActive}) => _navigator(
        split,
        columns.pagesOf(head),
        isActive: isActive,
        key: columns.keyOf(head),
        observers: _observers.column(),
      ),
      opener: entries.first,
    );
  }

  Map<Type, Widget> _branchNavigators(
    BranchEntry active,
    List<NavigationEntry> activeEntries,
    int depth,
  ) {
    final tabs = active.tabs;
    return {
      for (final branchType in tabs.branchTypes)
        if (branchType == active.branchType)
          branchType: _navigator(
            active,
            pagesAt(activeEntries, depth),
            isActive: true,
          )
        else if (_state.inactiveBranches.stackOf(tabs, branchType)
            case final stack?)
          branchType: _navigator(
            tabs.branch(branchType),
            pagesAt(stack, depth),
            isActive: false,
          ),
    };
  }

  /// The navigator of [level] with [entries]; [isActive] when it is a shell's
  /// or the active branch's.
  Widget _navigator(
    ShellLevel level,
    List<Page<Object?>> pages, {
    required bool isActive,
    GlobalKey<NavigatorState>? key,
    List<NavigatorObserver>? observers,
  }) => OnScreenLevel(
    level: level,
    isActive: isActive,
    // A semantics boundary, as go_router's: without it, the barrier of a route
    // in this navigator drops the frame painted before it.
    child: Semantics(
      container: true,
      explicitChildNodes: true,
      // Heroes fly inside the navigator, as go_router's. Keyed by the level, so
      // the controller moves with the navigator when a frame moves it in the
      // tree, mid-flight too.
      child: NavigatorHeroController(
        key: GlobalObjectKey(key ?? level.navigatorKey),
        child: Navigator(
          key: key ?? level.navigatorKey,
          pages: pages,
          onDidRemovePage: _onDidRemovePage,
          observers: observers ?? _observers.nested(),
        ),
      ),
    ),
  );
}
