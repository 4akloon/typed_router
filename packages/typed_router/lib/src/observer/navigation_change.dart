import 'package:flutter/foundation.dart';
import 'package:typed_router/src/observer/navigation_kind.dart';
import 'package:typed_router/src/state/typed_router_state.dart';

/// One change of the router's state, from [previous] to [next] by [kind]:
/// what a `TypedRouterObserver` hears. Experimental until 1.0.
///
/// ```dart
/// @override
/// void didNavigate(NavigationChange change) {
///   if (change.kind.isReturn) return;
///   analytics.navigated(from: change.previous.top, to: change.next.top);
/// }
/// ```
///
/// {@category observers}
@immutable
class NavigationChange {
  /// Creates the change from [previous] to [next] by [kind].
  const NavigationChange({
    required this.previous,
    required this.next,
    required this.kind,
  });

  /// The state before the change.
  final TypedRouterState previous;

  /// The state after the change: `router.state` when observers hear it.
  final TypedRouterState next;

  /// What made the change.
  final NavigationKind kind;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other.runtimeType == runtimeType &&
          other is NavigationChange &&
          other.previous == previous &&
          other.next == next &&
          other.kind == kind;

  @override
  int get hashCode => Object.hash(previous, next, kind);

  @override
  String toString() => 'NavigationChange(${kind.name}: $previous → $next)';
}
