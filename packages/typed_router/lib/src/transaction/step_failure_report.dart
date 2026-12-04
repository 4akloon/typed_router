import 'package:flutter/foundation.dart';
import 'package:typed_router/src/observer/navigation_failure.dart';
import 'package:typed_router/src/observer/navigation_kind.dart';
import 'package:typed_router/src/observer/router_observers.dart';
import 'package:typed_router/src/state/typed_router_state.dart';

/// Reports what a navigation step (a redirect) threw, naming the route the
/// navigation was going to and its kind, then tells the observers.
class StepFailureReport {
  /// Creates the report that also tells [_observers].
  const StepFailureReport(this._observers);

  final RouterObservers _observers;

  /// Reports [error] with [stackTrace] through [FlutterError.reportError],
  /// then as a [RedirectFailure] of a navigation to [candidate] by [kind].
  void report(
    Object error,
    StackTrace stackTrace,
    TypedRouterState candidate,
    NavigationKind kind,
  ) {
    FlutterError.reportError(
      FlutterErrorDetails(
        exception: error,
        stack: stackTrace,
        library: 'typed_router',
        context: ErrorDescription(
          'while navigating (${kind.name}) to ${candidate.top}',
        ),
      ),
    );
    _observers.didFail(
      RedirectFailure(
        error: error,
        stackTrace: stackTrace,
        target: candidate,
        kind: kind,
      ),
    );
  }
}
