import 'package:typed_router/src/exit/confirmed_navigation.dart';
import 'package:typed_router/src/observer/navigation_kind.dart';
import 'package:typed_router/src/operation/forward_navigation.dart';
import 'package:typed_router/src/operation/navigation_planner.dart';
import 'package:typed_router/src/operation/operation_redirects.dart';
import 'package:typed_router/src/operation/pop_until_dialogs.dart';
import 'package:typed_router/src/redirect/redirects.dart';
import 'package:typed_router/src/route/typed_route.dart';
import 'package:typed_router/src/state/shell_level.dart';
import 'package:typed_router/src/state/typed_router_state.dart';
import 'package:typed_router/src/transaction/navigation_controller.dart';

/// Carries out the router's stack operations: checks what must hold
/// before, asks the planner for the candidate and hands it with the
/// navigation's redirects to [ConfirmedNavigation], which commits once the
/// pages it removes agree to leave.
///
/// Which redirects each operation runs: [OperationRedirects].
class StackOperations {
  /// Creates operations over [_controller]'s state that plan with
  /// [_planner], redirect, commit through [_confirmed] and close the
  /// dialogs `popUntil` leaves with [_popUntilDialogs].
  StackOperations(
    this._controller,
    this._confirmed,
    this._planner,
    Redirects redirects,
    this._popUntilDialogs,
  ) : _redirects = OperationRedirects(redirects, _planner);

  final NavigationController _controller;
  final PopUntilDialogs _popUntilDialogs;
  final ConfirmedNavigation _confirmed;
  final NavigationPlanner _planner;
  final OperationRedirects _redirects;
  late final _forward = ForwardNavigation(_controller, _confirmed, _redirects);

  TypedRouterState get _state => _controller.state;

  /// Whether [pop] can remove an entry: never on the error screen.
  bool get canPop => _state.error == null && _state.entries.length > 1;

  /// See `TypedRouter.go`.
  void go(TypedRoute<Object?> route) => _forward.navigate(
    _planner.goTo(_state, route),
    (redirected) => _planner.goTo(_state, redirected),
    NavigationKind.go,
  );

  /// The state [go] would build for [route], without redirects and without
  /// committing.
  TypedRouterState plannedGo(TypedRoute<Object?> route) =>
      _planner.goTo(_state, route);

  /// The state [push] would build for [route], without redirects and without
  /// committing.
  TypedRouterState plannedPush(TypedRoute<Object?> route) =>
      _planner.pushedOnto(_state, route);

  /// See `TypedRouter.push`.
  Future<T?> push<T>(TypedRoute<T> route) => _forward.navigateWithNew(
    route,
    (planned, pendingResult) =>
        _planner.pushedOnto(_state, planned, pendingResult: pendingResult),
    NavigationKind.push,
  );

  /// Shows [branchType] of [tabs]: a navigation with the redirects of the
  /// branch's top route.
  void goBranch(TabsEntry tabs, Type branchType) => _forward.navigate(
    _planner.branchShown(_state, tabs, branchType),
    (redirected) => _planner.goTo(_state, redirected),
    NavigationKind.branchSwitch,
  );

  /// Shows [branchType] of [tabs] from its initial route, as [goBranch].
  void resetBranch(TabsEntry tabs, Type branchType) => _forward.navigate(
    _planner.branchReset(_state, tabs, branchType),
    (redirected) => _planner.goTo(_state, redirected),
    NavigationKind.branchReset,
  );

  /// See `TypedRouter.pop`.
  void pop(
    Object? result, {
    NavigationKind kind = NavigationKind.pop,
    void Function(TypedRouterState target)? commit,
  }) {
    if (!canPop) throw StateError(_nothingToPop);
    final top = _state.entries.last..checkResult(result);
    _confirmed.navigate(
      _planner.withoutTop(_state),
      kind: kind,
      commit:
          commit ??
          (target) {
            top.recordResult(result);
            _controller.commit(target, kind: kind);
          },
    );
  }

  /// See `TypedRouter.popUntil`.
  void popUntil(RoutePredicate predicate) => _confirmed.navigate(
    _planner.poppedUntil(_state, predicate),
    steps: _redirects.toRemainingRoutes(_state),
    kind: NavigationKind.popUntil,
    commit: (target) => _popUntilDialogs.closeAfter(
      _controller.commit(target, kind: NavigationKind.popUntil),
    ),
  );

  /// See `TypedRouter.replace`.
  Future<T?> replace<T>(TypedRoute<T> route) => _forward.navigateWithNew(
    route,
    (planned, pendingResult) =>
        _planner.withTopUpdated(_state, planned, pendingResult: pendingResult),
    NavigationKind.replace,
  );

  /// See `TypedRouter.pushReplacement`.
  Future<T?> pushReplacement<T>(TypedRoute<T> route) =>
      _forward.navigateWithNew(
        route,
        (planned, pendingResult) => _planner.withTopReplaced(
          _state,
          planned,
          pendingResult: pendingResult,
        ),
        NavigationKind.pushReplacement,
      );

  /// See `TypedRouter.pushAndRemoveUntil`.
  Future<T?> pushAndRemoveUntil<T>(
    TypedRoute<T> route,
    RoutePredicate predicate,
  ) => _forward.navigateWithNew(
    route,
    (planned, pendingResult) => _planner.pushedAfterPoppingUntil(
      _state,
      planned,
      predicate,
      pendingResult: pendingResult,
    ),
    NavigationKind.pushAndRemoveUntil,
  );

  String get _nothingToPop => _state.error == null
      ? 'Nothing to pop: the stack has one entry. Check canPop or use go.'
      : 'Nothing to pop: the error screen is shown because the redirects '
            'failed. Use go, or refresh once they pass.';
}
