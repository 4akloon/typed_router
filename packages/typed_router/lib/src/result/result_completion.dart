import 'package:typed_router/src/state/navigation_entry.dart';
import 'package:typed_router/src/state/typed_router_state.dart';
import 'package:typed_router/src/transaction/entry_lifecycle.dart';

/// Completes the pushes of entries that leave the state, and of every
/// entry when the router is disposed.
class ResultCompletion implements EntryLifecycle {
  /// Creates the lifecycle the router uses.
  const ResultCompletion();

  /// An entry made anew in its place ([NavigationEntry.renewed]) still
  /// awaits the push: it completes when that one leaves.
  @override
  void entriesLeft(List<NavigationEntry> left, TypedRouterState remains) =>
      _leave([
        for (final entry in left)
          if (!remains.allEntries.any(entry.awaitsSameAs)) entry,
      ]);

  @override
  void stackDisposed(List<NavigationEntry> entries) => _leave(entries);

  void _leave(List<NavigationEntry> entries) {
    for (final entry in entries) {
      entry.leave();
    }
  }
}
