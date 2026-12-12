import 'package:flutter/widgets.dart';

/// The identity of a stack entry's page: its key in the navigator and the
/// key of its screen.
///
/// A new entry gets a new one, so the navigator builds a new page. A `replace`
/// in place hands the replaced entry's identity to the new entry, so the
/// navigator updates that page and the screen keeps its state. Compared by
/// identity.
///
/// Internal: not exported.
class PageIdentity {
  /// Keys the screen of the page, so the page of a level can ask how the route
  /// on top answers a pop.
  final GlobalKey screenKey = GlobalKey();

  /// The key of the navigator of this page's column while a split shows
  /// its stack side by side: the column's own page, popped natively.
  final GlobalKey<NavigatorState> columnNavigatorKey =
      GlobalKey<NavigatorState>();

  WeakReference<ModalRoute<Object?>>? _route;

  /// A cache the widgets write ([showsIn]), not part of the state's value.
  ///
  /// How the route showing this page answers a pop, as last seen; `null`
  /// before the page was built. Read without looking up the tree.
  RoutePopDisposition? get popDisposition => _route?.target?.popDisposition;

  /// Records [route], the route showing this page; called by the page's
  /// gate whenever that route changes. Held weakly, as
  /// `ShellLevel.showsIn`.
  void showsIn(ModalRoute<Object?>? route) =>
      _route = route == null ? null : WeakReference(route);

  @override
  String toString() => 'PageIdentity(${identityHashCode(this)})';
}
