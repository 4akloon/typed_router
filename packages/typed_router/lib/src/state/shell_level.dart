import 'package:flutter/widgets.dart';
import 'package:typed_router/src/state/typed_router_state.dart';
import 'package:typed_router/src/tree/navigator_slot.dart';
import 'package:typed_router/src/tree/nesting.dart';
import 'package:typed_router/src/tree/tree_node.dart';

part 'branch_entry.dart';
part 'shell_entry.dart';
part 'split_entry.dart';
part 'tabs_entry.dart';

/// One level of navigators a stack entry stands in: an instance of a shell
/// ([ShellEntry]), of a split ([SplitEntry]) or one branch of an instance of
/// tabs ([BranchEntry]). Every level has a navigator of its own.
///
/// Compared by identity: the same level object is the same navigator.
/// Internal: not exported.
sealed class ShellLevel {
  ShellLevel();

  /// The key of this level's navigator.
  final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

  /// The slot the tree gives this level's navigator, or `null`.
  NavigatorSlot? get slot;

  /// The key of the navigator of the column this level stands in, on top
  /// of a split side by side.
  final GlobalKey<NavigatorState> columnNavigatorKey =
      GlobalKey<NavigatorState>();

  /// The navigator of this level in [state] that holds its top page: its
  /// own navigator; a split side by side, the navigator of the column on
  /// top.
  NavigatorState? navigatorIn(TypedRouterState state) =>
      navigatorKey.currentState;

  WeakReference<ModalRoute<Object?>>? _pageRoute;

  /// A cache the widgets write ([showsIn]), not part of the state's value.
  ///
  /// Whether the page holding this level's navigator is the current route
  /// of its own navigator, as last seen while the navigator was in the
  /// tree. Read without looking up the tree: the router asks it while a
  /// frame moves the navigator under its global key.
  bool get isPageCurrent => _pageRoute?.target?.isCurrent ?? false;

  /// How the page holding this level's navigator answers a pop, as last
  /// seen; `null` before its navigator was built.
  RoutePopDisposition? get pagePopDisposition =>
      _pageRoute?.target?.popDisposition;

  /// Records [route], the page holding this level's navigator; called by
  /// the widget around the navigator whenever that page changes. Held
  /// weakly: a state the app keeps does not keep a closed route alive.
  void showsIn(ModalRoute<Object?>? route) =>
      _pageRoute = route == null ? null : WeakReference(route);

  /// Whether this level is an instance of [nesting] from the tree.
  bool isInstanceOf(Nesting nesting);

  /// The same level of [nesting] where this one can stand for it: this
  /// level itself when it is an instance of [nesting], the branch of
  /// [nesting] in this level's tabs when it is another branch of the same
  /// tabs; `null` otherwise.
  ShellLevel? takenOverFor(Nesting nesting);
}
