import 'package:flutter/widgets.dart';
import 'package:typed_router/src/anchor/captured_anchors.dart';
import 'package:typed_router/src/page/page_factory.dart';
import 'package:typed_router/src/page/page_request.dart';
import 'package:typed_router/src/result/entry_result.dart';
import 'package:typed_router/src/result/pending_result.dart';
import 'package:typed_router/src/route/typed_route.dart';
import 'package:typed_router/src/state/entry_continuity.dart';
import 'package:typed_router/src/state/page_identity.dart';
import 'package:typed_router/src/state/shell_level.dart';

/// One page on a stack: a route together with the identity of its page,
/// and the push waiting for its result, if any.
///
/// Compared by identity, not by value (no `==`): two entries holding equal
/// routes are different pages; whether one entry continues another is
/// [continues]. Internal: not exported.
class NavigationEntry {
  /// Creates an entry for [route] inside [levels] (outer first);
  /// `pendingResult` when a push awaits it.
  NavigationEntry(
    this.route, {
    List<ShellLevel> levels = const [],
    PendingResult<Object?>? pendingResult,
  }) : levels = List.unmodifiable(levels),
       _result = EntryResult(pendingResult),
       anchors = CapturedAnchors.none,
       page = PageIdentity(),
       continuity = EntryContinuity();

  /// [fresh] shown in [replaced]'s page: the same page and screen keys, so the
  /// navigator updates that page in place ([EntryResult.inPlaceOf]).
  NavigationEntry.inPlaceOf(NavigationEntry replaced, NavigationEntry fresh)
    : route = fresh.route,
      levels = fresh.levels,
      _result = EntryResult.inPlaceOf(replaced._result, fresh._result),
      anchors = fresh.anchors,
      page = replaced.page,
      continuity = EntryContinuity();

  /// [entry] holding [route], a value equal to its route: the same page, the
  /// same push awaiting it, the same entry for whoever asks whether it left
  /// ([continuity]). What `go` keeps of an entry whose route it got anew.
  NavigationEntry.withRoute(NavigationEntry entry, this.route)
    : levels = entry.levels,
      _result = entry._result,
      anchors = entry.anchors,
      page = entry.page,
      continuity = entry.continuity;

  /// [entry] opened with [anchors]: the same page, the same push awaiting
  /// it, the same entry for whoever asks whether it left.
  NavigationEntry.withAnchors(NavigationEntry entry, this.anchors)
    : route = entry.route,
      levels = entry.levels,
      _result = entry._result,
      page = entry.page,
      continuity = entry.continuity;

  /// [entry] made anew inside [levels]: a new page with the same route and
  /// anchors, awaited by the same push ([awaitsSameAs]).
  NavigationEntry.renewed(NavigationEntry entry, List<ShellLevel> levels)
    : route = entry.route,
      levels = List.unmodifiable(levels),
      _result = entry._result,
      anchors = entry.anchors,
      page = PageIdentity(),
      continuity = EntryContinuity();

  /// The route shown by this page.
  final TypedRoute<Object?> route;

  /// The anchors of the call that opened [route]: its screen reads them as
  /// referrers.
  final CapturedAnchors anchors;

  /// What stays the same while this entry stays on a stack: shared by an
  /// entry that only got its route or anchors anew.
  final EntryContinuity continuity;

  /// Whether [other] is this entry, with its route got anew or not.
  bool continues(NavigationEntry other) =>
      identical(continuity, other.continuity);

  /// The identity of this entry's page: its key and its screen's key.
  final PageIdentity page;

  /// Keys the screen of this page, so the page of a level can ask how the
  /// route on top answers a pop.
  GlobalKey get screenKey => page.screenKey;

  /// The levels of navigators this page stands in (shell instances, branches of
  /// tabs), from the outer one in; empty for a page of the root navigator.
  final List<ShellLevel> levels;

  /// The branches of tabs this page stands in, from the outer one in.
  Iterable<BranchEntry> get branches => levels.whereType<BranchEntry>();

  /// Whether this page stands in [level].
  bool isIn(ShellLevel level) => levels.contains(level);

  /// The branch of [tabs] this page stands in, or `null`.
  BranchEntry? branchOf(TabsEntry tabs) =>
      branches.where((branch) => identical(branch.tabs, tabs)).firstOrNull;

  /// Whether this page stands in a branch of [tabs].
  bool standsIn(TabsEntry tabs) => branchOf(tabs) != null;

  /// This page's levels outside [tabs], then [branchType] of [tabs]: where
  /// a page of that branch stands.
  List<ShellLevel> levelsIn(TabsEntry tabs, Type branchType) {
    final current = branchOf(tabs);
    return [
      ...levels.takeWhile((level) => level != current),
      tabs.branch(branchType),
    ];
  }

  final EntryResult _result;

  /// The page [factory] creates for [request], typed as [EntryResult.pageFrom].
  Page<Object?> pageFrom(PageFactory factory, PageRequest request) =>
      _result.pageFrom(factory, request);

  /// Throws [ArgumentError] when the push awaiting this entry cannot take
  /// [result]. An entry nobody awaits takes anything and drops it.
  void checkResult(Object? result) => _result.check(route, result);

  /// Keeps [result] for the push, which completes when the entry leaves.
  void recordResult(Object? result) => _result.record(result);

  /// Keeps a [result] the navigator popped this page with.
  void offerNativeResult(Object? result) => _result.offerNative(route, result);

  /// Drops a result recorded for the push: its pop did not happen.
  void dropResult() => _result.drop();

  /// Whether [other] is awaited by the same push as this entry, if any.
  bool awaitsSameAs(NavigationEntry other) => identical(_result, other._result);

  /// Whether leaving this entry completes [pendingResult]: the push that
  /// created it awaits this entry.
  bool completes(PendingResult<Object?> pendingResult) =>
      _result.completes(pendingResult);

  /// The entry left the state: completes the push awaiting it.
  void leave() => _result.complete();

  @override
  String toString() => 'NavigationEntry($route)';
}
