import 'package:flutter/foundation.dart';
import 'package:typed_router/src/observer/navigation_change.dart';
import 'package:typed_router/src/observer/navigation_failure.dart';
import 'package:typed_router/src/observer/router_warning.dart';
import 'package:typed_router/src/observer/typed_router_observer.dart';

/// The router's observers, told in order. One that throws is reported, as a
/// listener of a `ChangeNotifier` is, and the others still hear.
class RouterObservers {
  /// Creates the list of [_observers].
  const RouterObservers(this._observers);

  final List<TypedRouterObserver> _observers;

  /// Tells every observer about [change].
  void didNavigate(NavigationChange change) =>
      _tell((observer) => observer.didNavigate(change), 'a change');

  /// Tells every observer about [failure].
  void didFail(NavigationFailure failure) =>
      _tell((observer) => observer.didFail(failure), 'a failure');

  /// Tells every observer about [warning]; call it in debug builds only.
  void didWarn(RouterWarning warning) =>
      _tell((observer) => observer.didWarn(warning), 'a warning');

  void _tell(void Function(TypedRouterObserver observer) tell, String what) {
    for (final observer in _observers) {
      try {
        tell(observer);
      } catch (error, stackTrace) {
        // The app's observer, as a listener of a ChangeNotifier: reported, and
        // the others still hear (.claude/rules/errors-and-nulls.md).
        FlutterError.reportError(
          FlutterErrorDetails(
            exception: error,
            stack: stackTrace,
            library: 'typed_router',
            context: ErrorDescription('while telling an observer of $what'),
          ),
        );
      }
    }
  }
}
