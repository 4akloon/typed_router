import 'package:flutter/foundation.dart';
import 'package:typed_router/src/observer/navigation_kind.dart';
import 'package:typed_router/src/route/typed_route.dart';

// Warnings are debug-only; a node without a name is named by its route type,
// readable there (.claude/rules/errors-and-nulls.md).
// ignore_for_file: avoid_type_to_string

/// Something in the route tree, a route or the app's navigation that looks
/// wrong, heard by `TypedRouterObserver.didWarn` in debug builds only.
///
/// {@category observers}
@immutable
sealed class RouterWarning {
  const RouterWarning();
}

/// A navigation was asked for while widgets build; the router applies it
/// after the frame.
///
/// {@category observers}
class NavigationDuringBuildWarning extends RouterWarning {
  /// Creates the warning for a navigation by [kind].
  const NavigationDuringBuildWarning(this.kind);

  /// The navigation asked for.
  final NavigationKind kind;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other.runtimeType == runtimeType &&
          other is NavigationDuringBuildWarning &&
          other.kind == kind;

  @override
  int get hashCode => kind.hashCode;

  @override
  String toString() =>
      'NavigationDuringBuildWarning(${kind.name}): navigate from a callback, '
      'or schedule it with addPostFrameCallback.';
}

/// A `RouteNode` has no `name`: observers and analytics see its pages
/// unnamed.
///
/// {@category observers}
class UnnamedNodeWarning extends RouterWarning {
  /// Creates the warning for the node of [routeType].
  const UnnamedNodeWarning(this.routeType);

  /// The route type of the node.
  final Type routeType;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other.runtimeType == runtimeType &&
          other is UnnamedNodeWarning &&
          other.routeType == routeType;

  @override
  int get hashCode => routeType.hashCode;

  @override
  String toString() =>
      'UnnamedNodeWarning: the RouteNode<$routeType> has no name.';
}

/// A field of [route] is a closure, a `List`, a `Set` or a `Map`, which
/// compare by identity: equal routes of its type are then not equal, so
/// every `go` builds a new page and a redirect that returns a copy never
/// lets it through. A `const` collection or a static function compares
/// equal and may be fine. Heard once per route type.
///
/// {@category observers}
class FieldWithoutValueEqualityWarning extends RouterWarning {
  /// Creates the warning for the field at [index] of [route], holding
  /// [value].
  const FieldWithoutValueEqualityWarning(this.route, this.index, this.value);

  /// The route.
  final TypedRoute<Object?> route;

  /// The index of the field in `route.fields`.
  final int index;

  /// The field.
  final Object? value;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other.runtimeType == runtimeType &&
          other is FieldWithoutValueEqualityWarning &&
          other.route == route &&
          other.index == index &&
          other.value == value;

  @override
  int get hashCode => Object.hash(route, index, value);

  @override
  String toString() =>
      'FieldWithoutValueEqualityWarning: field $index of $route '
      '(${value.runtimeType}) has no value equality; keep it out of fields.';
}

/// A navigator removed the router's only page by itself
/// (`Navigator.pop(context)` on it, or `Navigator.pushReplacement` with a
/// route without a page), which would leave no page: an error of the app.
/// The page stays, made anew, and the push awaiting it keeps waiting; a
/// replacing route is closed. Use `Navigator.maybePop`, or check
/// `Navigator.canPop` first; push a route over the page instead of
/// replacing it.
///
/// {@category observers}
class LastPagePopWarning extends RouterWarning {
  /// Creates the warning for the page showing [route].
  const LastPagePopWarning(this.route);

  /// The route on top of the popped page (for a shell's or tabs' page, the
  /// route on top inside it).
  final TypedRoute<Object?> route;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other.runtimeType == runtimeType &&
          other is LastPagePopWarning &&
          other.route == route;

  @override
  int get hashCode => route.hashCode;

  @override
  String toString() =>
      'LastPagePopWarning: a navigator removed the last page, showing $route '
      '(a pop, or a replacement with a route without a page); '
      'use Navigator.maybePop, or check Navigator.canPop first.';
}
