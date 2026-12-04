import 'package:flutter/widgets.dart';
import 'package:typed_router/src/split/split_column_key.dart';

/// Hands the app's observers the events of a split's column navigator
/// without its blank page, which is only there so the column's route can
/// pop: the app hears its own pages, as in a stack.
class SplitColumnObservers extends NavigatorObserver {
  /// Relays to [_observers].
  SplitColumnObservers(this._observers);

  final List<NavigatorObserver> _observers;

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (_isBlank(route)) return;
    for (final observer in _observers) {
      observer.didPush(route, _orNull(previousRoute));
    }
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (_isBlank(route)) return;
    for (final observer in _observers) {
      observer.didPop(route, _orNull(previousRoute));
    }
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (_isBlank(route)) return;
    for (final observer in _observers) {
      observer.didRemove(route, _orNull(previousRoute));
    }
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    if (newRoute != null && _isBlank(newRoute)) return;
    for (final observer in _observers) {
      observer.didReplace(newRoute: newRoute, oldRoute: _orNull(oldRoute));
    }
  }

  @override
  void didChangeTop(Route<dynamic> topRoute, Route<dynamic>? previousTopRoute) {
    if (_isBlank(topRoute)) return;
    for (final observer in _observers) {
      observer.didChangeTop(topRoute, _orNull(previousTopRoute));
    }
  }

  @override
  void didStartUserGesture(
    Route<dynamic> route,
    Route<dynamic>? previousRoute,
  ) {
    for (final observer in _observers) {
      observer.didStartUserGesture(route, _orNull(previousRoute));
    }
  }

  @override
  void didStopUserGesture() {
    for (final observer in _observers) {
      observer.didStopUserGesture();
    }
  }

  Route<dynamic>? _orNull(Route<dynamic>? route) =>
      route == null || _isBlank(route) ? null : route;

  bool _isBlank(Route<dynamic> route) => switch (route.settings) {
    Page<Object?>(key: ValueKey<SplitColumnKey>(value: ColumnBlankKey())) =>
      true,
    _ => false,
  };
}
