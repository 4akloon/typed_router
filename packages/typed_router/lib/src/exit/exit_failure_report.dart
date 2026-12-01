import 'package:flutter/foundation.dart';
import 'package:typed_router/src/observer/navigation_failure.dart';
import 'package:typed_router/src/observer/navigation_kind.dart';
import 'package:typed_router/src/observer/router_observers.dart';
import 'package:typed_router/src/route/typed_route.dart';
import 'package:typed_router/src/state/typed_router_state.dart';

/// Reports what an `onExit` threw, naming its page, then tells the
/// observers.
class ExitFailureReport {
  /// Creates the report that also tells [_observers].
  const ExitFailureReport(this._observers);

  final RouterObservers _observers;

  /// Reports [error] with [stackTrace] of the `onExit` of [page] (the
  /// node's description) through [FlutterError.reportError], then as an
  /// [ExitFailure] of [route] on a navigation to [target] by [kind].
  void report(
    Object error,
    StackTrace stackTrace, {
    required String page,
    required TypedRoute<Object?> route,
    required TypedRouterState target,
    required NavigationKind kind,
  }) {
    FlutterError.reportError(
      FlutterErrorDetails(
        exception: error,
        stack: stackTrace,
        library: 'typed_router',
        context: ErrorDescription(
          'while asking onExit of $page (${kind.name} to ${target.top})',
        ),
      ),
    );
    _observers.didFail(
      ExitFailure(
        route: route,
        error: error,
        stackTrace: stackTrace,
        target: target,
        kind: kind,
      ),
    );
  }
}
