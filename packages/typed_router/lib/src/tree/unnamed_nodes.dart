import 'package:typed_router/src/observer/router_observers.dart';
import 'package:typed_router/src/observer/router_warning.dart';
import 'package:typed_router/src/tree/route_tree.dart';

/// Warns about every `RouteNode` without a `name`, once, when the router is
/// built: observers and analytics would see its pages unnamed. Debug only.
class UnnamedNodes {
  /// Creates the check over [_tree].
  const UnnamedNodes(this._tree);

  final RouteTree _tree;

  /// Warns [observers] about each node without a name. Returns `true`, for
  /// an `assert`.
  bool warn(RouterObservers observers) {
    for (final routeType in _tree.unnamedRouteTypes) {
      observers.didWarn(UnnamedNodeWarning(routeType));
    }
    return true;
  }
}
