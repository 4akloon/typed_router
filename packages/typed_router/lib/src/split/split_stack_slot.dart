import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:typed_router/src/state/navigation_entry.dart';

/// The entries whose page content waits a frame in a split's frame after
/// the split turned into a stack.
///
/// The new stack navigator's pages under the top are covered from their
/// first frame, so Flutter never lays them out; content moved into one under
/// its global key in that same frame would repaint there (a caret, say)
/// with no size. A frame in an `Offstage` (laid out, not painted) first
/// lets it land with nothing to repaint.
class SplitParking extends InheritedWidget {
  /// The parked [entries] above [child].
  SplitParking({
    required List<NavigationEntry> entries,
    required super.child,
    super.key,
  }) : entries = List.unmodifiable(entries);

  /// The parked entries.
  final List<NavigationEntry> entries;

  @override
  bool updateShouldNotify(SplitParking oldWidget) =>
      !listEquals(oldWidget.entries, entries);
}

/// The content of a page of a split's stack: empty while the content waits
/// in the frame ([SplitParking]).
class SplitStackSlot extends StatelessWidget {
  /// The slot of [entry]'s page content [child].
  const SplitStackSlot({required this.entry, required this.child, super.key});

  /// The page's entry.
  final NavigationEntry entry;

  /// The page's content.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final parked =
        context.dependOnInheritedWidgetOfExactType<SplitParking>()?.entries ??
        const [];
    return parked.contains(entry) ? const SizedBox.shrink() : child;
  }
}
