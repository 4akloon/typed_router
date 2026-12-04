import 'package:flutter/foundation.dart';
import 'package:typed_router/src/observer/navigation_kind.dart';
import 'package:typed_router/src/route/typed_route.dart';
import 'package:typed_router/src/state/typed_router_state.dart';

/// A navigation that failed; the state stayed as it was. What
/// `TypedRouterObserver.didFail` hears, besides `FlutterError.reportError`.
/// Experimental until 1.0: a new kind of failure may be added.
///
/// {@category observers}
@immutable
sealed class NavigationFailure {
  const NavigationFailure({
    required this.error,
    required this.stackTrace,
    required this.target,
    required this.kind,
  });

  /// What was thrown.
  final Object error;

  /// Where it was thrown.
  final StackTrace stackTrace;

  /// The state the navigation would have shown.
  final TypedRouterState target;

  /// The navigation that failed.
  final NavigationKind kind;
}

/// A redirect threw, or the redirects looped or went on too long (`error` is
/// a `RedirectChainError` then).
///
/// {@category observers}
class RedirectFailure extends NavigationFailure {
  /// Creates the failure of a navigation to [target] by [kind].
  const RedirectFailure({
    required super.error,
    required super.stackTrace,
    required super.target,
    required super.kind,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other.runtimeType == runtimeType &&
          other is RedirectFailure &&
          other.error == error &&
          other.stackTrace == stackTrace &&
          other.target == target &&
          other.kind == kind;

  @override
  int get hashCode => Object.hash(error, stackTrace, target, kind);

  @override
  String toString() => 'RedirectFailure(${kind.name} to ${target.top}: $error)';
}

/// The `onExit` of [route] threw; the navigation was refused.
///
/// {@category observers}
class ExitFailure extends NavigationFailure {
  /// Creates the failure of [route]'s `onExit` on a navigation to [target].
  const ExitFailure({
    required this.route,
    required super.error,
    required super.stackTrace,
    required super.target,
    required super.kind,
  });

  /// The route whose node's `onExit` threw.
  final TypedRoute<Object?> route;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other.runtimeType == runtimeType &&
          other is ExitFailure &&
          other.route == route &&
          other.error == error &&
          other.stackTrace == stackTrace &&
          other.target == target &&
          other.kind == kind;

  @override
  int get hashCode => Object.hash(route, error, stackTrace, target, kind);

  @override
  String toString() => 'ExitFailure(onExit of $route on ${kind.name}: $error)';
}
