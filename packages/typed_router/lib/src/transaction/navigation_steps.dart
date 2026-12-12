import 'package:flutter/foundation.dart';
import 'package:typed_router/src/observer/navigation_kind.dart';
import 'package:typed_router/src/observer/router_observers.dart';
import 'package:typed_router/src/state/typed_router_state.dart';
import 'package:typed_router/src/transaction/navigation_step.dart';
import 'package:typed_router/src/transaction/navigation_transaction.dart';
import 'package:typed_router/src/transaction/step_failure_report.dart';
import 'package:typed_router/src/transaction/transaction_outcome.dart';

/// Runs a navigation's steps (its redirects) over a candidate: the state they
/// settle on, or the failure of a step, reported and told to the observers.
class NavigationSteps {
  /// Creates the steps whose failures [observers] hear.
  NavigationSteps(RouterObservers observers)
    : _failureReport = StepFailureReport(observers);

  final NavigationTransaction _transaction = NavigationTransaction();
  final StepFailureReport _failureReport;

  /// Runs [candidate], a navigation by [kind] from [current], through
  /// [steps]: [TransactionPlanned] with the state they settle on, or
  /// [TransactionFailed]. A step that navigates throws [FlutterError], which
  /// fails it.
  TransactionOutcome planned(
    TypedRouterState current,
    TypedRouterState candidate,
    List<NavigationStep> steps,
    NavigationKind kind,
  ) {
    // A real check, not an assert: in release the navigation would run the
    // same step again, which navigates again, without end.
    if (_transaction.isRunning) {
      throw FlutterError(
        'A navigation step navigated. Return the target state from the step '
        'instead of calling the router.',
      );
    }
    try {
      return TransactionPlanned(_transaction.run(current, candidate, steps));
    } catch (error, stackTrace) {
      // The one place that catches whatever a user step throws, reports it and
      // leaves the state unchanged (.claude/rules/errors-and-nulls.md).
      _failureReport.report(error, stackTrace, candidate, kind);
      return TransactionFailed(error, stackTrace);
    }
  }
}
