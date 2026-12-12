import 'package:flutter/widgets.dart';
import 'package:typed_router/src/router/root_navigator.dart';
import 'package:typed_router/src/state/navigation_entry.dart';
import 'package:typed_router/src/transaction/frame_phase.dart';
import 'package:typed_router/src/transaction/navigation_controller.dart';
import 'package:typed_router/src/transaction/transaction_outcome.dart';

/// The routes without a page (dialogs, sheets, routes pushed with
/// `Navigator.push`) that `popUntil` closes above the page it keeps, in its
/// navigator and the router's navigators around it, as `Navigator.popUntil`
/// closes them on its way to the route it keeps. Observers hear them popped.
class PopUntilDialogs {
  /// Creates the closing up to [_rootNavigator], over the state of
  /// [_controller]; it waits for the end of a frame through [_framePhase].
  PopUntilDialogs(this._framePhase, this._rootNavigator, this._controller);

  final FramePhase _framePhase;
  final RootNavigator _rootNavigator;
  final NavigationController _controller;

  /// Closes what stood above the kept top page when [outcome] was
  /// committed: at once when the state stayed; after the frame when it
  /// changed, once the pages it removes took what stood on them along.
  /// What the app opened after `popUntil` stays, as after
  /// `Navigator.popUntil`. Nothing when the navigation was refused or
  /// failed, or another one changed the top page meanwhile.
  void closeAfter(TransactionOutcome outcome) {
    // A router not shown has no navigator, and no dialog on it.
    if (_rootNavigator.current == null) return;
    switch (outcome) {
      case TransactionUnchanged():
        for (final level in _levelsAbove(_controller.state.entries.last)) {
          level.close();
        }
      case TransactionCommitted(:final state):
        final top = state.entries.last;
        final levels = _levelsAbove(top);
        _framePhase.afterFrame(() {
          final current = _controller.state;
          if (_rootNavigator.current == null ||
              current.error != null ||
              !current.entries.last.continues(top)) {
            return;
          }
          for (final level in levels) {
            level.closeUnlessCovered();
          }
        });
      case _:
        return;
    }
  }

  /// Each navigator from [entry]'s up to the router's root, with the route
  /// that stays in it and its top route now.
  List<_KeptRoute> _levelsAbove(NavigationEntry entry) {
    final root = _rootNavigator.current;
    final levels = <_KeptRoute>[];
    var context = root == null ? null : entry.screenKey.currentContext;
    while (context != null) {
      final route = ModalRoute.of(context);
      final navigator = route?.navigator;
      if (route == null || navigator == null) break;
      levels.add(_KeptRoute(navigator, route));
      if (navigator == root) break;
      context = navigator.context;
    }
    return levels;
  }
}

/// A route that stays in [navigator], and the route that was on top of it
/// when the navigation was committed.
class _KeptRoute {
  _KeptRoute(this.navigator, this.kept) : topWhenCommitted = _topOf(navigator);

  final NavigatorState navigator;
  final ModalRoute<Object?> kept;
  final Route<Object?>? topWhenCommitted;

  /// Closes everything above [kept].
  void close() {
    if (kept.isActive && !kept.isCurrent) {
      navigator.popUntil((route) => route == kept);
    }
  }

  /// Closes everything above [kept] unless the app opened a route on top
  /// since the commit: one that was on top then and is still there, under
  /// a newer one, stays with it.
  void closeUnlessCovered() {
    final committedTop = topWhenCommitted;
    if (committedTop == null) return;
    if (!committedTop.isActive || _topOf(navigator) == committedTop) close();
  }

  // Navigator has no getter for its top route: popUntil asks the predicate
  // about the top route first and pops nothing when it holds.
  static Route<Object?>? _topOf(NavigatorState navigator) {
    Route<Object?>? top;
    navigator.popUntil((route) {
      top = route;
      return true;
    });
    return top;
  }
}
