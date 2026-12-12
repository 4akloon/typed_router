import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:typed_router/src/exit/exit_questions.dart';
import 'package:typed_router/src/observer/navigation_kind.dart';
import 'package:typed_router/src/redirect/stack_recheck.dart';
import 'package:typed_router/src/state/typed_router_state.dart';
import 'package:typed_router/src/transaction/navigation_controller.dart';
import 'package:typed_router/src/transaction/navigation_step.dart';
import 'package:typed_router/src/transaction/transaction_outcome.dart';

/// Commits an operation's navigation once the pages it removes from the screen
/// agree to leave (`onExit`): at once when every answer is a `bool`, else when
/// the answers come.
///
/// One navigation waits at a time. Any other change to the state drops it: a
/// newer navigation that commits or waits in turn, a re-check of the stack, a
/// page popped outside the router, `dispose`. A newer navigation that changes
/// nothing (or is refused at once) leaves it waiting. A dropped one never
/// commits, whatever its hooks answer later; nor does one whose state changed
/// while its hooks were asked (a re-check a hook started).
class ConfirmedNavigation {
  /// Creates the navigation that commits through [_controller] after
  /// [_questions] agree; [_recheck] checks the stack after a navigation that
  /// waited commits.
  ConfirmedNavigation(this._controller, this._questions, this._recheck) {
    _controller.addListener(_drop);
  }

  final NavigationController _controller;
  final ExitQuestions _questions;
  final StackRecheck _recheck;
  _WaitingNavigation? _waiting;

  /// Runs [candidate] through [steps], asks the pages that would leave, and
  /// commits, as a change by [kind]; [afterwards] runs once the navigation
  /// committed, was refused,
  /// failed or was dropped. [commit] shows the settled state; by default the
  /// controller commits it, a pop keeps its result and commits it, or takes
  /// the page off through its navigator.
  ///
  /// Navigating from inside an `onExit` call throws [FlutterError], which
  /// the call reports as the hook's failure.
  void navigate(
    TypedRouterState candidate, {
    List<NavigationStep> steps = const [],
    required NavigationKind kind,
    void Function()? afterwards,
    void Function(TypedRouterState target)? commit,
  }) {
    // A real check, not an assert: in release the navigation would ask the
    // same onExit again, which navigates again, without end.
    if (_questions.isAsking) {
      throw FlutterError(
        'onExit navigated. Return false and navigate after it, or navigate '
        'after an await.',
      );
    }
    final current = _controller.state;
    final outcome = _controller.planned(candidate, steps: steps, kind: kind);
    if (outcome is! TransactionPlanned) return afterwards?.call();
    final waiting = _WaitingNavigation(
      current,
      outcome.state,
      afterwards,
      commit ?? (target) => _controller.commit(target, kind: kind),
    );
    switch (_questions.mayLeave(current, outcome.state, kind)) {
      case final bool mayLeave:
        // A commit notifies, and the listener drops an older waiting one.
        if (mayLeave) _commit(waiting);
        waiting.afterwards?.call();
      case final Future<bool> later:
        _drop();
        _waiting = waiting;
        unawaited(
          later.then((mayLeave) {
            if (!identical(_waiting, waiting)) return;
            _waiting = null;
            if (mayLeave) _commitAfterWaiting(waiting);
            waiting.afterwards?.call();
          }),
        );
    }
  }

  /// Drops the waiting navigation; called before the router is disposed.
  void dispose() => _drop();

  // A hook may change the state while it is asked, before this navigation
  // waits: a re-check it starts commits through the controller and wins.
  void _commit(_WaitingNavigation waiting) {
    if (!identical(_controller.state, waiting.from)) return;
    waiting.commit(waiting.target);
  }

  // The redirects ran when the navigation was asked for; the session may have
  // changed while it waited without changing the stack then shown, so the
  // guard checks the stack again, as refresh() does.
  void _commitAfterWaiting(_WaitingNavigation waiting) {
    _commit(waiting);
    _recheck.recheck();
  }

  void _drop() {
    final dropped = _waiting;
    _waiting = null;
    dropped?.afterwards?.call();
  }
}

/// A navigation waiting for its `onExit` answers.
class _WaitingNavigation {
  _WaitingNavigation(this.from, this.target, this.afterwards, this.commit);

  final TypedRouterState from;
  final TypedRouterState target;
  final void Function()? afterwards;
  final void Function(TypedRouterState target) commit;
}
