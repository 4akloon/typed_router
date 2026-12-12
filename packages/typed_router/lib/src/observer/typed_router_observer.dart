import 'package:typed_router/src/observer/navigation_change.dart';
import 'package:typed_router/src/observer/navigation_failure.dart';
import 'package:typed_router/src/observer/router_warning.dart';

/// Hears what the router does: every change of its state, every failed
/// navigation and, in debug builds, warnings about the route tree and the
/// routes. The router's counterpart of `NavigatorObserver`: extend it and
/// override what you need; pass it to `TypedRouter(routerObservers:)`.
///
/// An observer that throws is reported through `FlutterError.reportError`;
/// the other observers and the router's listeners still hear. An observer
/// may navigate, as a listener of the router may.
///
/// ```dart
/// class AnalyticsObserver extends TypedRouterObserver {
///   AnalyticsObserver(this._router);
///
///   // The router is made with this observer, so it comes later.
///   final TypedRouter Function() _router;
///
///   @override
///   void didNavigate(NavigationChange change) {
///     if (change.kind.isReturn) return;
///     analytics.screen(_router().nameOf(change.next.top));
///   }
///
///   @override
///   void didFail(NavigationFailure failure) =>
///       crashReporter.capture(failure.error, failure.stackTrace);
/// }
/// ```
///
/// {@category observers}
class TypedRouterObserver {
  /// Creates an observer that does nothing until a method is overridden.
  const TypedRouterObserver();

  /// The router committed [change]. Called before the router's listeners
  /// hear it, once per change, in order; after the frame for a change made
  /// while widgets build. Not called for a change that only gives the pages
  /// equal routes anew (`go` to an equal route), which the listeners still
  /// hear.
  void didNavigate(NavigationChange change) {}

  /// A navigation failed and the state stayed as it was; also reported
  /// through `FlutterError.reportError`.
  void didFail(NavigationFailure failure) {}

  /// Something in the tree, a route or the app's navigation looks wrong.
  /// Debug builds only.
  void didWarn(RouterWarning warning) {}
}
