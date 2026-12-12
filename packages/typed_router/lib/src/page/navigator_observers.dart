import 'package:flutter/widgets.dart';
import 'package:typed_router/src/page/root_observer_relay.dart';
import 'package:typed_router/src/split/split_column_observers.dart';
import 'package:typed_router/src/transaction/pageless_routes.dart';

/// The observers of every navigator of one router: the app's on the root
/// navigator, and on each nested one a [RootObserverRelay] of its own to them
/// (Flutter attaches an observer to one navigator only) and a recorder of
/// its [PagelessRoutes]. New ones on every build are harmless: a navigator
/// detaches its old observers before it attaches the new ones, as
/// go_router's merged observer is made anew on every build.
class NavigatorObservers {
  /// Creates the observers around the app's [observers], recording the
  /// nested navigators' routes without a page in [_pagelessRoutes].
  NavigatorObservers(List<NavigatorObserver> observers, this._pagelessRoutes)
    : root = List.unmodifiable(observers);

  final PagelessRoutes _pagelessRoutes;

  /// The observers of the root navigator.
  final List<NavigatorObserver> root;

  /// The observers of a nested navigator: a recorder of its routes without
  /// a page, and a relay of its own to the root's, when the root has any.
  List<NavigatorObserver> nested() => [
    _pagelessRoutes.recorder(),
    if (root.isNotEmpty) RootObserverRelay(root),
  ];

  /// The observers of a split's column navigator: [nested]'s, with a relay
  /// that leaves out the column's blank page.
  List<NavigatorObserver> column() => [
    _pagelessRoutes.recorder(),
    if (root.isNotEmpty) SplitColumnObservers(root),
  ];
}
