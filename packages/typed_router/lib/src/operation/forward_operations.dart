import 'package:typed_router/src/anchor/captured_anchors.dart';
import 'package:typed_router/src/observer/navigation_kind.dart';
import 'package:typed_router/src/operation/forward_navigation.dart';
import 'package:typed_router/src/operation/navigation_planner.dart';
import 'package:typed_router/src/route/typed_route.dart';
import 'package:typed_router/src/state/typed_router_state.dart';
import 'package:typed_router/src/transaction/navigation_controller.dart';

/// The stack operations that open a route: `go`, `push`, `replace`,
/// `pushReplacement` and `pushAndRemoveUntil`. Each asks the planner for
/// the candidate and goes there through [ForwardNavigation]; the page it
/// opens gets the anchors of the call.
class ForwardOperations {
  /// Creates the operations on [_controller]'s state, planned by
  /// [_planner] and carried out by [_forward].
  ForwardOperations(this._controller, this._planner, this._forward);

  final NavigationController _controller;
  final NavigationPlanner _planner;
  final ForwardNavigation _forward;

  TypedRouterState get _state => _controller.state;

  /// See `TypedRouter.go`; the new top page gets [anchors].
  void go(TypedRoute<Object?> route, CapturedAnchors anchors) =>
      _forward.navigate(
        _planner.goTo(_state, route),
        (redirected) => _planner.goTo(_state, redirected),
        NavigationKind.go,
        anchors: anchors,
      );

  /// See `TypedRouter.push`; the new top page gets [anchors].
  Future<T?> push<T>(TypedRoute<T> route, CapturedAnchors anchors) =>
      _forward.navigateWithNew(
        route,
        (planned, pendingResult) =>
            _planner.pushedOnto(_state, planned, pendingResult: pendingResult),
        NavigationKind.push,
        anchors,
      );

  /// See `TypedRouter.replace`; the new top page gets [anchors].
  Future<T?> replace<T>(TypedRoute<T> route, CapturedAnchors anchors) =>
      _forward.navigateWithNew(
        route,
        (planned, pendingResult) => _planner.withTopUpdated(
          _state,
          planned,
          pendingResult: pendingResult,
        ),
        NavigationKind.replace,
        anchors,
      );

  /// See `TypedRouter.pushReplacement`; the new top page gets [anchors].
  Future<T?> pushReplacement<T>(TypedRoute<T> route, CapturedAnchors anchors) =>
      _forward.navigateWithNew(
        route,
        (planned, pendingResult) => _planner.withTopReplaced(
          _state,
          planned,
          pendingResult: pendingResult,
        ),
        NavigationKind.pushReplacement,
        anchors,
      );

  /// See `TypedRouter.pushAndRemoveUntil`; the new top page gets [anchors].
  Future<T?> pushAndRemoveUntil<T>(
    TypedRoute<T> route,
    RoutePredicate predicate,
    CapturedAnchors anchors,
  ) => _forward.navigateWithNew(
    route,
    (planned, pendingResult) => _planner.pushedAfterPoppingUntil(
      _state,
      planned,
      predicate,
      pendingResult: pendingResult,
    ),
    NavigationKind.pushAndRemoveUntil,
    anchors,
  );
}
