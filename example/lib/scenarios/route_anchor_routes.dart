// The routes and the anchor value of the RouteAnchor scenario.

import 'package:typed_router/typed_router.dart';

/// A place in the UI: a page and an element on it.
class Place {
  const Place(this.page, [this.element]);

  final String page;
  final String? element;

  @override
  bool operator ==(Object other) =>
      other.runtimeType == runtimeType &&
      other is Place &&
      other.page == page &&
      other.element == element;

  @override
  int get hashCode => Object.hash(page, element);

  @override
  String toString() => element == null ? page : '$page / $element';
}

class HomeRoute extends TypedRoute<void> {
  const HomeRoute();

  @override
  List<Object?> get fields => const [];
}

class OfferRoute extends TypedRoute<void> {
  const OfferRoute(this.number);

  final int number;

  @override
  List<Object?> get fields => [number];
}
