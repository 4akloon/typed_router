import 'package:flutter/widgets.dart';

/// The routes without a page (a dialog, a bottom sheet, a route pushed with
/// `Navigator.push`) of each nested navigator, so they can be closed when
/// the navigator leaves with its level.
///
/// `NavigatorState` lists none of its routes, and such a route may stand
/// under a page pushed after it. Each navigator gets a recorder
/// ([recorder]), made anew on every build; the routes are kept per
/// navigator, and go with it.
class PagelessRoutes {
  final Expando<List<Route<Object?>>> _byNavigator = Expando('pageless routes');

  /// An observer for one nested navigator that records its routes without
  /// a page.
  NavigatorObserver recorder() => _PagelessRouteRecorder(this);

  /// Removes every route without a page from [navigator], the last pushed
  /// first: each completes with `null`, and the navigator's observers hear
  /// `didRemove`. Pages stay.
  void closeIn(NavigatorState navigator) {
    final routes = _byNavigator[navigator] ?? const [];
    for (final route in routes.reversed.toList()) {
      // A route removed while the navigator was inactive (moved by its
      // GlobalKey) went unheard.
      if (route.isActive) navigator.removeRoute(route);
    }
  }

  /// Whether a route without a page is open in [navigator].
  bool anyIn(NavigatorState navigator) =>
      (_byNavigator[navigator] ?? const []).any((route) => route.isActive);

  void _add(NavigatorState navigator, Route<Object?> route) {
    if (route.settings is Page<Object?>) return;
    (_byNavigator[navigator] ??= []).add(route);
  }

  void _forget(NavigatorState navigator, Route<Object?> route) =>
      _byNavigator[navigator]?.remove(route);

  void _replace(
    NavigatorState navigator,
    Route<Object?> old,
    Route<Object?> replacement,
  ) {
    final routes = _byNavigator[navigator] ?? const [];
    final index = routes.indexOf(old);
    if (index < 0) return _add(navigator, replacement);
    routes.removeAt(index);
    if (replacement.settings is! Page<Object?>) {
      routes.insert(index, replacement);
    }
  }
}

/// Tells [PagelessRoutes] what its navigator pushes and removes.
class _PagelessRouteRecorder extends NavigatorObserver {
  _PagelessRouteRecorder(this._routes);

  final PagelessRoutes _routes;

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _record((navigator) => _routes._add(navigator, route));

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _record((navigator) => _routes._forget(navigator, route));

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _record((navigator) => _routes._forget(navigator, route));

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) =>
      _record((navigator) {
        if ((oldRoute, newRoute) case (final old?, final replacement?)) {
          _routes._replace(navigator, old, replacement);
        }
      });

  void _record(void Function(NavigatorState navigator) change) {
    if (navigator case final navigator?) change(navigator);
  }
}
