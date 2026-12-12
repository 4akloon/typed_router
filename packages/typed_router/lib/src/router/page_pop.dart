import 'package:flutter/widgets.dart';
import 'package:typed_router/src/observer/navigation_kind.dart';
import 'package:typed_router/src/state/typed_router_state.dart';
import 'package:typed_router/src/transaction/navigation_controller.dart';

/// Commits a `pop` of the state's top page through the navigator that shows
/// it, as `Navigator.pop` and go_router's `pop` do: the page leaves the
/// navigator at once, so `canPop`, `isCurrent`, observers and a dialog shown
/// right after see the page below.
///
/// The page that leaves is the top page's own, or, when the top page is
/// the only page of its navigator (a shell's or a tab's), the page of the
/// level around it, which leaves with it. The navigator reports the
/// removal (`onDidRemovePage`), which changes the state. The top page's
/// gate keeps the result of its own page; for the level's page, which has
/// no gate of the top page, the result is kept before the pop. A page that
/// closes something of its own instead (a drawer opened while `onExit` was
/// asked) stays, with no result kept. A top page the navigator does not
/// show yet (pushed in this frame), or one under something else, leaves
/// the state directly.
class PagePop {
  /// Creates the pop over the root navigator [_root] gives (`null` while
  /// the router is not shown), committing through [_controller] when the
  /// navigator cannot take the page off.
  PagePop(this._root, this._controller);

  final NavigatorState? Function() _root;
  final NavigationController _controller;

  /// Shows [target], the state without the top page, popping the top page
  /// with [result].
  void popTo(TypedRouterState target, Object? result) {
    final top = _controller.state.entries.last;
    switch (_leavingRoute()) {
      case (
        ModalRoute<Object?>(:final navigator?) && final route,
        isOwn: final isOwn,
      ):
        // The level's page leaves with the top page, whose gate hears no
        // pop; a page that closes something of its own stays.
        if (!isOwn && !route.willHandlePopInternally) top.recordResult(result);
        _controller.labelled(NavigationKind.pop, () => navigator.pop(result));
      case _:
        top.recordResult(result);
        _controller.commit(target, kind: NavigationKind.pop);
    }
  }

  /// The current route whose pop takes the top page off the screen, and
  /// whether it is the top page's own; `null` when there is none.
  (ModalRoute<Object?>, {bool isOwn})? _leavingRoute() {
    final state = _controller.state;
    // Not shown: nothing is on screen (and, in a plain test, no binding for
    // a GlobalKey to ask).
    if (_root() == null || state.error != null) return null;
    var context = state.entries.last.screenKey.currentContext;
    var isOwn = true;
    while (context != null) {
      final route = ModalRoute.of(context);
      if (route == null || !route.isCurrent) return null;
      if (route.navigator?.canPop() ?? false) return (route, isOwn: isOwn);
      context = route.navigator?.context;
      isOwn = false;
    }
    return null;
  }
}
