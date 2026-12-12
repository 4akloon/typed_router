import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// The mark of the place the route around `context` was opened from: the
/// `RouteAnchor` above the call that opened it, or the value given to
/// `TypedRouter.anchoredAt`.
///
/// The router and Flutter's dialogs put it over what they open; the app
/// reads it with [maybeOf]. It is not passed on: a route opened from this
/// one gets this route's anchors, not its referrer. Put one up in a widget
/// test to show a screen opened from a place:
///
/// ```dart
/// await tester.pumpWidget(
///   RouteReferrer<Place>(
///     value: const Place(page: 'home'),
///     child: const ImageBuilderScreen(),
///   ),
/// );
/// ```
///
/// Use the widget as it is: [maybeOf] does not find a subclass.
///
/// {@category navigation}
class RouteReferrer<T extends Object> extends InheritedWidget {
  /// Puts [value] above [child] as the place it was opened from.
  const RouteReferrer({required this.value, required super.child, super.key});

  /// The mark of the place the route was opened from.
  final T value;

  /// The [value] of the nearest [RouteReferrer] of [T] above [context], or
  /// `null`; [context] rebuilds when it changes.
  static T? maybeOf<T extends Object>(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<RouteReferrer<T>>()?.value;

  /// Whether [value] changed.
  @override
  bool updateShouldNotify(RouteReferrer<T> oldWidget) =>
      oldWidget.value != value;

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties.add(DiagnosticsProperty<T>('value', value));
  }
}
