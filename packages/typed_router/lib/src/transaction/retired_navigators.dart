import 'package:typed_router/src/state/navigation_entry.dart';
import 'package:typed_router/src/state/shell_level.dart';
import 'package:typed_router/src/state/typed_router_state.dart';
import 'package:typed_router/src/transaction/entry_lifecycle.dart';
import 'package:typed_router/src/transaction/pageless_routes.dart';

/// Closes the routes without a page left in the navigator of a level (a
/// shell instance, a branch of tabs) that leaves the state.
///
/// Flutter disposes a nested navigator with its routes, and a pageless route in
/// it (`showDialog(useRootNavigator: false)`, `Navigator.of(context).push`)
/// never completes its `Future`. While the navigator is still mounted, this
/// removes each of them, wherever it stands, deepest navigator first: they
/// complete with `null`, and observers hear `didRemove`; nobody popped them.
/// The pages stay, so the level animates out showing its top page, and go
/// with the navigator, as natively and in go_router.
class RetiredNavigators implements EntryLifecycle {
  /// Creates the lifecycle, closing the routes [_pagelessRoutes] recorded.
  const RetiredNavigators(this._pagelessRoutes);

  final PagelessRoutes _pagelessRoutes;

  @override
  void entriesLeft(List<NavigationEntry> left, TypedRouterState remains) {
    final inUse = {for (final entry in remains.allEntries) ...entry.levels};
    final retired = <(int, ShellLevel)>{
      for (final entry in left)
        for (final (depth, level) in entry.levels.indexed)
          if (!inUse.contains(level)) (depth, level),
    }.toList()..sort((first, second) => second.$1.compareTo(first.$1));
    for (final (_, level) in retired) {
      if (level.navigatorKey.currentState case final navigator?) {
        _pagelessRoutes.closeIn(navigator);
      }
      if (level.columnNavigatorKey.currentState case final navigator?) {
        _pagelessRoutes.closeIn(navigator);
      }
    }
    // The navigator of a split's column goes with its entry.
    for (final entry in left) {
      if (!entry.levels.any((level) => level is SplitEntry)) continue;
      if (entry.page.columnNavigatorKey.currentState case final navigator?) {
        _pagelessRoutes.closeIn(navigator);
      }
    }
  }

  @override
  void stackDisposed(List<NavigationEntry> entries) {}
}
