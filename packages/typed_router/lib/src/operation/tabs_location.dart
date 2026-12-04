import 'package:typed_router/src/state/shell_level.dart';
import 'package:typed_router/src/state/typed_router_state.dart';

/// Where tabs a `StatefulShell` names stand now: the instance itself or, when
/// it is gone (the tabs were built anew), the instance of the same node; and
/// the branches of the tabs around it to show first, so that it comes onto
/// the active path.
class TabsLocation {
  /// Creates the lookup.
  const TabsLocation();

  /// The instance of [tabs]' node in [current], with the outer branches to
  /// show first, outermost first (none when it is on the active path); `null`
  /// when no instance of the node stands anywhere.
  ({TabsEntry tabs, List<BranchEntry> outerBranches})? of(
    TypedRouterState current,
    TabsEntry tabs,
  ) {
    final instance = _instanceOf(current, tabs);
    if (instance == null) return null;
    return switch (_outerBranchesOf(current, instance)) {
      final outerBranches? => (tabs: instance, outerBranches: outerBranches),
      null => null,
    };
  }

  /// [tabs] when it still stands somewhere; else the instance of its node,
  /// the one nearest the active path.
  TabsEntry? _instanceOf(TypedRouterState current, TabsEntry tabs) {
    final standing = [
      for (final entry in current.allEntries)
        for (final branch in entry.branches) branch.tabs,
    ];
    if (standing.any((instance) => identical(instance, tabs))) return tabs;
    return standing
        .where((instance) => identical(instance.node, tabs.node))
        .firstOrNull;
  }

  /// The branches to show, outermost first, so that [tabs] comes onto the
  /// active path: none when it is there; `null` when it is in no stack the
  /// active path reaches.
  List<BranchEntry>? _outerBranchesOf(
    TypedRouterState current,
    TabsEntry tabs,
  ) {
    if (current.entries.any((entry) => entry.standsIn(tabs))) return const [];
    for (final kept in current.inactiveBranches.stacks) {
      if (identical(kept.tabs, tabs) ||
          !kept.stack.any((entry) => entry.standsIn(tabs))) {
        continue;
      }
      if (_outerBranchesOf(current, kept.tabs) case final outer?) {
        return [...outer, kept.tabs.branch(kept.branch)];
      }
    }
    return null;
  }
}
