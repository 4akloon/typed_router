import 'package:flutter/widgets.dart';
import 'package:typed_router/src/route/typed_route.dart';

/// A column of a `SplitShellNode` on screen, for its builder: lay out
/// [child], sized by what [route] is (`column.route is WideColumn`).
///
/// Put each [child] in the tree exactly once: it holds a global key.
/// Compared by identity: a column is rebuilt with each layout.
/// Experimental until 1.0.
sealed class SplitColumn {
  const SplitColumn({required this.route, required this.child});

  /// The route of this column's page, or of the level whose placeholder
  /// this is.
  final TypedRoute<Object?> route;

  /// What the column shows.
  final Widget child;
}

/// A page of the split's stack; the rightmost holds the split's navigator.
class RouteColumn extends SplitColumn {
  /// The column of [route]'s page.
  const RouteColumn({required super.route, required super.child});

  @override
  String toString() => 'RouteColumn($route)';
}

/// The placeholder of [route]'s level, next to it while it is on top.
class PlaceholderColumn extends SplitColumn {
  /// The column of the placeholder of [route]'s level.
  const PlaceholderColumn({required super.route, required super.child});

  @override
  String toString() => 'PlaceholderColumn($route)';
}
