import 'package:typed_router/src/exit/confirmed_navigation.dart';
import 'package:typed_router/src/observer/navigation_kind.dart';
import 'package:typed_router/src/operation/operation_redirects.dart';
import 'package:typed_router/src/result/pending_result.dart';
import 'package:typed_router/src/route/typed_route.dart';
import 'package:typed_router/src/state/typed_router_state.dart';
import 'package:typed_router/src/transaction/navigation_controller.dart';

/// A navigation that shows a new route (`go`, `push`, a tab switch): the
/// candidate goes through the redirects of its new route to
/// [ConfirmedNavigation]; one with a new entry hands back the push awaiting
/// it.
class ForwardNavigation {
  /// Creates the navigation of [_controller]'s state, redirected by
  /// [_redirects] and committed through [_confirmed].
  ForwardNavigation(this._controller, this._confirmed, this._redirects);

  final NavigationController _controller;
  final ConfirmedNavigation _confirmed;
  final OperationRedirects _redirects;

  TypedRouterState get _state => _controller.state;

  /// Navigates to [candidate] by [kind]; a redirect target is planned by
  /// [replan]; [afterwards] runs once the navigation is settled.
  void navigate(
    TypedRouterState candidate,
    TypedRouterState Function(TypedRoute<Object?> redirected) replan,
    NavigationKind kind, {
    void Function()? afterwards,
  }) => _confirmed.navigate(
    candidate,
    steps: _redirects.toNewRoute(_state, replan),
    kind: kind,
    afterwards: afterwards,
  );

  /// Navigates by [kind] to the candidate [plan] builds with a new entry for
  /// [route] that the returned push awaits. When no entry it awaits reaches
  /// the committed state (redirected, failed, refused by `onExit` or
  /// dropped), the push completes with `null`. A redirect target gets an
  /// entry nobody awaits: its result type is not [T].
  Future<T?> navigateWithNew<T>(
    TypedRoute<T> route,
    TypedRouterState Function(
      TypedRoute<Object?> route,
      PendingResult<Object?>? pendingResult,
    )
    plan,
    NavigationKind kind,
  ) {
    final pendingResult = PendingResult<T>();
    navigate(
      plan(route, pendingResult),
      (redirected) => plan(redirected, null),
      kind,
      afterwards: () {
        if (!_state.entries.any((entry) => entry.completes(pendingResult))) {
          pendingResult.complete();
        }
      },
    );
    return pendingResult.future;
  }
}
