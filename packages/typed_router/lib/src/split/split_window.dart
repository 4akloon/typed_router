import 'package:typed_router/src/route/typed_route.dart';
import 'package:typed_router/src/state/navigation_entry.dart';

/// A column a split could show: its routes, then, on top, the top route's
/// placeholder or a nested level.
sealed class SplitColumnItem {
  const SplitColumnItem();

  /// The route the column shows, or whose level's placeholder it shows.
  TypedRoute<Object?> get route;
}

/// The screen of a route of the split's stack; it may stand left of the
/// navigator.
class ScreenColumnItem extends SplitColumnItem {
  /// The column of [entry]'s screen.
  const ScreenColumnItem(this.entry);

  /// The route's entry.
  final NavigationEntry entry;

  @override
  TypedRoute<Object?> get route => entry.route;
}

/// The placeholder of [entry]'s level, after it while it is on top.
class PlaceholderColumnItem extends SplitColumnItem {
  /// The column of the placeholder of [entry]'s level.
  const PlaceholderColumnItem(this.entry);

  /// The top route's entry.
  final NavigationEntry entry;

  @override
  TypedRoute<Object?> get route => entry.route;
}

/// A nested level (a shell, tabs) on top of the split: a column only on
/// top.
class LevelColumnItem extends SplitColumnItem {
  /// The column of the level whose first entry is [entry].
  const LevelColumnItem(this.entry);

  /// The level's first entry.
  final NavigationEntry entry;

  @override
  TypedRoute<Object?> get route => entry.route;
}

/// Which of a split's columns are on screen at [maximumColumns]: the last
/// ones. The top route's column (or a nested level's on top) holds the
/// split's navigator; the screens of the other routes on screen stand in
/// the frame ([inFrame]), and the top's placeholder, when it has one, is a
/// column of the frame right of the navigator.
class SplitWindow {
  /// The window over [items] for [maximumColumns] columns.
  SplitWindow(List<SplitColumnItem> items, {required this.maximumColumns})
    : _items = List.unmodifiable(items);

  final List<SplitColumnItem> _items;

  /// How many columns fit; fewer than 2 is a stack.
  final int maximumColumns;

  /// Whether the columns stand side by side.
  bool get isSideBySide => maximumColumns >= 2;

  /// The column of the split's navigator: the top route's, or the nested
  /// level's on top.
  SplitColumnItem get navigatorColumn =>
      _items.lastWhere((item) => item is! PlaceholderColumnItem);

  /// The index of the first column on screen among all columns.
  /// Always 0 in a stack, which does not shift.
  int get firstVisible => isSideBySide
      ? (_items.length - maximumColumns).clamp(0, _items.length)
      : 0;

  /// The columns on screen, left to right; the navigator's alone when the
  /// split is a stack.
  List<SplitColumnItem> get visible =>
      isSideBySide ? _items.skip(firstVisible).toList() : [navigatorColumn];

  /// The routes of the split under its top: the pages a stack covers.
  List<NavigationEntry> get covered => [
    for (final item in _items)
      if (item case ScreenColumnItem(
        :final entry,
      ) when !identical(item, navigatorColumn))
        entry,
  ];

  /// The screens standing in the frame, left of the navigator.
  List<NavigationEntry> get inFrame => [
    for (final item in visible)
      if (item case ScreenColumnItem(
        :final entry,
      ) when !identical(item, navigatorColumn))
        entry,
  ];
}
