import 'package:typed_router/src/operation/branch_switch.dart';
import 'package:typed_router/src/operation/go_plan.dart';
import 'package:typed_router/src/operation/tabs_location.dart';
import 'package:typed_router/src/state/navigation_entry.dart';
import 'package:typed_router/src/state/shell_level.dart';
import 'package:typed_router/src/state/typed_router_state.dart';

/// `goBranch` and `resetBranch` of tabs wherever they stand, as go_router's
/// `goBranch`: tabs in a branch not shown come onto the active path first
/// (the outer tabs show the branch that holds them, its stack kept, on a
/// reset too: only the named tabs reset); tabs a stale `StatefulShell` names
/// act through their current instance; tabs nowhere on the stack go to the
/// branch's initial route, as `go`.
class BranchShowing {
  /// Creates the showing that switches branches with [_branchSwitch], finds
  /// tabs with [_location] and goes to an initial route with [_goPlan].
  const BranchShowing(this._branchSwitch, this._location, this._goPlan);

  final BranchSwitch _branchSwitch;
  final TabsLocation _location;
  final GoPlan _goPlan;

  /// [current] showing [branchType] of [tabs]: its kept stack, or its
  /// initial chain on the first visit.
  TypedRouterState shown(
    TypedRouterState current,
    TabsEntry tabs,
    Type branchType,
  ) => _through(current, tabs, branchType, _branchSwitch.shown);

  /// [current] showing [branchType] of [tabs] from its initial route.
  TypedRouterState reset(
    TypedRouterState current,
    TabsEntry tabs,
    Type branchType,
  ) => _through(current, tabs, branchType, _branchSwitch.reset);

  TypedRouterState _through(
    TypedRouterState current,
    TabsEntry tabs,
    Type branchType,
    List<NavigationEntry>? Function(
      TypedRouterState state,
      TabsEntry tabs,
      Type branchType,
    )
    path,
  ) {
    final location = _location.of(current, tabs);
    if (location == null) {
      final initial = tabs.node.branchOf(branchType).initial;
      return current.showing(_goPlan.entriesFor(current, initial));
    }
    // One branch at a time, so each tabs on the way keeps the stack it shows.
    var state = current;
    for (final outer in location.outerBranches) {
      state = _shown(
        state,
        _branchSwitch.shown(state, outer.tabs, outer.branchType),
      );
    }
    return _shown(state, path(state, location.tabs, branchType));
  }

  TypedRouterState _shown(
    TypedRouterState state,
    List<NavigationEntry>? path,
  ) => path == null ? state : state.showing(path);
}
