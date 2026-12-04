import 'package:flutter/foundation.dart';
import 'package:typed_router/src/state/page_identity.dart';

/// What a page of a split's column navigator is, as its key: the route's
/// own page, or the blank page under it. Compared by the entry's page.
sealed class SplitColumnKey {
  const SplitColumnKey(this.page);

  /// The identity of the entry's page.
  final PageIdentity page;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other.runtimeType == runtimeType &&
          other is SplitColumnKey &&
          identical(other.page, page);

  @override
  int get hashCode => Object.hash(runtimeType, identityHashCode(page));
}

/// The page of the column's route; popping it closes the column and every
/// column right of it.
class ColumnRouteKey extends SplitColumnKey {
  /// The key of the route page of [page]'s column.
  const ColumnRouteKey(super.page);

  @override
  String toString() => 'ColumnRouteKey($page)';
}

/// The blank page under a column's route, so the route can pop; it shows
/// the placeholder of the level to its left.
class ColumnBlankKey extends SplitColumnKey {
  /// The key of the blank page of [page]'s column.
  const ColumnBlankKey(super.page);

  @override
  String toString() => 'ColumnBlankKey($page)';
}

/// The key of a page of a column navigator.
typedef SplitColumnPageKey = ValueKey<SplitColumnKey>;
