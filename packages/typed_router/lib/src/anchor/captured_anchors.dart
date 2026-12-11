import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:typed_router/src/anchor/route_anchor.dart';

/// The [RouteAnchor]s a navigation takes to the route it opens: one per
/// type, the nearest to the call. An immutable value.
///
/// The route shows them as referrers ([wrap]): each anchor's
/// [RouteAnchor.wrap], as `CapturedThemes` does for themes.
///
/// Internal: not exported.
class CapturedAnchors {
  const CapturedAnchors._(this._anchors);

  /// The nearest [RouteAnchor] of each type from [context] up to [until]
  /// (the router's root navigator), as `InheritedTheme.capture`: anchors
  /// above it are seen on every page and are never referrers. Kept without
  /// their children, which the page must not keep alive. Nothing when
  /// [context] is no longer mounted.
  factory CapturedAnchors.from(BuildContext context, {BuildContext? until}) {
    if (!context.mounted) return none;
    final anchors = <RouteAnchor<Object>>[];
    final types = <Type>{};
    context.visitAncestorElements((ancestor) {
      if (ancestor == until) return false;
      if (ancestor.widget case final RouteAnchor<Object> anchor
          when types.add(anchor.runtimeType)) {
        anchors.add(anchor.withoutChild());
      }
      return true;
    });
    return CapturedAnchors._(List.unmodifiable(anchors));
  }

  /// [anchor] alone: a value given without a context.
  CapturedAnchors.only(RouteAnchor<Object> anchor) : _anchors = [anchor];

  /// Nothing to take: a navigation without a context.
  static const none = CapturedAnchors._([]);

  /// Nearest first.
  final List<RouteAnchor<Object>> _anchors;

  /// These anchors with [other]'s instead of those of the same types.
  CapturedAnchors overriddenBy(CapturedAnchors other) {
    final overridden = {
      for (final anchor in other._anchors) anchor.runtimeType,
    };
    return CapturedAnchors._(
      List.unmodifiable([
        ...other._anchors,
        for (final anchor in _anchors)
          if (!overridden.contains(anchor.runtimeType)) anchor,
      ]),
    );
  }

  /// [child] under a referrer of each anchor, the outer one first; [child]
  /// itself when there are none.
  Widget wrap(Widget child) =>
      _anchors.isEmpty ? child : _Referrers(anchors: _anchors, child: child);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other.runtimeType == runtimeType &&
          other is CapturedAnchors &&
          listEquals(other._values, _values);

  @override
  int get hashCode => Object.hashAll(_values);

  @override
  String toString() => 'CapturedAnchors($_values)';

  List<(Type, Object)> get _values => [
    for (final anchor in _anchors) (anchor.runtimeType, anchor.value),
  ];
}

/// The referrers of [anchors] over [child].
class _Referrers extends StatelessWidget {
  const _Referrers({required this.anchors, required this.child});

  final List<RouteAnchor<Object>> anchors;
  final Widget child;

  @override
  Widget build(BuildContext context) => anchors.fold(
    child,
    (wrapped, anchor) => anchor.wrap(context, wrapped),
  );
}
