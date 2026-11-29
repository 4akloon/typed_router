import 'package:flutter/widgets.dart';
import 'package:typed_router/src/router/navigator_top.dart';

/// The pageless routes (dialogs, sheets) on top of some navigators: whether
/// there are any, and closing them with `null` before the navigators leave
/// the tree, as Flutter cannot move a route to another navigator.
class SplitPagelessRoutes {
  /// The lookup.
  const SplitPagelessRoutes();

  final NavigatorTop _top = const NavigatorTop();

  /// Whether a pageless route is on top of one of [navigators].
  bool anyIn(Iterable<NavigatorState> navigators) =>
      navigators.any(_isPagelessOnTop);

  /// Closes the pageless routes on top of [navigators]; their futures
  /// complete with `null`.
  void closeIn(Iterable<NavigatorState> navigators) {
    for (final navigator in navigators) {
      while (_isPagelessOnTop(navigator)) {
        if (_top.of(navigator) case final top?) navigator.removeRoute(top);
      }
    }
  }

  bool _isPagelessOnTop(NavigatorState navigator) =>
      _top.of(navigator) != null && _top.isPageless(navigator);
}
