import 'package:flutter/widgets.dart';
import 'package:typed_router/src/page/route_pages.dart';
import 'package:typed_router/src/split/split_window.dart';
import 'package:typed_router/src/state/navigation_entry.dart';
import 'package:typed_router/src/state/stack_parts.dart';
import 'package:typed_router/src/tree/tree_node.dart';

/// The pages of a split's column navigators, one column per part of the
/// split's stack: the first column holds its page alone; every other holds
/// a blank page under its own, so it can pop.
class SplitColumnPages {
  /// The columns of the [_parts] of [_split]; [_pageOf] makes a nested
  /// level's page.
  SplitColumnPages(
    this._parts, {
    required this._split,
    required this._routePages,
    required this._pageOf,
  });

  final List<StackPart> _parts;
  final SplitShellNode<Object?> _split;
  final RoutePages _routePages;
  final Page<Object?> Function(StackPart part) _pageOf;

  /// The columns the split could show: its routes, then the top route's
  /// placeholder or the nested level on top. A level below the top is not
  /// a column.
  List<SplitColumnItem> get items => [
    for (final part in _parts)
      if (part case RoutePart(:final entry)) ScreenColumnItem(entry),
    ?_topItem(),
  ];

  /// The first entry of every column, for the navigators off screen too.
  List<NavigationEntry> get heads => [for (final part in _parts) _headOf(part)];

  /// The key of the navigator of the column [head] starts: its route's, or
  /// the nested level's it starts.
  GlobalKey<NavigatorState> keyOf(NavigationEntry head) {
    final part = _parts[_indexOf(head)];
    return switch (part) {
      RoutePart(:final entry) => entry.page.columnNavigatorKey,
      LevelPart(:final level) => level.columnNavigatorKey,
    };
  }

  /// The pages of the navigator of the column [head] starts.
  List<Page<Object?>> pagesOf(NavigationEntry head) {
    final index = _indexOf(head);
    final part = _parts[index];
    // The blank page shows the placeholder of the route column to the left.
    final left = _parts.take(index).whereType<RoutePart>().lastOrNull;
    return [
      if (index > 0)
        _routePages.columnBlankPageFor(
          head,
          left?.entry ?? heads.first,
          _split,
        ),
      switch (part) {
        RoutePart(:final entry) => _routePages.columnPageFor(entry),
        LevelPart() => _pageOf(part),
      },
    ];
  }

  int _indexOf(NavigationEntry head) {
    final index = heads.indexWhere((entry) => identical(entry, head));
    if (index < 0) {
      throw StateError('$head starts no column of this split.');
    }
    return index;
  }

  SplitColumnItem? _topItem() => switch (_parts.last) {
    RoutePart(:final entry) when _routePages.hasPlaceholder(entry) =>
      PlaceholderColumnItem(entry),
    LevelPart(:final entries) => LevelColumnItem(entries.first),
    RoutePart() => null,
  };

  NavigationEntry _headOf(StackPart part) => switch (part) {
    RoutePart(:final entry) => entry,
    LevelPart(:final entries) => entries.first,
  };
}
