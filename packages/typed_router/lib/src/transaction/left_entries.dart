import 'package:typed_router/src/state/entry_continuity.dart';
import 'package:typed_router/src/state/navigation_entry.dart';
import 'package:typed_router/src/state/typed_router_state.dart';

/// Finds the entries that left the stack between two states: on screen or in a
/// kept branch stack before, nowhere after. Compared by the entries'
/// continuity: an entry that only got its route anew did not leave.
class LeftEntries {
  /// Creates the comparison.
  const LeftEntries();

  /// The entries of [previous] that [next] does not hold.
  List<NavigationEntry> between(
    TypedRouterState previous,
    TypedRouterState next,
  ) {
    final kept = _continuities(next);
    return List.unmodifiable(
      previous.allEntries.where((entry) => !kept.contains(entry.continuity)),
    );
  }

  /// The entries of [previous]'s stack on screen that [next] does not hold,
  /// from the top down. Entries of branches not on screen are left out.
  List<NavigationEntry> fromScreen(
    TypedRouterState previous,
    TypedRouterState next,
  ) {
    final kept = _continuities(next);
    return List.unmodifiable(
      previous.entries.reversed.where(
        (entry) => !kept.contains(entry.continuity),
      ),
    );
  }

  Set<EntryContinuity> _continuities(TypedRouterState state) => {
    for (final entry in state.allEntries) entry.continuity,
  };
}
