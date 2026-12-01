import 'package:typed_router/src/observer/router_observers.dart';
import 'package:typed_router/src/observer/router_warning.dart';
import 'package:typed_router/src/route/typed_route.dart';

/// Warns, once per route type, about a field that lacks value equality: a
/// closure, a `List`, a `Set` or a `Map` among a route's `fields`. A type
/// is checked again until it warns: a field may be `null` the first time.
/// Debug only.
class FieldEqualityCheck {
  /// Creates the check that warns [_observers].
  FieldEqualityCheck(this._observers);

  final RouterObservers _observers;
  final Set<Type> _warned = {};

  /// Checks [routes] on the stack. Returns `true`, for an `assert`.
  bool check(Iterable<TypedRoute<Object?>> routes) {
    for (final route in routes) {
      if (_warned.contains(route.runtimeType)) continue;
      for (final (index, value) in route.fields.indexed) {
        if (value is Function ||
            value is List ||
            value is Set ||
            value is Map) {
          _warned.add(route.runtimeType);
          _observers.didWarn(
            FieldWithoutValueEqualityWarning(route, index, value),
          );
          break;
        }
      }
    }
    return true;
  }
}
