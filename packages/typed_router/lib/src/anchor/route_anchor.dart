import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:typed_router/src/anchor/route_referrer.dart';

/// Marks a place in the UI (a page, a section, an element) with [value]:
/// where the user is, and where the routes opened from below it were
/// opened from.
///
/// [maybeOf] reads the nearest mark: where `context` is. A navigation from
/// below takes the nearest [RouteAnchor] of each [T] along: the route it
/// opens reads it through [RouteReferrer.maybeOf]. For one step only: the
/// opened route does not pass its referrer on; to pass it on, it anchors
/// itself with it.
///
/// Carried by `TypedRouter.of(context)` (`push`, `pushReplacement`,
/// `pushAndRemoveUntil`, `replace`, `go`) and, through Flutter, by
/// `showDialog`, `showModalBottomSheet` and `showMenu`. Not by
/// `MaterialPageRoute`, `CupertinoPageRoute`, `PageRouteBuilder` and
/// Cupertino popups, which Flutter gives no context; a route of the app's
/// own carries it with [CapturedThemes] (a recipe in the README). Without
/// a context, use `TypedRouter.anchoredAt`. An anchor above the router's
/// root navigator is seen everywhere and never becomes a referrer.
///
/// ```dart
/// RouteAnchor<Place>(
///   value: const Place(page: 'home', element: 'create'),
///   child: createSection,
/// );
///
/// // Anywhere on the route opened from createSection:
/// RouteAnchor.maybeOf<Place>(context);   // where I am
/// RouteReferrer.maybeOf<Place>(context); // home / create
/// ```
///
/// As with `Theme`, the widget that builds an anchor does not see it:
/// navigate with a context below it.
///
/// [value] describes a place, not data the screen needs: a deep link to
/// the same route shows the same screen without a referrer. [T] is the
/// key: use a value type of the app's own, with `==` and `hashCode`, not
/// `String` or `int`, which another feature may use too. Use the widget as
/// it is: [maybeOf] does not find a subclass.
///
/// {@category navigation}
class RouteAnchor<T extends Object> extends InheritedTheme {
  /// Marks [child] and what it opens with [value].
  const RouteAnchor({required this.value, required super.child, super.key});

  /// The mark of this place.
  final T value;

  /// The [value] of the nearest [RouteAnchor] of [T] above [context], or
  /// `null`; [context] rebuilds when it changes.
  static T? maybeOf<T extends Object>(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<RouteAnchor<T>>()?.value;

  /// This anchor's [value] without its [child]: what a page keeps of the
  /// place it was opened from, so the place's widgets are not kept alive.
  @internal
  RouteAnchor<T> withoutChild() =>
      RouteAnchor<T>(value: value, child: const SizedBox.shrink());

  /// A [RouteReferrer] with [value] over [child]: what a route opened from
  /// below this anchor gets.
  @override
  Widget wrap(BuildContext context, Widget child) =>
      RouteReferrer<T>(value: value, child: child);

  /// Whether [value] changed.
  @override
  bool updateShouldNotify(RouteAnchor<T> oldWidget) => oldWidget.value != value;

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties.add(DiagnosticsProperty<T>('value', value));
  }
}
