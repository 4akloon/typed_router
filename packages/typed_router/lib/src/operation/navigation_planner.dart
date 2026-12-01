import 'package:typed_router/src/operation/branch_showing.dart';
import 'package:typed_router/src/operation/branch_switch.dart';
import 'package:typed_router/src/operation/entry_chain.dart';
import 'package:typed_router/src/operation/go_plan.dart';
import 'package:typed_router/src/operation/in_place_update.dart';
import 'package:typed_router/src/operation/shell_path.dart';
import 'package:typed_router/src/operation/stack_trim.dart';
import 'package:typed_router/src/operation/tabs_location.dart';
import 'package:typed_router/src/operation/top_replacement.dart';
import 'package:typed_router/src/page/route_pages.dart';
import 'package:typed_router/src/result/pending_result.dart';
import 'package:typed_router/src/route/typed_route.dart';
import 'package:typed_router/src/state/navigation_entry.dart';
import 'package:typed_router/src/state/shell_level.dart';
import 'package:typed_router/src/state/typed_router_state.dart';
import 'package:typed_router/src/tree/route_tree.dart';

/// Which routes may stay on the stack.
typedef RoutePredicate = bool Function(TypedRoute<Object?> route);

/// Plans the candidate state of each stack operation from the current one.
///
/// Changes nothing itself: every method returns a new state, or throws before
/// anything happens when the operation cannot be planned. New entries get their
/// levels from [EntryChain]; the state keeps the stacks of branches not on
/// screen as the active path changes.
class NavigationPlanner {
  /// Creates a planner over the routes of [_tree] that makes entries with
  /// [_entryChain], plans `go` with [_goPlan] and switches branches with
  /// [branchSwitch].
  NavigationPlanner(
    this._tree,
    this._entryChain,
    this._goPlan,
    BranchSwitch branchSwitch,
    InPlaceUpdate inPlaceUpdate,
  ) : _stackTrim = StackTrim(_entryChain),
      _topReplacement = TopReplacement(_entryChain, _goPlan, inPlaceUpdate),
      _branchShowing = BranchShowing(
        branchSwitch,
        const TabsLocation(),
        _goPlan,
      );

  /// Creates the planner over the routes of [tree], with its collaborators;
  /// [routePages] tell whether a page can show another route in place.
  factory NavigationPlanner.over(RouteTree tree, RoutePages routePages) {
    final entryChain = EntryChain(ShellPath(tree));
    final goPlan = GoPlan(tree, entryChain);
    return NavigationPlanner(
      tree,
      entryChain,
      goPlan,
      BranchSwitch(tree, entryChain, goPlan),
      InPlaceUpdate(routePages),
    );
  }

  final RouteTree _tree;
  final EntryChain _entryChain;
  final GoPlan _goPlan;
  final TopReplacement _topReplacement;
  final StackTrim _stackTrim;
  final BranchShowing _branchShowing;

  /// The chain of [route] from the tree, as the first state of a router.
  TypedRouterState startingAt(TypedRoute<Object?> route) =>
      TypedRouterState.fromEntries(
        _entryChain.chained(const [], _tree.chainTo(route)),
      );

  /// The chain of [route] from the tree; see [GoPlan].
  TypedRouterState goTo(TypedRouterState current, TypedRoute<Object?> route) =>
      current.showing(_goPlan.entriesFor(current, route));

  /// [current] with [route] on top, in the shell or branch on screen when
  /// it belongs there, else in new ones; [pendingResult] when a push
  /// awaits it.
  TypedRouterState pushedOnto(
    TypedRouterState current,
    TypedRoute<Object?> route, {
    PendingResult<Object?>? pendingResult,
  }) => current.showing([
    ...current.entries,
    _entryChain.entryPushedAbove(
      current.topLevels,
      route,
      pendingResult: pendingResult,
    ),
  ]);

  /// [current] without its top entry; the caller checks there is one below.
  TypedRouterState withoutTop(TypedRouterState current) =>
      current.showing(_belowTop(current));

  /// See [TopReplacement.replaced].
  TypedRouterState withTopReplaced(
    TypedRouterState current,
    TypedRoute<Object?> route, {
    PendingResult<Object?>? pendingResult,
  }) => _topReplacement.replaced(current, route, pendingResult: pendingResult);

  /// See [TopReplacement.updated].
  TypedRouterState withTopUpdated(
    TypedRouterState current,
    TypedRoute<Object?> route, {
    PendingResult<Object?>? pendingResult,
  }) => _topReplacement.updated(current, route, pendingResult: pendingResult);

  /// See [StackTrim.poppedUntil].
  TypedRouterState poppedUntil(
    TypedRouterState current,
    RoutePredicate predicate,
  ) => _stackTrim.poppedUntil(current, predicate);

  /// See [StackTrim.pushedAfterPoppingUntil].
  TypedRouterState pushedAfterPoppingUntil(
    TypedRouterState current,
    TypedRoute<Object?> route,
    RoutePredicate predicate, {
    PendingResult<Object?>? pendingResult,
  }) => _stackTrim.pushedAfterPoppingUntil(
    current,
    route,
    predicate,
    pendingResult: pendingResult,
  );

  /// [current] showing [branchType] of [tabs]: the active branch as it
  /// is, or another one's kept stack or initial chain; tabs not on the
  /// active path come onto it first (see [BranchShowing]).
  TypedRouterState branchShown(
    TypedRouterState current,
    TabsEntry tabs,
    Type branchType,
  ) => _branchShowing.shown(current, tabs, branchType);

  /// [current] showing [branchType] of [tabs] from its initial route.
  TypedRouterState branchReset(
    TypedRouterState current,
    TabsEntry tabs,
    Type branchType,
  ) => _branchShowing.reset(current, tabs, branchType);

  List<NavigationEntry> _belowTop(TypedRouterState current) =>
      current.entries.take(current.entries.length - 1).toList();
}
