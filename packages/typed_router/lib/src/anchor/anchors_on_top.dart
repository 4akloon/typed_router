import 'package:typed_router/src/anchor/captured_anchors.dart';
import 'package:typed_router/src/state/navigation_entry.dart';
import 'package:typed_router/src/state/typed_router_state.dart';

/// Gives the anchors of a navigation's call to the page it opens: the new
/// top entry, and only a new one.
///
/// An entry the navigation kept (`go` to the routes on screen, a route
/// back on screen from a kept branch) keeps the anchors it was opened with;
/// the ancestors `go` builds under the top get none.
class AnchorsOnTop {
  /// Creates the rule.
  const AnchorsOnTop();

  /// [target], which the navigation from [previous] settled on, with
  /// [anchors] on its top entry when that entry is new.
  TypedRouterState applied(
    TypedRouterState previous,
    TypedRouterState target,
    CapturedAnchors anchors,
  ) {
    final top = target.entries.last;
    if (anchors == CapturedAnchors.none ||
        previous.allEntries.any(top.continues)) {
      return target;
    }
    return target.showing([
      ...target.entries.take(target.entries.length - 1),
      NavigationEntry.withAnchors(top, anchors),
    ]);
  }
}
