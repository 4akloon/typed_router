import 'package:flutter/widgets.dart';
import 'package:typed_router/src/state/navigation_entry.dart';
import 'package:typed_router/src/transaction/frame_phase.dart';

/// The route without a page that replaced the router's only page
/// (`Navigator.pushReplacement` or `Navigator.replace` on it): found while
/// the navigator removes the page, and closed once the page is back, so
/// the navigator holds the router's pages only and back leaves the app
/// from the page again.
class OnlyPageReplacement {
  /// Creates the handling; it closes the route after a frame through
  /// [_framePhase].
  const OnlyPageReplacement(this._framePhase);

  final FramePhase _framePhase;

  /// The route that replaced [page], or `null` when a pop removed it.
  /// [onScreen] is the entry on screen inside the page.
  Route<Object?>? replacing(Page<Object?> page, NavigationEntry onScreen) {
    final route = _routeOf(page, onScreen);
    // A pop makes the page's route leave at once; a replacement keeps it
    // present until the new route has come in.
    final navigator = route?.navigator;
    if (route == null || !route.isActive || navigator == null) return null;
    final top = _topOf(navigator);
    return top == route ? null : top;
  }

  /// Closes [replacing] after the frame that brings the page back, as
  /// `Navigator.removeRoute`: its push completes with `null`.
  void closeAfterFrame(Route<Object?> replacing) => _framePhase.afterFrame(() {
    if (replacing.isActive) replacing.navigator?.removeRoute(replacing);
  });

  ModalRoute<Object?>? _routeOf(Page<Object?> page, NavigationEntry entry) {
    final context = entry.screenKey.currentContext;
    var route = context == null ? null : ModalRoute.of(context);
    while (route != null && route.settings != page) {
      final outer = route.navigator?.context;
      route = outer == null ? null : ModalRoute.of(outer);
    }
    return route;
  }

  // Navigator has no getter for its top route: popUntil asks the predicate
  // about the top route first and pops nothing when it holds.
  Route<Object?>? _topOf(NavigatorState navigator) {
    Route<Object?>? top;
    navigator.popUntil((present) {
      top = present;
      return true;
    });
    return top;
  }
}
