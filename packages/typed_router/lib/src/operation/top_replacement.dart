import 'package:typed_router/src/operation/entry_chain.dart';
import 'package:typed_router/src/operation/go_plan.dart';
import 'package:typed_router/src/operation/in_place_update.dart';
import 'package:typed_router/src/result/pending_result.dart';
import 'package:typed_router/src/route/typed_route.dart';
import 'package:typed_router/src/state/navigation_entry.dart';
import 'package:typed_router/src/state/typed_router_state.dart';

/// Plans `pushReplacement` and `replace`: a route in place of the top entry,
/// pushed onto the entry below, as go_router's; with nothing below, the
/// route's ancestors as `go` builds them. The top entry follows the same rule
/// either way.
class TopReplacement {
  /// Creates the plans: new entries from [_entryChain], ancestors from
  /// [_goPlan], pages updated in place where [_inPlaceUpdate] says so.
  TopReplacement(this._entryChain, this._goPlan, this._inPlaceUpdate);

  final EntryChain _entryChain;
  final GoPlan _goPlan;
  final InPlaceUpdate _inPlaceUpdate;

  /// [current] with [route] in a new page in place of its top entry;
  /// [pendingResult] awaits it.
  TypedRouterState replaced(
    TypedRouterState current,
    TypedRoute<Object?> route, {
    PendingResult<Object?>? pendingResult,
  }) {
    final below = _belowTop(current);
    if (below.isEmpty) {
      // The ancestors as go builds them; the route in a page of its own, even
      // where go would keep the top entry for an equal route.
      // In tabs, the replaced root of a branch stays in its branch's stack,
      // as with go and go_router.
      final went = current.showing(_goPlan.entriesFor(current, route));
      return went.showing([
        ..._belowTop(went),
        NavigationEntry(
          route,
          levels: went.entries.last.levels,
          pendingResult: pendingResult,
        ),
      ]);
    }
    return current.showing([
      ...below,
      _entryChain.entryReplacing(
        below.last.levels,
        current.entries.last.levels,
        route,
        pendingResult: pendingResult,
      ),
    ]);
  }

  /// [current] with [route] shown in the top entry's page where that page
  /// can show it; else as [replaced].
  TypedRouterState updated(
    TypedRouterState current,
    TypedRoute<Object?> route, {
    PendingResult<Object?>? pendingResult,
  }) {
    final replacement = replaced(current, route, pendingResult: pendingResult);
    final top = current.entries.last;
    // The top entry kept below the new route, as its ancestor, keeps its page.
    if (_holds(_belowTop(replacement), top)) return replacement;
    return switch (_inPlaceUpdate.of(top, replacement.entries.last)) {
      final inPlace? => replacement.showing([
        ..._belowTop(replacement),
        inPlace,
      ]),
      null => replacement,
    };
  }

  bool _holds(List<NavigationEntry> entries, NavigationEntry entry) =>
      entries.any(entry.continues);

  List<NavigationEntry> _belowTop(TypedRouterState current) =>
      current.entries.take(current.entries.length - 1).toList();
}
